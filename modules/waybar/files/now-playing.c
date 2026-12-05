// waybar's now playing, as the OmniShell bar shows it on macOS
// (modules/omniwm/files/shell/tener/widgets/status): while a song plays, a
// note and the title, which drifts left to right through a fixed window, again
// and again. A CFFI module, so it can draw the title at fractional positions on
// every frame; a custom module's text could only move by whole characters.
//
// CSS: #now-playing, its .icon and its .title (the font and color of the text).

#include <gtk/gtk.h>
#include <math.h>
#include <signal.h>
#include <string.h>
#include <sys/prctl.h>

// The ABI of waybar's resources/custom_modules/cffi_example/waybar_cffi_module.h.
typedef struct wbcffi_module wbcffi_module;
typedef struct {
  wbcffi_module* obj;
  const char* waybar_version;
  GtkContainer* (*get_root_widget)(wbcffi_module* obj);
  void (*queue_update)(wbcffi_module*);
} wbcffi_init_info;
typedef struct {
  const char* key;
  const char* value;
} wbcffi_config_entry;
const size_t wbcffi_version = 2;

#define WIDTH 200.0  // logical pixels, OmniShell's 200 points
#define SPEED 30.0   // logical pixels a second, as OmniShell
#define ICON "\U000f075a"  // nf-md-music

typedef struct {
  GtkWidget* box;
  GtkWidget* area;
  PangoLayout* layout;
  char* text;
  gint64 start;
  double drawn;  // x of the last frame, in device pixels
  guint tick;
  guint restart;
  GSubprocess* process;
  GDataInputStream* input;
  GCancellable* cancellable;
} NowPlaying;

static void follow(NowPlaying* self);

// Where the title starts now: from just out of sight on the left to just out
// of sight on the right.
static double title_x(NowPlaying* self, GtkWidget* area) {
  int width;
  pango_layout_get_pixel_size(self->layout, &width, NULL);
  GdkFrameClock* clock = gtk_widget_get_frame_clock(area);
  gint64 now = clock ? gdk_frame_clock_get_frame_time(clock) : g_get_monotonic_time();
  return -width + fmod((now - self->start) / 1e6 * SPEED, width + WIDTH);
}

static gboolean draw(GtkWidget* area, cairo_t* cr, NowPlaying* self) {
  if (!self->layout) return FALSE;
  int height;
  pango_layout_get_pixel_size(self->layout, NULL, &height);
  double y = (gtk_widget_get_allocated_height(area) - height) / 2.0;
  gtk_render_layout(gtk_widget_get_style_context(area), cr, title_x(self, area), y, self->layout);
  return FALSE;
}

// Redraw only once the title has moved half a device pixel: at 30 pixels a
// second most frames of a 165 Hz monitor would otherwise repaint the same image.
static gboolean tick(GtkWidget* area, GdkFrameClock* clock, gpointer data) {
  NowPlaying* self = data;
  double x = round(title_x(self, area) * gtk_widget_get_scale_factor(area) * 2) / 2;
  if (x != self->drawn) {
    self->drawn = x;
    gtk_widget_queue_draw(area);
  }
  return G_SOURCE_CONTINUE;
}

static void show(NowPlaying* self, const char* text) {
  if (g_strcmp0(text, self->text) == 0) return;
  g_free(self->text);
  self->text = g_strdup(text);
  if (!text) {
    if (self->tick) gtk_widget_remove_tick_callback(self->area, self->tick);
    self->tick = 0;
    gtk_widget_hide(self->box);
    return;
  }
  // A new song starts the drift again.
  g_clear_object(&self->layout);
  self->layout = gtk_widget_create_pango_layout(self->area, text);
  self->start = g_get_monotonic_time();
  gtk_widget_set_tooltip_text(self->box, text);
  gtk_widget_show(self->box);
  if (!self->tick) self->tick = gtk_widget_add_tick_callback(self->area, tick, self, NULL);
}

// The font comes from CSS, which may change after the layout was made.
static void restyle(GtkWidget* area, NowPlaying* self) {
  if (self->layout) pango_layout_context_changed(self->layout);
}

static gboolean restart(gpointer data) {
  NowPlaying* self = data;
  self->restart = 0;
  follow(self);
  return G_SOURCE_REMOVE;
}

