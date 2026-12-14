-- Fixed home workspaces for my main apps.
-- Find an app's class with `hyprctl clients` while it's open.

local home = os.getenv("HOME")

-- class pattern -> workspace. "silent" puts the window there without switching to it.
local homes = {
    { class = "^herdr-app$",                    workspace = "1" },
    { class = "^(org.mozilla.)?firefox$",        workspace = "2" },
    { class = "^(com.discordapp.)?[Dd]iscord$", workspace = "3" },
}

for _, app in ipairs(homes) do
    hl.window_rule({
        name      = "home-" .. app.workspace .. "-" .. app.class,
        match     = { class = app.class },
        workspace = app.workspace .. " silent",
    })
end

-- Keep workspaces 1-3 around even when empty, so a bar can always show them.
for i = 1, 3 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end

-- Launch everything at login. kitty starts first, while workspace 1 is focused,
-- so it lands there; the others follow their rules above.
hl.on("hyprland.start", function ()
    hl.exec_cmd("kitty")
    hl.exec_cmd(home .. "/.local/bin/herdr-app")
    hl.exec_cmd("firefox")
    hl.exec_cmd("flatpak run com.discordapp.Discord")
end)
