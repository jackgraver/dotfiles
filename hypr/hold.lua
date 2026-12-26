-- While a window is maximized, the tiles behind it stay at its size instead of their own.
-- Switching to one then needs no resize; without this it shows for a few frames at its
-- old size, until the app has drawn the new one.

hl.config({ misc = { size_limits_tiled = true } }) -- min_size counts for tiles too

local free = "20 20" -- Hyprland's own minimum: there's no way to unset the property
local held = {}      -- window address -> the min_size it was given

-- `grow`: also hold tiles that aren't yet, not only let go of those that should be free
local function sync(grow)
    local now = {}
    for _, w in ipairs(hl.get_windows()) do
        local top = w.workspace and w.workspace.fullscreen_window
        local size = top and not w.floating and top.size.x .. " " .. top.size.y or free
        local was = held[w.address] or free
        now[w.address] = was
        -- Setting it shows a hidden window, and the other tabs of a group are hidden
        if size ~= was and not w.hidden and (grow or size == free) then
            hl.dispatch(hl.dsp.window.set_prop({ window = "address:" .. w.address, prop = "min_size", value = size }))
            now[w.address] = size
        end
    end
    held = now
end

-- Switching leaves maximized and enters it again, so look once that's over. Growing waits
-- until the tiles have faded out.
local last = 0
local function changed()
    last = last + 1
    local this = last
    hl.timer(function() sync(false) end, { timeout = 1, type = "oneshot" })
    hl.timer(function() if this == last then sync(true) end end, { timeout = 250, type = "oneshot" })
end

for _, event in ipairs({ "window.fullscreen", "window.open", "window.close", "window.move_to_workspace" }) do
    hl.on(event, changed)
end
changed()
