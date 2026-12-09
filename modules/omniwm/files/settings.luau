--!strict

local borderTheme = require("./borders-theme")
local localSettings = require("./local")

local hotkeys = {
    { id = "workspaceBackAndForth", binding = "Option+Tab" },
    { id = "switchWorkspace.next", binding = "Option+I" },
    { id = "switchWorkspace.previous", binding = "Option+U" },
    { id = "focus.left", binding = "Option+H" },
    { id = "focus.down", binding = "Option+J" },
    { id = "focus.up", binding = "Option+K" },
    { id = "focus.right", binding = "Option+L" },
    { id = "moveWindowToWorkspaceUp", binding = "Control+Option+Shift+I" },
    { id = "moveWindowToWorkspaceDown", binding = "Control+Option+Shift+U" },
    { id = "moveColumnToWorkspaceUp", binding = "Control+Option+Shift+Page Up" },
    { id = "moveColumnToWorkspaceDown", binding = "Control+Option+Shift+Page Down" },
    { id = "move.left", binding = "Option+Shift+H" },
    { id = "move.down", binding = "Option+Shift+J" },
    { id = "move.up", binding = "Option+Shift+K" },
    { id = "move.right", binding = "Option+Shift+L" },
    { id = "focusMonitorNext", binding = "Control+Option+L" },
    { id = "focusMonitorPrevious", binding = "Control+Option+H" },
    { id = "focusMonitorLast", binding = "Control+Command+Grave" },
    { id = "moveWindowToMonitor.left", binding = "Control+Option+Shift+H" },
    { id = "moveWindowToMonitor.right", binding = "Control+Option+Shift+L" },
    { id = "toggleFullscreen", binding = "Option+Shift+F" },
    { id = "moveColumn.left", binding = "Control+Option+Shift+Left Arrow" },
    { id = "moveColumn.right", binding = "Control+Option+Shift+Right Arrow" },
    { id = "moveColumnToFirst", binding = "Control+Option+Home" },
    { id = "moveColumnToLast", binding = "Control+Option+End" },
    { id = "toggleColumnTabbed", binding = "Option+T" },
    { id = "focusColumnFirst", binding = "Option+Home" },
    { id = "focusColumnLast", binding = "Option+End" },
    { id = "cycleSizeForward", binding = "Option+Period" },
    { id = "cycleSizeBackward", binding = "Option+Comma" },
    { id = "expandContainerToAvailablePrimarySpan", binding = "Control+Option+F" },
    { id = "resetWindowSecondarySpan", binding = "Control+Option+R" },
    { id = "resizeContainerPrimarySpan.shrink", binding = "Option+Minus" },
    { id = "resizeContainerPrimarySpan.grow", binding = "Option+Equal" },
    { id = "resizeWindowSecondarySpan.shrink", binding = "Option+Shift+Minus" },
    { id = "resizeWindowSecondarySpan.grow", binding = "Option+Shift+Equal" },
    { id = "balanceSizes", binding = "Option+Shift+B" },
    { id = "openCommandPalette", binding = "Control+Option+Space" },
    { id = "raiseAllFloatingWindows", binding = "Option+Shift+R" },
    { id = "toggleFocusedWindowFloating", binding = "Option+Shift+Space" },
    { id = "openMenuAnywhere", binding = "Control+Option+M" },
    { id = "toggleQuakeTerminal", binding = "Option+Shift+Return" },
    { id = "toggleOverview", binding = "Option+Shift+O" },
}

for i = 0, 8 do
    local key = tostring(i + 1)
    table.insert(hotkeys, { id = "switchWorkspace." .. tostring(i), binding = "Option+" .. key })
    table.insert(hotkeys, { id = "moveToWorkspace." .. tostring(i), binding = "Option+Shift+" .. key })
    table.insert(hotkeys, { id = "focusColumn." .. tostring(i), binding = "Control+Option+" .. key })
end

