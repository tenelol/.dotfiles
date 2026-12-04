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

-- Herdr (prefix ctrl+b): ~/.config/herdr/config.toml
rex.bind("ctrl+b>u", "session.previous")
rex.bind("ctrl+b>i", "session.next")
-- ctrl+b starts a sequence, so pressing it twice passes it to the program.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Ghostty: ~/.config/ghostty/config
rex.bind("cmd+c", "pane.copy")
rex.bind("cmd+v", "pane.paste")
rex.bind("cmd+n", "client.window.new")
rex.bind("shift+cmd+,", "client.config.reload")