static void on_line(GObject* source, GAsyncResult* result, gpointer data) {
  GError* error = NULL;
  char* line = g_data_input_stream_read_line_finish_utf8(G_DATA_INPUT_STREAM(source), result, NULL, &error);
  if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED)) {
    // The module is gone; `data` with it.
    g_error_free(error);
    return;
  }
  NowPlaying* self = data;
  if (!line) {
    // playerctl exits when its player goes away; start again for the next.
    g_clear_error(&error);
    show(self, NULL);
    g_clear_object(&self->input);
    g_clear_object(&self->process);
    self->restart = g_timeout_add_seconds(2, restart, self);
    return;
  }
  char** fields = g_strsplit(line, "\t", 3);
  guint count = g_strv_length(fields);
  const char* title = count > 1 ? fields[1] : "";
  const char* artist = count > 2 ? fields[2] : "";
  if (count > 0 && strcmp(fields[0], "Playing") == 0 && *title) {
    char* text = *artist ? g_strdup_printf("%s — %s", title, artist) : g_strdup(title);
    show(self, text);
    g_free(text);
  } else {
    show(self, NULL);
  }
  g_strfreev(fields);
  g_free(line);
  g_data_input_stream_read_line_async(self->input, G_PRIORITY_DEFAULT, self->cancellable, on_line, self);
}

// waybar may be killed without deinit; playerctl must not outlive it.
static void die_with_parent(gpointer data) { prctl(PR_SET_PDEATHSIG, SIGTERM); }

static void follow(NowPlaying* self) {
  GSubprocessLauncher* launcher =
      g_subprocess_launcher_new(G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_SILENCE);
  g_subprocess_launcher_set_child_setup(launcher, die_with_parent, NULL, NULL);
  self->process = g_subprocess_launcher_spawn(launcher, NULL, PLAYERCTL, "--follow", "metadata", "--format",
                                              "{{status}}\t{{title}}\t{{artist}}", NULL);
  g_object_unref(launcher);
  if (!self->process) {
    self->restart = g_timeout_add_seconds(10, restart, self);
    return;
  }
  self->input = g_data_input_stream_new(g_subprocess_get_stdout_pipe(self->process));
  g_data_input_stream_read_line_async(self->input, G_PRIORITY_DEFAULT, self->cancellable, on_line, self);
}

static gboolean on_click(GtkWidget* widget, GdkEventButton* event, gpointer data) {
  if (event->button != 1) return FALSE;
  g_spawn_command_line_async(PLAYERCTL " play-pause", NULL);
  return TRUE;
}

void* wbcffi_init(const wbcffi_init_info* info, const wbcffi_config_entry* entries, size_t count) {
  NowPlaying* self = g_new0(NowPlaying, 1);
  self->cancellable = g_cancellable_new();

  GtkWidget* events = gtk_event_box_new();
  g_signal_connect(events, "button-press-event", G_CALLBACK(on_click), NULL);
  GtkWidget* row = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 6);
  gtk_widget_set_name(row, "now-playing");
  GtkWidget* icon = gtk_label_new(ICON);
  gtk_style_context_add_class(gtk_widget_get_style_context(icon), "icon");
  self->area = gtk_drawing_area_new();
  gtk_style_context_add_class(gtk_widget_get_style_context(self->area), "title");
  gtk_widget_set_size_request(self->area, (int)WIDTH, -1);
  g_signal_connect(self->area, "draw", G_CALLBACK(draw), self);
  g_signal_connect(self->area, "style-updated", G_CALLBACK(restyle), self);
  gtk_container_add(GTK_CONTAINER(row), icon);
  gtk_container_add(GTK_CONTAINER(row), self->area);
  gtk_container_add(GTK_CONTAINER(events), row);
  gtk_widget_show_all(events);
  // Hidden until a song plays; waybar's show_all must not reveal it.
  self->box = events;
  gtk_widget_set_no_show_all(self->box, TRUE);
  gtk_widget_hide(self->box);
  gtk_container_add(info->get_root_widget(info->obj), self->box);

  follow(self);
  return self;
}

void wbcffi_deinit(void* instance) {
  NowPlaying* self = instance;
  g_cancellable_cancel(self->cancellable);
  if (self->restart) g_source_remove(self->restart);
  if (self->process) g_subprocess_force_exit(self->process);
  g_clear_object(&self->input);
  g_clear_object(&self->process);
  g_clear_object(&self->cancellable);
  g_clear_object(&self->layout);
  g_free(self->text);
  g_free(self);
}

void wbcffi_update(void* instance) {}
void wbcffi_refresh(void* instance, int signal) {}
void wbcffi_doaction(void* instance, const char* name) {}
