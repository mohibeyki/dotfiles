local host = require("generated-host")

local function chosen_output()
    local state_home = os.getenv("XDG_STATE_HOME")
    if not state_home or state_home == "" then
        local home = os.getenv("HOME")
        if not home then
            return nil
        end
        state_home = home .. "/.local/state"
    end

    local file = io.open(state_home .. "/monitor-menu/choice", "r")
    if not file then
        return nil
    end

    local choice = file:read("*l")
    file:close()
    return host.monitorOutputs[choice]
end

local function may_be_connected(output)
    local monitors = hl.get_monitors()
    for _, monitor in ipairs(monitors) do
        if "desc:" .. monitor.description == output then
            return true
        end
    end
    return #monitors == 0
end

local only_output = chosen_output()
if only_output and not may_be_connected(only_output) then
    only_output = nil
end

for _, monitor in ipairs(host.monitors) do
    if only_output and monitor.output ~= only_output then
        monitor.disabled = true
    end
    hl.monitor(monitor)
end

local function apply_monitor_choice()
    hl.dispatch(hl.dsp.exec_cmd("monitor-menu apply"))
end

for _, event in ipairs({ "hyprland.start", "monitor.added", "monitor.removed" }) do
    hl.on(event, apply_monitor_choice)
end

for _, workspace in ipairs(host.workspaces) do
    hl.workspace_rule({
        workspace = tostring(workspace.id),
        monitor = workspace.monitor,
        default = workspace.default,
        persistent = workspace.persistent,
    })
end
