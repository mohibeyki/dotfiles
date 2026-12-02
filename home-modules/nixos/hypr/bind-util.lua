-- Shared helpers for binds.lua and binds-dux.lua.
local M = { main_mod = "SUPER" }

function M.bind(key, action, options)
    hl.bind(key, action, options or {})
end

function M.exec(key, command, options)
    M.bind(key, hl.dsp.exec_cmd(command), options)
end

return M
