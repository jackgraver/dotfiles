-- The test compositor: the user's config (binds, rules, looks) without its
-- autostart, on one 1920x1080 output, starting only the shell under test
-- (ISLAND_TEST_SHELL: its folder; the user's own shell if unset).
local on = hl.on
hl.on = function(event, fn)
    if event ~= "hyprland.start" then return on(event, fn) end
end
local dir = os.getenv("HOME") .. "/dotfiles/hypr/"
package.path = dir .. "?.lua;" .. package.path
dofile(dir .. "hyprland.lua")
hl.on = on

hl.monitor({ output = "", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.config({
    debug = { disable_logs = false },
    -- Input comes from virtual devices (wtype, vpointer): binds must count them
    input = { virtualkeyboard = { share_states = 1 } },
})

-- The nested window is never shown, so its own output gets no frames to draw and a
-- screen capture never finishes. A headless output draws by itself: use that instead.
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl output create headless SHELL-TEST && hyprctl eval 'hl.monitor({ output = \"WAYLAND-1\", disabled = true })'")
end)

hl.on("hyprland.start", function()
    local shell = os.getenv("ISLAND_TEST_SHELL")
    hl.exec_cmd("env -u HL_INITIAL_WORKSPACE_TOKEN qs" .. (shell and (" -p '" .. shell .. "'") or ""))
end)
