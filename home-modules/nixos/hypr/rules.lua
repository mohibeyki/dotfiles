hl.layer_rule({
    name = "logout-dialog-blur",
    match = { namespace = "logout_dialog" },
    blur = true,
})

hl.window_rule({
    name = "tag-chromium",
    match = { class = "^([cC]hrom(e|ium)|[gG]oogle-chrome|[bB]rave-(browser|origin)|[mM]icrosoft-edge)$" },
    tag = "+chromium-based-browser",
})
hl.window_rule({ name = "tag-floating-centered", match = { class = "^(1[Pp]assword)$" }, tag = "+floating-centered" })
hl.window_rule({ name = "tag-steam-game", match = { initial_class = "^(steam_app_.*)$" }, tag = "+game" })
hl.window_rule({ name = "tag-gamescope", match = { class = "^(gamescope)$" }, tag = "+game" })
hl.window_rule({
    name = "tag-steam-chat",
    match = { class = "^(steam)$", title = "^(Friends List|Chat)$" },
    tag = "+steam-chat",
})
hl.window_rule({ name = "tag-gparted", match = { class = "^(gparted)$" }, tag = "+quick-access" })
hl.window_rule({ name = "tag-transmission", match = { class = "^(transmission-gtk)$" }, tag = "+quick-access" })
hl.window_rule({ name = "tag-pavucontrol", match = { class = "^(org.pulseaudio.pavucontrol)$" }, tag = "+quick-access" })
hl.window_rule({
    name = "tag-floating-window",
    match = { class = "(About|com\\.mohi\\.tui\\.)" },
    tag = "+floating-window",
})
hl.window_rule({
    name = "tag-file-dialogs",
    match = {
        class = "^(xdg-desktop-portal-gtk|xdg-desktop-portal-kde|org\\.kde\\.kdialog|org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde)$",
        title = "^(Open.*Files?|Open [Ff]older.*|Save.*Files?|Save.*As|Save|All Files)",
    },
    tag = "+floating-window",
})

hl.window_rule({ name = "games-workspace", match = { tag = "game" }, workspace = "2" })
hl.window_rule({ name = "games-fullscreen", match = { tag = "game" }, fullscreen = true })
hl.window_rule({ name = "games-noanim", match = { tag = "game" }, no_anim = true })
hl.window_rule({ name = "games-no-blur", match = { tag = "game" }, no_blur = true })
hl.window_rule({ name = "games-no-shadow", match = { tag = "game" }, no_shadow = true })
hl.window_rule({ name = "chromium-tile", match = { tag = "chromium-based-browser" }, tile = true })

hl.window_rule({ name = "floating-centered-float", match = { tag = "floating-centered" }, float = true })
hl.window_rule({ name = "floating-centered-center", match = { tag = "floating-centered" }, center = true })
hl.window_rule({ name = "floating-centered-size", match = { tag = "floating-centered" }, size = { 1200, 800 } })

hl.window_rule({ name = "steam-chat-float", match = { tag = "steam-chat" }, float = true })

hl.window_rule({ name = "quick-access-float", match = { tag = "quick-access" }, float = true })
hl.window_rule({ name = "quick-access-center", match = { tag = "quick-access" }, center = true })

hl.window_rule({ name = "floating-window-float", match = { tag = "floating-window" }, float = true })
hl.window_rule({ name = "floating-window-center", match = { tag = "floating-window" }, center = true })
hl.window_rule({ name = "floating-window-size", match = { tag = "floating-window" }, size = { 800, 600 } })

hl.window_rule({ name = "idle-inhibit-fullscreen", match = { fullscreen = true }, idle_inhibit = "fullscreen" })
