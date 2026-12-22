-- Hyprland config (Lua, Hyprland >= 0.57)
-- Reference: /usr/share/hypr/hyprland.lua, LSP stubs: /usr/share/hypr/stubs/hl.meta.lua
-- Check for errors: Hyprland --verify-config -c ~/.config/hypr/hyprland.lua


------------------
---- MONITORS ----
------------------

-- Names/descriptions: `hyprctl monitors`. Scales must divide the resolution evenly.

-- Laptop panel: no scaling
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1200@59.95",
    position = "2880x420", -- right of the Dell, bottom edges aligned
    scale    = 1,
})

-- Desk: Dell U2723QE, 2880x1620 logical (Hyprland rounds 1.33 to 4/3)
hl.monitor({
    output   = "desc:Dell Inc. DELL U2723QE 77VXZN3",
    mode     = "3840x2160@60",
    position = "0x0",
    scale    = 1.33,
})

-- Second desk: Samsung on the left, LG on the right.
-- Samsung bottom edge sits ~1cm below the LG's: 360 (bottom-aligned) + ~43px (1cm at the LG's ~0.233mm pitch)
hl.monitor({
    output   = "desc:Samsung Electric Company T24C370",
    mode     = "1920x1080@60",
    position = "0x403",
    scale    = 1,
})

hl.monitor({
    output   = "desc:LG Electronics LG ULTRAGEAR 306MAJM7M628",
    mode     = "2560x1440@165",
    position = "1920x0",
    scale    = 1,
})

-- Anything else: Hyprland's guess
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})

------------------
---- PROGRAMS ----
------------------

local terminal = "alacritty"
local launcher = [[hyprshell socat '"OpenOverview"']] -- same message hyprshell's own Super tap bind sends
local lock     = "loginctl lock-session"              -- handled by hypridle -> hyprlock

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -m fill -i ~/dotfiles/backgrounds/arch_linux.png")
    hl.exec_cmd("ironbar")
    hl.exec_cmd("swaync")        -- notification daemon (ironbar's notifications module talks to it)
    hl.exec_cmd("hyprshell run") -- launcher/overview + Alt+Tab switcher; registers its own binds (see ~/.config/hyprshell)
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Only a few tweaks; everything else uses Hyprland's defaults
hl.config({
    general = {
        gaps_out         = 8,
        border_size      = 3,
        col              = { active_border = "rgb(63d0df)" },
        resize_on_border = true,
        layout           = "dwindle", -- auto-tiling: new window splits the focused one along its longer side
    },

    decoration = {
        rounding = 8,
    },

    dwindle = {
        preserve_split = true, -- required for togglesplit (Super+O)
        force_split    = 2,    -- always split to the right/bottom, independent of the mouse position
    },

    misc = {
        force_default_wallpaper    = 0,
        disable_hyprland_logo      = true,
        disable_splash_rendering   = true,
        allow_session_lock_restore = true, -- if hyprlock hangs/crashes: `pkill hyprlock; hyprlock` from a TTY
    },

    binds = {
        movefocus_cycles_groupfirst = true,        -- Super+Left/Right walks through stacked (grouped) windows first
        window_direction_monitor_fallback = false, -- directional focus/move never jumps to the other screen
    },
})

-- Slide workspaces horizontally
-- style "slide left"/"slide right" forces the side the new workspace comes in from.
local function workspace_animation(style)
    hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "default", style = style })
end
workspace_animation("slide")
-- last -> first slides forward, not all the way back. Only applies between the lowest and
-- highest workspace IDs across all screens, so the per-screen swipe gesture handles its own.
hl.config({ animations = { workspace_wraparound = true } })

-- Windows (open/close/move/resize): 300ms with a short ease-out tail.
-- The global default is 800ms on a curve that crawls at the end. speed is in 100ms units.
hl.curve("easeOutCubic", { type = "bezier", points = { { 0.33, 1 }, { 0.68, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "easeOutCubic" })

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout          = "us,de",
        kb_variant         = ",",
        kb_options         = "caps:ctrl_modifier",

        numlock_by_default = true,

        follow_mouse       = 2, -- hovering doesn't steal keyboard focus, clicking does
        sensitivity        = 0, -- mouse speed

        touchpad           = {
            natural_scroll       = true,
            clickfinger_behavior = true,
            tap_to_click         = true,
            tap_and_drag         = true,
            drag_lock            = false,
        },
    },
})

------------------
---- GESTURES ----
------------------

-- 4-finger swipe left/right: next/previous workspace on this screen, wrapping around
-- at the ends. The built-in action = "workspace" swipe follows the fingers
-- but can't wrap; this one switches once the swipe is done.
-- Hyprland picks the slide direction from the workspace IDs, so wrapping around
-- would slide backwards: force the direction for this one switch.
local function swipe_workspace(step, enter_from)
    workspace_animation("slide " .. enter_from)
    hl.dispatch(hl.dsp.focus({ workspace = step }))
    workspace_animation("slide")
end
hl.gesture({ fingers = 4, direction = "left", action = function() swipe_workspace("m+1", "right") end })
hl.gesture({ fingers = 4, direction = "right", action = function() swipe_workspace("m-1", "left") end })

---------------------
---- KEYBINDINGS ----
---------------------

local mod = "SUPER"
local function bind(keys, dsp, opts) hl.bind(mod .. " + " .. keys, dsp, opts) end

-- Launcher: tapping Super is bound by hyprshell itself (windows.overview.key), these are the extras
bind("space", hl.dsp.exec_cmd(launcher))
bind("slash", hl.dsp.exec_cmd(launcher))

-- Session
bind("Escape", hl.dsp.exec_cmd(lock))
bind("SHIFT + Escape",
    hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Windows
bind("Q", hl.dsp.window.close())
hl.bind("ALT + F4", hl.dsp.window.close())
bind("G", hl.dsp.window.float({ action = "toggle" }))
bind("M", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
bind("F11", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
bind("O", hl.dsp.layout("togglesplit")) -- toggle split orientation
bind("S", hl.dsp.group.toggle())        -- toggle stacking (tab group)
-- Alt+Tab is bound by hyprshell itself (windows.switch)

-- Focus / move: arrows and hjkl
local dirs = {
    { "left", "h", "left" }, { "right", "l", "right" },
    { "up",   "k", "up" }, { "down", "j", "down" },
}
local mon = { left = "l", right = "r", up = "u", down = "d" }
for _, d in ipairs(dirs) do
    local arrow, vim, dir = d[1], d[2], d[3]
    for _, key in ipairs({ arrow, vim }) do
        bind(key, hl.dsp.focus({ direction = dir }))
        bind("SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
        bind("ALT + " .. key, hl.dsp.focus({ monitor = mon[dir] }))
        bind("SHIFT + ALT + " .. key, hl.dsp.window.move({ monitor = mon[dir] }))
    end
end

-- Workspaces 1-9, Super+0 = last workspace
for i = 1, 9 do
    bind(tostring(i), hl.dsp.focus({ workspace = i }))
    bind("SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
bind("0", hl.dsp.focus({ workspace = "previous" }))
bind("SHIFT + 0", hl.dsp.window.move({ workspace = "previous" }))

-- Previous/next workspace: Super+Ctrl+{Left,Up,h,k} / {Right,Down,l,j}
-- "r+1" may create a new (empty) workspace after the last one.
for _, key in ipairs({ "left", "up", "h", "k" }) do
    bind("CTRL + " .. key, hl.dsp.focus({ workspace = "r-1" }))
    bind("SHIFT + CTRL + " .. key, hl.dsp.window.move({ workspace = "r-1" }))
end
for _, key in ipairs({ "right", "down", "l", "j" }) do
    bind("CTRL + " .. key, hl.dsp.focus({ workspace = "r+1" }))
    bind("SHIFT + CTRL + " .. key, hl.dsp.window.move({ workspace = "r+1" }))
end

-- Scroll through existing workspaces with Super + mouse wheel
bind("mouse_down", hl.dsp.focus({ workspace = "e+1" }))
bind("mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize with Super + LMB/RMB drag
bind("mouse:272", hl.dsp.window.drag(), { mouse = true })
bind("mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Resize mode (Super+R grows, Super+Shift+R shrinks). Escape/Return to leave.
local function resize_submap(step)
    return function()
        local deltas = {
            left = { -step, 0 },
            right = { step, 0 },
            up = { 0, -step },
            down = { 0, step },
            h = { -step, 0 },
            l = { step, 0 },
            k = { 0, -step },
            j = { 0, step },
        }
        for key, d in pairs(deltas) do
            hl.bind(key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
        end
        hl.bind("Escape", hl.dsp.submap("reset"))
        hl.bind("Return", hl.dsp.submap("reset"))
    end
end
hl.define_submap("resize-grow", resize_submap(40))
hl.define_submap("resize-shrink", resize_submap(-40))
bind("R", hl.dsp.submap("resize-grow"))
bind("SHIFT + R", hl.dsp.submap("resize-shrink"))

-- Screenshot (region -> clipboard)
hl.bind("Print", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))

-- Media keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
    { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
    { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    -- Apps asking to be maximized would break tiling
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name     = "fix-xwayland-drags",
    match    = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})
