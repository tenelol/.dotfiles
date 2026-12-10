---
name: zen-agent
description: Drive the user's everyday Zen browser profile (its tabs and logins) on the Linux desktop through Marionette and Selenium. Use for browser tasks on nvidia-desktop - opening pages, clicking, filling forms, extracting content, screenshots, checking web apps.
---

# zen-agent

`zen-agent` attaches Selenium to the Zen the user is running, in their own
profile. Marionette is off in daily use because it sets `navigator.webdriver`
and marks the window as remote-controlled, so turn it on only for the task.

## Workflow

1. `zen-agent status`. If Marionette is off, run `zen-agent start`: it quits
   Zen and starts it again with Marionette, restoring the session. This
   closes the user's browser for a few seconds; tell them before running it.
2. Run Python with `zen-agent python`; `connect()` opens a new tab and returns
   a Selenium driver on it:

   ```bash
   zen-agent python - <<'PY'
   from zen_agent import connect
   from selenium.webdriver.common.by import By

   d = connect()
   d.get("https://example.com")
   print(d.title)
   print(d.find_element(By.CSS_SELECTOR, "h1").text)
   d.save_screenshot("/tmp/example.png")
   d.close()
   PY
   ```

   Each run is a new Selenium session; state lives in the browser, so later
   runs can reopen the page or find the tab by `d.window_handles`.
3. When the task is done, run `zen-agent stop` to restart Zen without
   Marionette, unless the user wants to keep it on for more work.

## Rules

- Work only in tabs you opened. Do not navigate, close or read the user's
  other tabs unless they ask.
- End with `d.close()` on your tab. `d.quit()` leaves Zen running but also
  leaves your tab open.
- The profile is logged in to the user's accounts. Do not submit, post, buy,
  send or change settings without the user's explicit approval for that action.
- Some sites challenge or block browsers whose `navigator.webdriver` is true.
  If a login or CAPTCHA appears, stop and ask the user to handle it in Zen.
