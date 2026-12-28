-- Fixed home workspaces for my main apps.
-- Find an app's class with `hyprctl clients` while it's open.

-- class pattern -> workspace. "silent" puts the window there without switching to it.
local homes = {
    { class = "^j-ade$",                        workspace = "1" },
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
-- there. Not during the first 20s after login/reload, so autostart apps land quietly,
-- and not for j-ade's dev windows, which agents open while I'm doing something else.
local loaded_at = os.time()

hl.on("window.open", function (w)
    if os.time() - loaded_at < 20 or not w or w.floating or w.class == "j-ade-dev" then return end
    local ws = w.workspace
    if ws and ws.id and not ws.visible and not ws.special then
        hl.dispatch(hl.dsp.focus({ workspace = ws.id }))
    end
end)

-- The voxel engine (~/Projects/rendering) floats over the tiles, at the size it asks for.
-- It sets no class, so this matches the title.
hl.window_rule({
    name   = "voxel-engine",
    match  = { title = "^LearnOpenGL$" },
    float  = true,
    center = true,
    size   = { 1400, 800 },
})

-- Firefox and Discord start from ~/.config/autostart (shared with GNOME);
-- the rules above put them in place.

-- Login layout on workspace 1: foot on the left, j-ade on the right. j-ade waits for
-- foot's window, and preselect keeps the mouse position from choosing the side.
local waiting_for_foot = false

hl.on("hyprland.start", function ()
    waiting_for_foot = true
    hl.exec_cmd("foot", { workspace = "1 silent" })
end)

hl.on("window.open", function (w)
    if not waiting_for_foot or not w or w.class ~= "foot" then return end
    waiting_for_foot = false
    hl.dispatch(hl.dsp.layout("preselect r"))
    hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/j-ade", { workspace = "1 silent" })
end)
