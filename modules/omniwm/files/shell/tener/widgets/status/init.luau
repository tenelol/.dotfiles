-- The right side of the bar: the time, and before it the things that only
-- matter some of the time, each shown only then: the song while one is playing,
-- Wi-Fi while it is off or disconnected, and the battery once it drops below
-- BATTERY_BELOW.

local calendar = require("../lib/calendar")

local BATTERY_BELOW = 60
local TITLE_WIDTH = 200
-- Points per second the title travels.
local TITLE_SPEED = 30

-- The title drifts left to right through a fixed window, again and again.
local function nowPlaying(ctx: Context, size: number)
    local title = ctx.select("media", "title")
    if not title or title == "" or ctx.select("media", "playing") ~= true then
        return nil
    end
    local artist = ctx.select("media", "artist")
    local text = if artist and artist ~= "" then title .. " — " .. artist else title
    local width = ctx.format.measure(text, { size = size })
    local height = size * 1.5
    return ui.row{
        gap = 6,
        onClick = "media toggle",
        help = text,
        ui.symbol{ name = "music.note", size = size * 0.9, color = "accent" },
        ui.stack{
            w = TITLE_WIDTH,
            h = height,
            ui.path{ d = string.format("M 0 0 H %d V %.1f H 0 Z", TITLE_WIDTH, height), w = TITLE_WIDTH, h = height, mask = true },
            -- The loop sits on a wrapper: text does not move on its own. Keyed by
            -- the text so a new song restarts the drift.
            ui.row{
                key = text,
                align = "leading",
                dx = -width,
                loop = { dx = { 0, width + TITLE_WIDTH, (width + TITLE_WIDTH) / TITLE_SPEED } },
                ui.text{ text = text, size = size, color = "secondaryForeground" },
            },
        },
    }
end

local function wifiOff(ctx: Context, size: number)
    local wifi = ctx.data.wifi
    if not wifi or (wifi.power and wifi.connected) then
        return nil
    end
    return ui.symbol{
        name = if wifi.power then "wifi.exclamationmark" else "wifi.slash",
        size = size,
        color = "warning",
        help = omniwm.l10n(if wifi.power then "Wi-Fi: Not Connected" else "Wi-Fi: Off"),
    }
end

local function batteryLow(ctx: Context, size: number)
    local level = ctx.data.battery
    if not level or level >= BATTERY_BELOW then
        return nil
    end
    local charging = ctx.data.charging == true
    local color = if charging then "success" elseif level <= 20 then "error" else "foreground"
    return ui.row{
        gap = 4,
        ui.symbol{
            name = if charging then "battery.100percent.bolt"
                elseif level > 35 then "battery.50percent"
                elseif level > 10 then "battery.25percent"
                else "battery.0percent",
            size = size,
            color = color,
        },
        ui.text{ text = ctx.format.percent(level / 100), size = size, color = color },
    }
end

function render(ctx: Context)
    local size = 13 * ctx.data.bar.style.height / 32
    local row = { gap = 14 }
    row[#row + 1] = nowPlaying(ctx, size)
    row[#row + 1] = wifiOff(ctx, size)
    row[#row + 1] = batteryLow(ctx, size)
    -- Plain text: the built-in clock draws a hover frame around itself. A click
    -- opens the built-in calendar.
    row[#row + 1] = ui.row{
        onClick = ui.popout,
        hoverOpacity = 0.7,
        ui.text{ text = ctx.data.clock, size = size, weight = "medium" },
    }
    row[#row + 1] = ui.box{ w = 0, h = 1 }
    return ui.row(row)
end

function popout(ctx: Context)
    return calendar.popout(ctx)
end
