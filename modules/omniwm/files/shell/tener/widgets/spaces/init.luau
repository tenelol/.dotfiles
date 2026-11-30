-- Workspace numbers only: no app icons. The focused workspace is a wider accent
-- pill, and the width and color spring between workspaces on a switch.

local SPRING = { response = 0.3, bounce = 0.3 }

local function mark(workspace: BarWorkspace, size: number)
    local focused = workspace.focused
    return ui.stack{
        key = workspace.id,
        w = if focused then size * 2 else size,
        h = size,
        radius = size / 2,
        fill = if focused then "accent" else "foreground/0.1",
        animate = SPRING,
        hoverScale = 1.12,
        hoverAnimate = "spring",
        pressScale = 0.92,
        onClick = "switch-workspace " .. workspace.id,
        target = "workspace " .. workspace.id,
        menu = true,
        drop = true,
        help = omniwm.l10n("Focus workspace %@", workspace.name),
        ui.text{
            text = workspace.name,
            size = size * 0.68,
            weight = if focused then "semibold" else "medium",
            color = if focused then "accentForeground" else "secondaryForeground",
        },
    }
end

function render(ctx: Context)
    local bar = ctx.data.bar
    local size = math.clamp(bar.style.height - 8, 14, 20)
    local row = { gap = 4, ui.box{ w = 4, h = 1 } }
    for _, workspace in ipairs(bar.workspaces) do
        row[#row + 1] = mark(workspace, size)
    end
    -- The bar's background rides along here: one Liquid Glass strip across the
    -- display. The bar has no glass background of its own and tells widgets
    -- nothing about its width, and only the leading slot starts at the screen
    -- edge. The strip is the display's pixel width, never narrower than the
    -- bar, and the bar clips the excess.
    local system = ctx.data.system
    local display = system and system.displays[1]
    row.align = "leading"
    return ui.stack{
        ui.box{
            w = if display then display.w else 4000,
            h = bar.style.height,
            -- The leading slot starts a few points in from the screen edge.
            dx = -40,
            material = "glass",
            -- Mostly tint: the pointer at the top edge reveals the macOS menu bar
            -- behind the bar, and clearer glass shows its text through.
            fill = "background/0.88",
        },
        ui.row(row),
    }
end
