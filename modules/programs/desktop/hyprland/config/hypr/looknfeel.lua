-- Gaps, borders, rounding, blur and animations.

local c = require("colors")

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 12,

        -- A hairline, like the edge macOS draws on dark windows. Focus is
        -- carried by the border's brightness and the deeper shadow below.
        border_size = 1,

        col = {
            active_border   = c.rgba("text", "4d"),
            inactive_border = c.rgba("text", "14"),
        },

        -- Drag window edges *and* the gap between them to resize.
        resize_on_border = true,

        -- Only worth enabling for competitive fullscreen games, and it can
        -- introduce visible tearing: https://wiki.hypr.land/Configuring/Tearing/
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        -- Above 2 the corner becomes a squircle, Apple's continuous corner.
        rounding       = 14,
        rounding_power = 4,

        -- Windows are content: translucency belongs to the bar, launcher and
        -- notifications floating above them, not here.
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- The key window casts the larger shadow, as on macOS.
        shadow = {
            enabled        = true,
            range          = 28,
            render_power   = 3,
            color          = c.rgba("crust", "73"),
            color_inactive = c.rgba("crust", "38"),
        },

        -- Heavier than before so the bar, launcher and notifications read
        -- as frosted glass; vibrancy keeps colours behind them lively.
        -- popups frosts apps' menus, popovers and tooltips, which the GTK
        -- themes in programs/desktop/catppuccin/config make translucent.
        blur = {
            enabled           = true,
            size              = 8,
            passes            = 3,
            vibrancy          = 0.2,
            new_optimizations = true,
            popups            = true,
        },
    },

    animations = {
        enabled = true,
    },

    misc = {
        -- 0 disables the bundled anime mascot wallpapers; awww draws ours.
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },
})

-- Animation curves. Hyprland's shipped defaults, except that workspaces move
-- on Apple's snappy spring.
-- See https://wiki.hypr.land/Configuring/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 } } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 } } })

hl.curve("easy", { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })

-- SwiftUI's .snappy(duration: 0.3) (response 0.3s, bounce 0.15, so damping
-- ratio 0.85): stiffness = (2π / response)², dampening = 4π · ratio / response.
-- waybar/config/style.css approximates the same spring with a cubic-bezier.
hl.curve("snappy", { type = "spring", mass = 1, stiffness = 438.6491, dampening = 35.6047 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
-- slidefade, not slide: a switch made mid-animation restarts the incoming
-- workspace from its start offset, and with slide that is a full screen away,
-- so cancelling one jumps. Here it is 20% away and transparent.
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3,    spring = "snappy",       style = "slidefade 20%" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })
