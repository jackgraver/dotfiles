-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "DP-2",
    mode     = "1920x1080@239.76",
    position = "0x0",
    scale    = 1,
})

-- Any other monitor plugged in later
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "foot"
local fileManager = "nautilus"
local menu        = "rofi -show drun"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
hl.on("hyprland.start", function ()
  -- Without the token that sends the first window an app opens to the workspace it started on:
  -- for the shell that would be the first app launched from it
  hl.exec_cmd("env -u HL_INITIAL_WORKSPACE_TOKEN qs")
  -- Dark mode: color-scheme for GTK4/libadwaita apps, gtk-theme for GTK3 apps
  hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
  hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark")
end)

-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- NVIDIA: https://wiki.hypr.land/nvidia/
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 2,
        gaps_out = { top = 4, right = 8, bottom = 8, left = 8 },

        -- 1px border, hidden when a workspace has only one tiled window (rule below).
        -- scripts/toggle-border.sh turns it off entirely and back on.
        border_size = 1, -- toggle-border

        col = {
            active_border   = { colors = {"rgba(eeaee0ff)", "rgba(b49bffff)"}, angle = 45 },
            inactive_border = "rgba(3d3c3aff)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        -- Also makes the gap at the screen edge count as the window, which scrolling there needs
        -- (off_window_axis_events below)
        resize_on_border = true,
        extend_border_grab_area = 8, -- at least the largest gaps_out
        hover_icon_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Unfocused windows dim slightly, so focus is clear without borders
        dim_inactive = true,
        dim_strength = 0.12,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
-- Workspace switches are instant (no fade)
hl.animation({ leaf = "workspaces",    enabled = false, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = false, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = false, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
hl.window_rule({
    name  = "no-border-when-alone",
    match = { float = false, workspace = "w[tv1]" },
    border_size = 0,
})
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        -- Near-black (simple-track neutral) until quickshell/Wallpaper.qml draws the wallpaper
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        background_color        = "rgb(181715)",
        -- Any key or mouse movement wakes a screen that was turned off
        key_press_enables_dpms   = true,
        mouse_move_enables_dpms  = true,
        -- An app that asks for focus (e.g. relaunching Discord from rofi) takes you to it
        focus_on_activate        = true,
        -- Going to a window behind a maximized one maximizes that one instead
        on_focus_under_fullscreen = 1,
        -- If hyprlock dies, a new one can take over the lock (hyprctl dispatch from another tty)
        allow_session_lock_restore = true,
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        -- Scrolling over a gap scrolls the window next to it, as if the cursor were just inside
        off_window_axis_events = 2,

        repeat_delay = 500, -- ms before a held key repeats, as in GNOME

        -- Mouse matches GNOME (Settings > Mouse): speed -0.667, default (adaptive) acceleration,
        -- no natural scrolling. Both pass these to libinput, so the numbers mean the same thing.
        sensitivity   = -0.667,
        accel_profile = "adaptive",
        natural_scroll = false,

        touchpad = {
            natural_scroll = true, -- as in GNOME
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
local closeWindowBind = hl.bind(mainMod .. " + C", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("uwsm stop"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
-- Run a command from the island (quickshell/island/RunCard.qml)
hl.bind(mainMod .. " + X", hl.dsp.global("quickshell:run"))
-- Find and open an app from the island (quickshell/island/AppsCard.qml); rofi stays on Super+R
hl.bind(mainMod .. " + SPACE", hl.dsp.global("quickshell:apps"))
-- Paste something copied before (quickshell/island/ClipCard.qml)
hl.bind(mainMod .. " + V", hl.dsp.global("quickshell:clip"))
-- Screenshot (quickshell/ShotPicker.qml): Print, or Super+A for an area
hl.bind("Print", hl.dsp.global("quickshell:shot"))
hl.bind(mainMod .. " + A", hl.dsp.global("quickshell:shot"))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"))
-- System settings (Wi-Fi, Bluetooth, sound, users); its Display/Keyboard pages do not affect Hyprland
-- gnome-control-center quits unless it thinks it runs under GNOME
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("env XDG_CURRENT_DESKTOP=GNOME gnome-control-center"))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))    -- dwindle only
-- Dictation, same key as the GNOME custom shortcut (the voxtype daemon runs as a user service)
hl.bind("CTRL + space", hl.dsp.exec_cmd("voxtype record toggle"))
-- Discord toggle mute: Right Ctrl. keyd (/etc/keyd/default.conf) sends it as F14,
-- which the default XKB keymap turns into XF86Launch5.
-- Discord registers this through the GlobalShortcuts portal; Hyprland only fires it with a bind.
hl.bind("XF86Launch5", hl.dsp.global("com.discordapp.Discord:discord-toggle-mute"))

-- Move focus with mainMod + arrow keys
-- While a window is maximized the tiles are out of sight, so the arrows go along the
-- bar's icons instead: left/up back, right/down on (quickshell/services/Windows.qml)
for dir, behind in pairs({ left = "prev", up = "prev", right = "next", down = "next" }) do
    hl.bind(mainMod .. " + " .. dir, function()
        local ws = hl.get_active_workspace()
        hl.dispatch(ws and ws.has_fullscreen and hl.dsp.global("quickshell:window-" .. behind)
            or hl.dsp.focus({ direction = dir }))
    end)
end

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Pressing in the gap at the right screen edge presses the edge of the window beside it, so
-- its scrollbar can be grabbed from there. Binds run before the click is delivered, so
-- moving the cursor first is enough.
hl.bind("mouse:272", function()
    local pos, mon, ws = hl.get_cursor_pos(), hl.get_monitor_at_cursor(), hl.get_active_workspace()
    if not (pos and mon and ws) then return end
    local gap = 10 -- gaps_out.right, the border and a pixel to spare
    if pos.x < mon.x + mon.width / mon.scale - gap then return end

    local target
    for _, w in ipairs(ws:get_windows()) do
        local right = w.at.x + w.size.x
        if pos.y >= w.at.y and pos.y < w.at.y + w.size.y then
            -- Already on a window (floating or fullscreen)
            if pos.x >= w.at.x and pos.x < right then return end
            if not w.floating and pos.x - right < gap then target = right - 2 end
        end
    end
    if target then hl.dispatch(hl.dsp.cursor.move({ x = target, y = pos.y })) end
end, { non_consuming = true })

-- Resize the focused window with mainMod + CTRL + arrows. Holding speeds up; a pause
-- (longer than the gap between key repeats) or a change of direction starts slow again.
local resizeStart, resizeGain, resizeMax = 40, 8, 160
local resizePause = 150 -- ms
local resizeStep, resizeKey, resizePress = resizeStart, nil, 0
for key, d in pairs({ left = { -1, 0 }, right = { 1, 0 }, up = { 0, -1 }, down = { 0, 1 } }) do
    hl.bind(mainMod .. " + CTRL + " .. key, function()
        if key ~= resizeKey then resizeKey, resizeStep = key, resizeStart end
        hl.dispatch(hl.dsp.window.resize({ x = d[1] * resizeStep, y = d[2] * resizeStep, relative = true }))
        resizeStep = math.min(resizeStep + resizeGain, resizeMax)

        resizePress = resizePress + 1
        local press = resizePress
        hl.timer(function()
            if press == resizePress then resizeStep = resizeStart end
        end, { timeout = resizePause, type = "oneshot" })
    end, { repeating = true })
end

-- Tiles: maximize (keeps the bar), balance the split to 50/50, swap with a neighbour
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + B", hl.dsp.layout("splitratio 1.0 exact"))
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + SHIFT + " .. dir, hl.dsp.window.swap({ direction = dir }))
end

-- Groups: several windows as tabs in one tile. ALT + arrows moves a window into the
-- group on that side, or out of its own group.
hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
-- TAB: the next tab in a group; otherwise the next window behind a maximized one, in the
-- order of the bar's icons (quickshell/services/Windows.qml)
local function tab(inGroup, behind)
    return function()
        local w = hl.get_active_window()
        hl.dispatch(w and w.group and inGroup or behind)
    end
end
hl.bind(mainMod .. " + TAB", tab(hl.dsp.group.next(), hl.dsp.global("quickshell:window-next")))
hl.bind(mainMod .. " + SHIFT + TAB", tab(hl.dsp.group.prev(), hl.dsp.global("quickshell:window-prev")))
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mainMod .. " + ALT + " .. dir, hl.dsp.window.move({ direction = dir, group_aware = true }))
end

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Commands run from the island open in a small floating terminal
hl.window_rule({
    name   = "island-run",
    match  = { class = "^island-run$" },
    float  = true,
    size   = "900 520",
    center = true,
})

-- The screenshot editor, over what you were doing
hl.window_rule({
    name   = "satty",
    match  = { class = "^com\\.gabm\\.satty$" },
    float  = true,
    center = true,
})
-- The frozen screen looks like the real one: fading it would only flash
hl.layer_rule({
    name    = "no-anim-shot",
    match   = { namespace = "^shell-shot$" },
    no_anim = true,
})

-- Bar panels grow out of their pill themselves (quickshell/bar/BarPanel.qml)
hl.layer_rule({
    name    = "no-anim-bar-panel",
    match   = { namespace = "^shell-bar-panel$" },
    no_anim = true,
})

require("workspaces")
require("hold")
