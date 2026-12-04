-- Migrated from tmux, Herdr and Ghostty.

-- tmux (prefix f12): ~/.config/tmux/tmux.conf
rex.bind("f12>h", "pane.focus", { direction = "left" })
rex.bind("f12>j", "pane.focus", { direction = "down" })
rex.bind("f12>k", "pane.focus", { direction = "up" })
rex.bind("f12>l", "pane.focus", { direction = "right" })

rex.bind("f12>shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("f12>shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("f12>shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("f12>shift+l", "pane.resize", { amount = 5, direction = "right" })

-- tmux `bind -r`: Rex has no repeat timer, so f12 then ctrl+r enters a repeat
-- mode; enter or escape leaves it.
rex.mode("repeat", { exclusive = true })
rex.bind("f12>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("repeat/shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 5, direction = "right" })

rex.bind("f12>f12", "pane.send_key", { key = "f12" })

rex.bind("f12>shift+\\", "pane.split", { direction = "right" })
rex.bind("f12>-", "pane.split", { direction = "down" })
rex.bind("f12>c", "client.tab.new")
rex.bind("f12>r", "client.config.reload")

-- Herdr (prefix ctrl+b): Herdr 0.9.1's default keys with the overrides in
-- ~/.config/herdr/config.toml. A Herdr workspace is a Rex session.
rex.bind("ctrl+b>u", "session.previous")
rex.bind("ctrl+b>i", "session.next")
-- ctrl+b starts a sequence, so pressing it twice passes it to the program.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>s", "client.settings")
rex.bind("ctrl+b>shift+r", "client.config.reload")
rex.bind("ctrl+b>b", "client.sidebar.toggle")

rex.bind("ctrl+b>shift+n", "session.new")
rex.bind("ctrl+b>shift+w", "session.rename")
rex.bind("ctrl+b>shift+d", "session.close")
rex.bind("ctrl+b>w", "session.switch")
-- Herdr's session navigator; Rex's nearest is its picker over sessions, tabs and panes.
rex.bind("ctrl+b>g", "pane.go_to")

rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>shift+t", "client.tab.rename")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>shift+x", "client.tab.close")
for index = 1, 9 do
  rex.bind("ctrl+b>" .. index, "client.tab.goto", { index = index })
end

rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+b>tab", "pane.focus_next")
rex.bind("ctrl+b>shift+tab", "pane.focus_previous")
-- Herdr swaps two panes; Rex moves the pane past its neighbor.
rex.bind("ctrl+b>shift+h", "pane.move", { direction = "left" })
rex.bind("ctrl+b>shift+j", "pane.move", { direction = "down" })
rex.bind("ctrl+b>shift+k", "pane.move", { direction = "up" })
rex.bind("ctrl+b>shift+l", "pane.move", { direction = "right" })
rex.bind("ctrl+b>v", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
rex.bind("ctrl+b>x", "pane.close")
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>shift+p", "pane.rename")
rex.bind("ctrl+b>[", "pane.copy_mode.enter")

-- Herdr's resize mode: ctrl+b then r, resize with hjkl or the arrows, enter or escape to leave.
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+b>r", "client.mode.enter", { name = "resize" })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = direction })
  rex.bind("resize/" .. direction, "pane.resize", { direction = direction })
end

-- Ghostty: ~/.config/ghostty/config
rex.bind("cmd+c", "pane.copy")
rex.bind("cmd+v", "pane.paste")
rex.bind("cmd+n", "client.window.new")
rex.bind("shift+cmd+,", "client.config.reload")
