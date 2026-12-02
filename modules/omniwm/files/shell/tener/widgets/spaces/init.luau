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
    local row = { gap = 4, align = "leading", ui.box{ w = 4, h = 1 } }
    for _, workspace in ipairs(bar.workspaces) do
        row[#row + 1] = mark(workspace, size)
    end
    return ui.row(row)
end
