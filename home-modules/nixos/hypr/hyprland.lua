-- Dux Shell writes these into ~/.config/hypr/dms/ (upstream folder name) at runtime; requiring them is
-- the loading interface Dux's own default hyprland.lua uses. pcall skips a file
-- Dux has not generated (or renamed) instead of failing the whole config.
-- Loaded first so settings.lua below wins on overlapping keys (gaps, rounding).
-- Skipped on purpose: outputs (Nix owns monitors), binds/binds-user (repo owns
-- binds), cursor (stale settings copy), input (touchpad only), colors (unused).
for _, name in ipairs({ "windowrules", "layout" }) do
    pcall(require, "dms." .. name)
end

require("host")
require("settings")
require("binds")
require("binds-dux")
require("rules")
