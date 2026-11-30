-- The profile's look, picked up by the built-in widgets in place of their own.
-- Every bar item sits on a Liquid Glass capsule: the bar itself is transparent,
-- and text straight on the wallpaper or the revealed menu bar is hard to read.

return require("./skin")({
    bar = function(ctx, props)
        local bar = ctx.data.bar.style
        local size = bar.height - 2
        local edge = math.round(size * 0.4)
        props.h = size
        props.radius = size / 2
        props.material = "glass"
        -- Glass alone vanishes on a dark wallpaper; the tint and rim keep the capsule visible.
        props.fill = "background/0.35"
        props.border = "foreground/0.14"
        props.borderWidth = 0.5
        props.gap = props.gap or 5
        props.pad = 0
        if props.onClick or props.onRightClick then
            props.hover = props.hover or "foreground/0.08"
        end
        if props.symbol then
            table.insert(props, 1, ui.symbol{ name = props.symbol, size = 14, color = props.tint })
        end
        -- Hints for the built-in skin, not element properties.
        props.symbol, props.tint, props.hue, props.joined = nil, nil, nil, nil
        table.insert(props, 1, ui.box{ w = edge - props.gap, h = 1 })
        props[#props + 1] = ui.box{ w = edge - props.gap, h = 1 }
        return ui.row(props)
    end,
})
