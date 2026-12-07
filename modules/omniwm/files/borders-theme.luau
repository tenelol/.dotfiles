-- Seed border palette until modules/ghostty/files/wallpaper-theme.py writes
-- ~/.config/omniwm/borders-theme.luau from the current wallpaper.

return {
    color = { red = 0.760784, green = 0.776471, blue = 0.839216, alpha = 1.0 },
    darkColor = { red = 0.760784, green = 0.776471, blue = 0.839216, alpha = 1.0 },
    gradient = {
        enabled = true,
        direction = "topLeftToBottomRight",
        start = { red = 0.760784, green = 0.776471, blue = 0.839216, alpha = 1.0 },
        ["end"] = { red = 0.749020, green = 0.776471, blue = 0.862745, alpha = 1.0 },
        dark = {
            start = { red = 0.760784, green = 0.776471, blue = 0.839216, alpha = 1.0 },
            ["end"] = { red = 0.749020, green = 0.776471, blue = 0.862745, alpha = 1.0 },
        },
    },
}
