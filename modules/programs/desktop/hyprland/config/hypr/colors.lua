-- macOS dark-appearance neutrals and system colours, plus Catppuccin mauve as
-- the accent: macOS lets people pick the accent, and mauve is the one the
-- GTK, Qt and kitty themes already use. The same values are in the waybar,
-- fuzzel and swaync stylesheets and hyprlock.conf.
--
-- Hex values are plain strings; use rgba()/rgb() helpers below when a
-- Hyprland option wants a colour literal.

local M = {}

M.hex = {
    white       = "ffffff",
    black       = "000000",
    window      = "1e1e20",

    accent      = "7e50cf",
    accentLight = "cba6f7",

    red         = "ff453a",
    orange      = "ff9f0a",
    yellow      = "ffd60a",
    green       = "30d158",
    blue        = "0a84ff",
    purple      = "bf5af2",
}

--- Opaque colour literal, e.g. rgb("accent") -> "rgb(7e50cf)"
---@param name string key in M.hex
---@return string
function M.rgb(name)
    return ("rgb(%s)"):format(M.hex[name])
end

--- Colour literal with alpha, e.g. rgba("white", "4d") -> "rgba(ffffff4d)"
---@param name string key in M.hex
---@param alpha string two hex digits, "00" transparent .. "ff" opaque
---@return string
function M.rgba(name, alpha)
    return ("rgba(%s%s)"):format(M.hex[name], alpha)
end

return M
