local wm = omniwm

local function bind(letter: string, direction: "left" | "down" | "up" | "right")
    wm.keymap.set("Option+" .. letter, wm.cmd.focus(direction))
    wm.keymap.set("Option+Shift+" .. letter, wm.cmd.move(direction))
end

bind("H", "left")
bind("J", "down")
bind("K", "up")
bind("L", "right")

wm.keymap.set("Option+Return", wm.cmd.toggleFullscreen())
wm.keymap.set("Option+F", wm.cmd.toggleContainerFullPrimarySpan())