local settings: OmniWMSettings = {
    appearance = {
        tabRailAppIcons = true,
    },

    borders = {
        enabled = true,
        width = 2.0,
        color = borderTheme.color,
        darkColor = borderTheme.darkColor,
        gradient = borderTheme.gradient,
        glow = {
            enabled = true,
            opacity = 0.7,
            radius = 19.0,
        },
    },

    focus = {
        crossesMonitorAtEdge = true,
        followsMouse = true,
        followsWindowToMonitor = true,
        moveCrossesMonitorAtEdge = true,
        moveMouseToFocusedWindow = true,
    },

    gaps = {
        size = 0.0,
    },

    general = {
        ipcEnabled = true,
        preventSleepEnabled = true,
    },

    gestures = {
        overviewGestureEnabled = true,
        workspaceSwipeEnabled = true,
    },

    niri = {
        fitToVisibleContainerCount = true,
        infiniteLoop = true,
        visibleContainerCount = 2,
    },

    quakeTerminal = {
        animationDuration = 0.3,
        autoHide = true,
        backgroundBlurRadius = 100,
        backgroundEffect = "glassClear",
        heightPercent = 80.0,
        opacity = 0.6,
        widthPercent = 80.0,
    },

    windowSwitcher = {
        enabled = true,
    },

    workspaceBar = {
        autoHide = true,
        backgroundOpacity = 0.0,
        deduplicateAppIcons = true,
        height = 40.0,
        hideEmptyWorkspaces = true,
        hideInNativeFullscreen = true,
        notchMode = "off",
        position = "bottom",
        showFloatingWindows = true,
        showLabels = false,
        transparentBackground = true,
    },

    appRules = {
        {
            bundleId = "com.openai.codex",
            id = "6A31F08A-4051-4354-B439-42F4C71894A3",
            minHeight = 600.0,
            minWidth = 800.0,
        },
        {
            bundleId = "com.eltima.cmd1.pro.mas",
            id = "4BA546DA-2875-4BEF-B13F-1539E833B1A0",
            minHeight = 550.0,
            minWidth = 950.0,
        },
        {
            bundleId = "com.google.Chrome",
            id = "486CEFA6-69AA-4A3C-AF27-BCD38F4F138B",
            minHeight = 375.0,
            minWidth = 500.0,
        },
        {
            bundleId = "dev.zed.Zed",
            id = "979F05F4-FFA2-4EDD-B23F-08A9944C759F",
            minHeight = 240.0,
            minWidth = 360.0,
        },
        {
            bundleId = "com.apple.Safari",
            id = "81426D13-C1A5-475E-AFBC-00BBA05042D0",
            minHeight = 220.0,
            minWidth = 574.0,
        },
        {
            bundleId = "app.zen-browser.zen",
            id = "1CF39647-F30D-4E76-9686-79B551F1B094",
            minHeight = 495.0,
            minWidth = 500.0,
        },
        {
            bundleId = "org.mozilla.firefox",
            id = "005C00D3-F665-47F8-BDAE-D80790E9E46B",
            minHeight = 120.0,
            minWidth = 500.0,
        },
        {
            bundleId = "company.thebrowser.dia",
            id = "C21156B1-0224-4998-97E3-8F4FA65B9F3B",
            minHeight = 420.0,
            minWidth = 500.0,
        },
        {
            bundleId = "com.spotify.client",
            id = "2DE9390B-0DB4-4D0C-9ABA-06F76F1D4EA9",
            minHeight = 600.0,
            minWidth = 800.0,
        },
        {
            bundleId = "com.hnc.Discord",
            id = "AF752D95-8497-4844-BE20-4C93E73BAEF2",
            minHeight = 500.0,
            minWidth = 800.0,
        },
        {
            bundleId = "com.mitchellh.ghostty",
            id = "7876C9EF-437E-4D4F-9C27-B1B02F4AABCE",
            layout = "tile",
            minHeight = 48.0,
            minWidth = 90.0,
        },
        {
            bundleId = "com.microsoft.Outlook",
            id = "8ECAB78B-BCDD-4245-BC25-1609A49B1C86",
            minHeight = 650.0,
            minWidth = 930.0,
        },
        {
            bundleId = "com.apple.MobileSMS",
            id = "552FB77D-BF0E-4737-90A6-B5BC6986C579",
            minHeight = 320.0,
            minWidth = 660.0,
        },
        {
            bundleId = "com.apple.systempreferences",
            id = "30135FD5-4509-486E-A7DD-15FD94AD1645",
            layout = "tile",
        },
        {
            bundleId = "com.apple.ActivityMonitor",
            id = "78C4CF90-35C6-4A93-A4B6-38F943EDD565",
            layout = "tile",
        },
        {
            axSubrole = "AXStandardWindow",
            bundleId = "com.barut.OmniWM",
            id = "58FFE705-32A0-4095-B49A-95375B7A6C9A",
            layout = "tile",
        },
    },

    hotkeys = hotkeys,

    workspaces = {
        {
            id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
            layoutType = "niri",
            name = "1",
            monitorAssignment = { type = "main" },
        },
        {
            id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
            layoutType = "niri",
            name = "2",
            monitorAssignment = { type = "main" },
        },
        {
            id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
            layoutType = "niri",
            name = "3",
            monitorAssignment = { type = "main" },
        },
        {
            id = "248AA883-2261-4D45-943C-79C0E46A232B",
            layoutType = "niri",
            name = "4",
            monitorAssignment = { type = "main" },
        },
        {
            id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
            layoutType = "niri",
            name = "5",
            monitorAssignment = { type = "main" },
        },
        {
            displayName = "6",
            id = "5953F2BF-A378-4266-91B2-287174C4FA4D",
            layoutType = "niri",
            name = "6",
            monitorAssignment = { type = "secondary" },
        },
        {
            displayName = "7",
            id = "A7D5E104-6985-4516-8ED5-07F144F2A33D",
            layoutType = "niri",
            name = "7",
            monitorAssignment = { type = "secondary" },
        },
        {
            id = "0E18F6B0-345A-4078-8B21-33641F07A861",
            layoutType = "niri",
            name = "8",
            monitorAssignment = { type = "main" },
        },
        {
            id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A",
            layoutType = "niri",
            name = "9",
            monitorAssignment = { type = "main" },
        },
    },

    monitors = localSettings.monitors,
    routing = localSettings.routing,
}

return settings
