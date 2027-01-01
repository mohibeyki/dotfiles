for _, name in ipairs({ "windowrules", "layout" }) do
    pcall(require, "dms." .. name)
end

require("host")
require("settings")
require("binds")
require("binds-dux")
require("rules")
