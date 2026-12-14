-- Fixed home workspaces for my main apps.
-- Find an app's class with `hyprctl clients` while it's open.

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

-- Opening a window on another workspace (say Discord from rofi while on 1) takes you
-- there. Not during the first 20s after login/reload, so autostart apps land quietly.
local loaded_at = os.time()

hl.on("window.open", function (w)
    if os.time() - loaded_at < 20 or not w or w.floating then return end
    local ws = w.workspace
    if ws and ws.id and not ws.visible and not ws.special then
        hl.dispatch(hl.dsp.focus({ workspace = ws.id }))
    end
end)

-- herdr, Firefox and Discord start from ~/.config/autostart (shared with GNOME);
-- the rules above put them in place. kitty is Hyprland-only, so it starts here.
hl.on("hyprland.start", function ()
    hl.exec_cmd("kitty")
end)
