-- A full-width bar filling the notch strip: a menu button and workspaces on the
-- left, now playing and the time on the right. `nix-menu`, `spaces` and
-- `status` are this profile's own widgets.

return {
    theme = "matugen",
    leading = { "nix-menu", "spaces" },
    center = {},
    trailing = { "status" },
    workspaceBar = {
        position = "overlappingMenuBar",
        -- The notch strip is 37.5pt; the bar fills it down to the notch's lower edge.
        height = 38,
        fullWidth = true,
        -- The strip is free space, so the bar stays up; settings.luau hides it otherwise.
        autoHide = false,
        -- Windows already stay below the notch strip, where the menu bar sits behind the bar.
        reserveLayoutSpace = false,
        hideEmptyWorkspaces = true,
        -- Solid, not glass: the macOS menu bar stays up right behind the bar
        -- (modules/omniwm/default.nix), and anything translucent shows its text.
        transparentBackground = false,
        backgroundOpacity = 1,
        barFill = "background",
        showItemBackgrounds = false,
        showAccentHighlights = true,
        showLabels = true,
    },
}
