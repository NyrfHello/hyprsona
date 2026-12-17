-- ============================================================================
-- GLOBAL VARIABLES & INITIAL CONFIGURATION
-- Defines core modifiers, default command prefixes, authentication helpers,
-- workspace counts, monitor identifiers, and AZERTY physical keycode mappings.
-- ============================================================================

local mainMod = "SUPER"
local noctCall = "noctalia msg "
local launchPrefix = "uwsm app -- " -- if you are not using UWSM, make this empty (e.g. "")

-- Set total number of standard workspaces
local NUM_WPM = 8

-- Define Monitor references if not already defined globally
local MONITOR1 = MONITOR1 or "1"
local MONITOR2 = MONITOR2 or "2"
local MONITOR3 = MONITOR3 or "3"
local MONITOR4 = MONITOR4 or "4"
local MONITOR5 = MONITOR5 or "5"
local MONITOR6 = MONITOR6 or "6"
local MONITOR7 = MONITOR7 or "7"
local MONITOR8 = MONITOR8 or "8"

-- AZERTY Keyboard Layout Fix:
-- Maps logical digit/position (0..11) to physical evdev keycodes
-- 1..9 => 10..18, 0 => 19, 10 => 20 (minus/bracket), 11 => 21 (equals)
local function digitCode(d)
	if d == 0 then
		return "code:19"
	end
	if d == 10 then
		return "code:20"
	end
	if d == 11 then
		return "code:21"
	end
	return "code:" .. (9 + d)
end

-- ============================================================================
-- TWO-STEP CONFIRMATION LOCK MANAGER
-- Requires right-click (mouse:273) within 2.5 seconds to reveal the pkexec prompt.
-- Any other keypress or mouse action cancels immediately.
-- Consecutive locked shortcuts switch the target and reset the 2.5s timer.
-- ============================================================================

local pending_locked_cmd = nil
local locked_session_token = 0
local locked_binds = {}

local function cancel_locked()
	locked_session_token = locked_session_token + 1
	pending_locked_cmd = nil
	hl.dispatch(hl.dsp.submap("reset"))
end

local function prepare_locked(cmd)
	locked_session_token = locked_session_token + 1
	local current_token = locked_session_token
	pending_locked_cmd = cmd
	hl.dispatch(hl.dsp.submap("locked_confirm"))

	hl.timer(function()
		if current_token == locked_session_token then
			cancel_locked()
		end
	end, { timeout = 1725, type = "oneshot" })
end

local function confirm_locked()
	if pending_locked_cmd then
		local cmd = pending_locked_cmd
		locked_session_token = locked_session_token + 1
		pending_locked_cmd = nil
		hl.dispatch(hl.dsp.submap("reset"))
		hl.exec_cmd(cmd)
	else
		cancel_locked()
	end
end

local term_lock = "/tmp/.lock_term"
local term_check = "find /tmp/.lock_term -newermt '-30 seconds' 2>/dev/null"

local function is_cached(check_cmd)
	if not check_cmd then
		return false
	end
	local handle = io.popen(check_cmd)
	if not handle then
		return false
	end
	local out = handle:read("*a")
	handle:close()
	return out ~= nil and out ~= ""
end

local function bind_locked(key, target_cmd, opts, lock_file, check_cmd, raw_command)
	local full_cmd
	if raw_command then
		full_cmd = target_cmd
	elseif lock_file then
		full_cmd = string.format(
			'(printf "#!/bin/sh\\ntrue\\n" > /tmp/locked && chmod +x /tmp/locked && timeout 7.5s pkexec /tmp/locked && rm -f /tmp/locked && touch %s) >/dev/null 2>&1 && (%s)',
			lock_file,
			target_cmd
		)
	else
		full_cmd = string.format(
			'(printf "#!/bin/sh\\ntrue\\n" > /tmp/locked && chmod +x /tmp/locked && timeout 7.5s pkexec /tmp/locked && rm -f /tmp/locked) >/dev/null 2>&1 && (%s)',
			target_cmd
		)
	end

	local function on_trigger()
		if is_cached(check_cmd) then
			hl.exec_cmd(target_cmd)
		else
			prepare_locked(full_cmd)
		end
	end

	local function on_submap()
		if is_cached(check_cmd) then
			cancel_locked()
			hl.exec_cmd(target_cmd)
		else
			prepare_locked(full_cmd)
		end
	end

	table.insert(locked_binds, { key = key, on_submap = on_submap, opts = opts })
	hl.bind(key, on_trigger, opts)
end

local function bind_confirm(key, target_cmd, opts)
	local function on_action()
		prepare_locked(target_cmd)
	end
	table.insert(locked_binds, { key = key, on_submap = on_action, opts = opts })
	hl.bind(key, on_action, opts)
end

-- ============================================================================
-- WINDOW MANAGEMENT
-- Controls window lifecycle (close/kill), states (floating, fullscreen,
-- minimize/scratchpad), directional focus, moving, swapping, resizing, and zoom.
-- ============================================================================

-- Window Lifecycle & Layout States (Close, Kill, Float, Fullscreen, Split)
-- hl.bind(mainMod .. " + Escape",    hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + CTRL + SHIFT + Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + ALT + F", hl.dsp.window.fullscreen())
hl.bind("ALT + TAB", hl.dsp.layout("togglesplit"))

-- Directional Window Focus & Window Switcher
hl.bind(mainMod .. " + Left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + Right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + Up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + Down", hl.dsp.focus({ direction = "down" }))
-- hl.bind("ALT + Tab",               hl.dsp.window.cycle_next())
-- hl.bind(mainMod .. " + P",         hl.dsp.exec_cmd(noctCall .. "window-switcher hold all"))

-- Move Active Window Directionally Within Current Workspace
hl.bind(mainMod .. " + SHIFT + Up", hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + Left", hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + Down", hl.dsp.window.move({ direction = "d" }))

-- Move Active Window Directly to Specific Monitors (1..8, 0)
-- hl.bind(mainMod .. " + " .. digitCode(1), hl.dsp.window.move({ monitor = MONITOR1 }))
-- hl.bind(mainMod .. " + " .. digitCode(2), hl.dsp.window.move({ monitor = MONITOR2 }))
-- hl.bind(mainMod .. " + " .. digitCode(3), hl.dsp.window.move({ monitor = MONITOR3 }))
-- hl.bind(mainMod .. " + " .. digitCode(4), hl.dsp.window.move({ monitor = MONITOR4 }))
-- hl.bind(mainMod .. " + " .. digitCode(5), hl.dsp.window.move({ monitor = MONITOR5 }))
-- hl.bind(mainMod .. " + " .. digitCode(6), hl.dsp.window.move({ monitor = MONITOR6 }))
-- hl.bind(mainMod .. " + " .. digitCode(7), hl.dsp.window.move({ monitor = MONITOR7 }))
-- hl.bind(mainMod .. " + " .. digitCode(8), hl.dsp.window.move({ monitor = MONITOR8 }))
-- hl.bind(mainMod .. " + " .. digitCode(0), hl.dsp.window.move({ monitor = MONITOR0 }))

-- Move Active Window Across Adjacent Monitors & Workspaces (Keyboard & Scroll)
hl.bind(mainMod .. " + SHIFT + mouse_up", hl.dsp.window.move({ monitor = "-1" }))
hl.bind(mainMod .. " + SHIFT + mouse_down", hl.dsp.window.move({ monitor = "+1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + Right", hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + Left", hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + mouse_up", hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + mouse_down", hl.dsp.window.move({ workspace = "m+1" }))

-- Resize Active Window with Keyboard (repeating = true allows holding the key)
-- hl.bind(mainMod .. " + ALT + Right", hl.dsp.window.resize({ x = 20,  y = 0,   relative = true }), { repeating = true })
-- hl.bind(mainMod .. " + ALT + Left",  hl.dsp.window.resize({ x = -20, y = 0,   relative = true }), { repeating = true })
-- hl.bind(mainMod .. " + ALT + Up",    hl.dsp.window.resize({ x = 0,   y = -20, relative = true }), { repeating = true })
-- hl.bind(mainMod .. " + ALT + Down",  hl.dsp.window.resize({ x = 0,   y = 20,  relative = true }), { repeating = true })

-- Set Exact Pixel Size on a Floating Window (1280x720)
-- hl.bind(mainMod .. " + ALT + 0", hl.dsp.window.resize({ x = 1280, y = 720, relative = false }))

-- Mouse Window Dragging & Resizing (requires { mouse = true } flag)
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Move Active Window to Workspaces (1..NUM_WPM) and Follow Focus
for i = 1, NUM_WPM do
	hl.bind(mainMod .. " + SHIFT + CTRL + " .. digitCode(i), hl.dsp.window.move({ workspace = tostring(i) }))
end

-- Swap Active Tile Directly with Adjacent Neighbor (Left, Right, Up, Down)
hl.bind(mainMod .. " + ALT + Left", hl.dsp.window.swap({ direction = "l" }))
hl.bind(mainMod .. " + ALT + Right", hl.dsp.window.swap({ direction = "r" }))
hl.bind(mainMod .. " + ALT + Up", hl.dsp.window.swap({ direction = "u" }))
hl.bind(mainMod .. " + ALT + Down", hl.dsp.window.swap({ direction = "d" }))

-- Toggle Terminal Window Swallowing
-- hl.bind(mainMod .. " + Backspace", hl.dsp.window.toggle_swallow())

-- Move Active Window Silently to Workspaces (1..NUM_WPM) Without Following Focus
-- for i = 1, NUM_WPM do
--     hl.bind(mainMod .. " + SHIFT + ALT + " .. digitCode(i), hl.dsp.window.move({ workspace = tostring(i), follow = false }))
-- end

-- Window Minimize / Restore Toggle:
-- Tags the focused window as "+minimized" and stashes it in "special:minimized"
local is_minimized = false

hl.bind(mainMod .. " + SHIFT + grave", function()
	if not is_minimized then
		-- 1. Minimize the currently focused window
		hl.dispatch(hl.dsp.window.tag({ tag = "+minimized" }))
		hl.dispatch(hl.dsp.window.move({
			workspace = "special:minimized",
			follow = false,
		}))
		is_minimized = true
	else
		-- 2. Restore the tagged window back to the current workspace (+0)
		hl.dispatch(hl.dsp.window.move({
			window = "tag:minimized",
			workspace = "+0",
			follow = true,
		}))
		hl.dispatch(hl.dsp.window.tag({
			window = "tag:minimized",
			tag = "-minimized",
		}))
		is_minimized = false
	end
end)

-- Screen / Cursor Zoom Controls (Clamped between 1.0x and 3.0x)
local function zoomfunction(value)
	local zoomvalue = hl.get_config("cursor:zoom_factor")
	if (zoomvalue + value) > 3.0 then
		hl.config({ cursor = { zoom_factor = 3.0 } })
	elseif (zoomvalue + value) < 1.0 then
		hl.config({ cursor = { zoom_factor = 1.0 } })
	else
		hl.config({ cursor = { zoom_factor = zoomvalue + value } })
	end
end

-- Standard Keyboard Zoom In/Out
hl.bind("SHIFT + ALT + Minus", function()
	zoomfunction(-0.3)
end, { repeating = true })
hl.bind("SHIFT + ALT + Plus", function()
	zoomfunction(0.3)
end, { repeating = true })

-- Numpad / Keypad Zoom In/Out (code:82 = KP_Subtract, code:86 = KP_Add)
hl.bind(mainMod .. " + code:82", function()
	zoomfunction(-0.3)
end, { repeating = true })
hl.bind(mainMod .. " + code:86", function()
	zoomfunction(0.3)
end, { repeating = true })

-- ============================================================================
-- SHELL PANELS, LAUNCHERS & SESSION POWER CONTROLS
-- Toggles Noctalia desktop panels (settings, control center, bluetooth, audio,
-- weather, network, app launcher, emoji picker) and system power states.
-- ============================================================================

-- Noctalia Shell Panels & Quick Launchers
-- hl.bind(mainMod .. " + Return",        hl.dsp.exec_cmd(launchPrefix .. TERMINAL .. " -e btop"))
bind_confirm(mainMod .. " + ALT + Z", noctCall .. "settings-toggle")
bind_confirm(mainMod .. " + ALT + H", noctCall .. "panel-toggle control-center")
bind_confirm(mainMod .. " + ALT + B", noctCall .. "panel-toggle control-center bluetooth")
bind_confirm(mainMod .. " + ALT + A", noctCall .. "panel-toggle control-center audio")
bind_confirm(mainMod .. " + ALT + M", noctCall .. "panel-toggle control-center weather")
bind_confirm(mainMod .. " + ALT + S", noctCall .. "panel-toggle control-center system")
bind_confirm(mainMod .. " + ALT + P", noctCall .. "panel-toggle control-center power")
hl.bind(mainMod .. " + SHIFT + CTRL + ALT + P", hl.dsp.exec_cmd("noctalia msg power-set power-saver"))
bind_confirm(mainMod .. " + ALT + N", noctCall .. "panel-toggle control-center network")
bind_locked(mainMod .. " + SHIFT + Tab", noctCall .. "panel-toggle launcher")
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd(noctCall .. "panel-toggle launcher /emo"))
bind_locked(mainMod .. " + ALT + U", "kitty -e smfl")

-- hl.bind(mainMod .. " + BackSpace",  hl.dsp.exec_cmd("noctalia msg plugin noctalia/screen_recorder:service all toggle"))
-- hl.bind(mainMod .. " + L",          hl.dsp.exec_cmd(noctCall .. "session lock"))
-- hl.bind(mainMod .. " + ALT + ESCAPE", hl.dsp.exec_cmd(noctCall .. "panel-toggle session"))

-- System Shutdown (mainMod held first, supports both orders of Q and Escape)
hl.bind(mainMod .. " + Q + Escape", hl.dsp.exec_cmd("systemctl --no-wall poweroff"))
hl.bind(mainMod .. " + Escape + Q", hl.dsp.exec_cmd("systemctl --no-wall poweroff"))

-- System Reboot (mainMod held first, supports both orders of R and Escape)
hl.bind(mainMod .. " + R + Escape", hl.dsp.exec_cmd("systemctl --no-wall reboot"))
hl.bind(mainMod .. " + Escape + R", hl.dsp.exec_cmd("systemctl --no-wall reboot"))

-- Reboot to UEFI Firmware / BIOS Setup (mainMod held first, both orders of B and Escape)
-- hl.bind(mainMod .. " + B + Escape", hl.dsp.exec_cmd("systemctl --no-wall reboot --firmware-setup"))
-- hl.bind(mainMod .. " + Escape + B", hl.dsp.exec_cmd("systemctl --no-wall reboot --firmware-setup"))

-- Exit Hyprland / Log Out Session (mainMod held first, both orders of L and Escape)
hl.bind(mainMod .. " + E + Escape", hl.dsp.exec_cmd("hyprctl dispatch exit"))
hl.bind(mainMod .. " + Escape + E", hl.dsp.exec_cmd("hyprctl dispatch exit"))

-- Screenlock Noctalia (mainMod held first, both orders of L and Escape)
hl.bind(mainMod .. " + L + Escape", hl.dsp.exec_cmd(noctCall .. "session lock"))
hl.bind(mainMod .. " + Escape + L", hl.dsp.exec_cmd(noctCall .. "session lock"))

-- Screen Brightness / Restore Toggle (both orders of S and Escape)
hl.bind(
	mainMod .. " + S + Escape",
	hl.dsp.exec_cmd("sh -c 'if [ $(brightnessctl g) -gt 0 ]; then brightnessctl -s set 0; else brightnessctl -r; fi'")
)
hl.bind(
	mainMod .. " + Escape + S",
	hl.dsp.exec_cmd("sh -c 'if [ $(brightnessctl g) -gt 0 ]; then brightnessctl -s set 0; else brightnessctl -r; fi'")
)

-- Caffeine Mode (Inhibit Idle / Auto-Sleep)
hl.bind(mainMod .. " + Escape + D", hl.dsp.exec_cmd("noctalia msg caffeine-toggle"))
hl.bind(mainMod .. " + D + Escape", hl.dsp.exec_cmd("noctalia msg caffeine-toggle"))

-- ============================================================================
-- HARDWARE FUNCTION KEYS (AUDIO, WEBCAM, MEDIA & BRIGHTNESS)
-- Maps dedicated XF86 media/hardware keys; works even when session is locked.
-- ============================================================================

-- Volume & Microphone Controls
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(noctCall .. "volume-up 1"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(noctCall .. "volume-down 1"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(noctCall .. "volume-mute"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(noctCall .. "mic-mute"), { locked = true }) -- Fn+F8: mute/unmute mic

-- Webcam Driver Toggle (ASUS Fn+F10 = XF86WebCam):
-- Toggles the UVC webcam off/on by unbinding/rebinding the uvcvideo driver (needs passwordless sudo rule).
-- hl.bind("XF86WebCam",            hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/camera-toggle-user"), { locked = true })

-- Touchpad Toggle (ASUS Fn+F6 = XF86TouchpadToggle, with Super+Alt+T fallback)
hl.bind("XF86TouchpadToggle", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/touchpad-toggle"), { locked = true })
hl.bind("XF86TouchpadOff", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/touchpad-toggle"), { locked = true })
hl.bind("XF86TouchpadOn", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/touchpad-toggle"), { locked = true })

-- Media Playback Transport Controls
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(noctCall .. "media toggle"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(noctCall .. "media toggle"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(noctCall .. "media next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(noctCall .. "media previous"), { locked = true })

-- Display Backlight Brightness Controls
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(noctCall .. "brightness-up 1"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noctCall .. "brightness-down 1"), { locked = true, repeating = true })

-- ============================================================================
-- DESKTOP UTILITIES, APPLICATION SHORTCUTS & WEB LAUNCHERS
-- Covers screen capture, color picker, wallpaper switcher, pkexec-protected
-- desktop applications, local XAMPP server controls, and browser quick-links.
-- ============================================================================

-- Screen Capture & Color Picker
bind_confirm(mainMod .. " + ALT + O ", "hyprpicker -a -n")
hl.bind("Print", hl.dsp.exec_cmd(noctCall .. "screenshot-region"))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(noctCall .. "screenshot-fullscreen"))

-- Theming & Wallpaper Picker
bind_confirm(mainMod .. " + ALT + W", noctCall .. "panel-toggle nomadcxx/gslapper:picker")

-- Clipboard History Manager
-- bind_confirm(mainMod .. " + ALT + V ", noctCall .. "panel-toggle clipboard")

-- Dedicated Software & Website Launch Binds
-- Q is for system
-- Keybinds Are Empty = n/A

-- Media, Creative, Gaming & System Monitoring Apps
bind_confirm(mainMod .. " + SHIFT + Z", "audacious")
bind_confirm(mainMod .. " + SHIFT + V", "wordcraft")
bind_confirm(mainMod .. " + SHIFT + K", "/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=sober org.vinegarhq.Sober")
bind_confirm(mainMod .. " + SHIFT + B", "kitty -e btop")
bind_locked(mainMod .. " + SHIFT + O", "kitty -e agy")
bind_locked(mainMod .. " + SHIFT + N", "kitty -e ncdu")
bind_locked(mainMod .. " + SHIFT + U", "kitty -e cachyos-hello")
bind_confirm(mainMod .. " + SHIFT + F", "gridcraft")
-- bind_confirm(mainMod .. " + SHIFT + H", "horizon-launcher")
-- bind_confirm(mainMod .. " + SHIFT + M", "horizon")

-- ============================================================================
-- BROWSER & WEB APPLICATION SUBMAP (SUPER + SHIFT + S)
-- - Tap a letter -> enters locked_confirm (right-click / KP_Enter to open site)
-- - Press KP_Enter / right-click immediately, or touch nothing -> opens plain browser
-- - Press Escape, left-click, or any unmapped key -> cancels
-- ============================================================================
local web_session_token = 0

local function cancel_web()
	web_session_token = web_session_token + 1
	hl.dispatch(hl.dsp.submap("reset"))
end

local function open_plain_browser()
	web_session_token = web_session_token + 1
	hl.dispatch(hl.dsp.submap("reset"))
	hl.exec_cmd(BROWSER)
end

local function enter_web_submap()
	web_session_token = web_session_token + 1
	local current_token = web_session_token
	hl.dispatch(hl.dsp.submap("web_apps"))

	hl.timer(function()
		if current_token == web_session_token then
			open_plain_browser() -- swap to cancel_web() if you want timeout to cancel instead
		end
	end, { timeout = 1725, type = "oneshot" })
end

-- Main bind: SUPER + SHIFT + S
hl.bind(mainMod .. " + SHIFT + S", enter_web_submap, { description = "Open browser / web apps" })

-- Allow switching into web_apps seamlessly if already in locked_confirm
table.insert(locked_binds, {
	key = mainMod .. " + SHIFT + S",
	on_submap = function()
		locked_session_token = locked_session_token + 1
		pending_locked_cmd = nil
		enter_web_submap()
	end,
})

local web_apps = {
	{ key = "y", cmd = BROWSER .. " https://youtube.com" },
	{ key = "g", cmd = BROWSER .. " https://github.com/nyrfhello" },
	{ key = "a", cmd = BROWSER .. " https://gemini.google.com/u/2/app" },
	{ key = "p", cmd = BROWSER .. " https://pinterest.com" },
	{ key = "r", cmd = BROWSER .. " https://reddit.com" },
	{ key = "d", cmd = BROWSER .. " https://discord.com/channels/@me" },
	{ key = "c", cmd = BROWSER .. " https://canva.com" },
	{ key = "x", cmd = BROWSER .. " https://x.com" },
	{ key = "t", cmd = BROWSER .. " https://tiktok.com/foryou" },
	{ key = "m", cmd = BROWSER .. " https://mail.google.com/mail/u/1/#inbox" },
	{ key = "i", cmd = BROWSER .. " --incognito" },
}

hl.define_submap("web_apps", function()
	-- Website letters -> hand off to locked_confirm
	-- Covers releasing SUPER/SHIFT or still holding either/both
	for _, app in ipairs(web_apps) do
		local function pick_app()
			web_session_token = web_session_token + 1
			prepare_locked(app.cmd)
		end
		hl.bind(app.key, pick_app)
		hl.bind(mainMod .. " + " .. app.key, pick_app)
		hl.bind("SHIFT + " .. app.key, pick_app)
		hl.bind(mainMod .. " + SHIFT + " .. app.key, pick_app)
	end

	-- Immediate plain browser on KP_Enter or right-click (with or without held modifiers)
	local browser_confirm_keys = {
		{ key = "KP_Enter" },
		{ key = mainMod .. " + KP_Enter" },
		{ key = "SHIFT + KP_Enter" },
		{ key = mainMod .. " + SHIFT + KP_Enter" },
		{ key = "mouse:273", mouse = true },
		{ key = mainMod .. " + mouse:273", mouse = true },
		{ key = "SHIFT + mouse:273", mouse = true },
		{ key = mainMod .. " + SHIFT + mouse:273", mouse = true },
	}
	for _, k in ipairs(browser_confirm_keys) do
		hl.bind(k.key, open_plain_browser, k.mouse and { mouse = true } or nil)
	end

	-- Cancel on Escape, other mouse buttons, or any unmapped key
	hl.bind("escape", cancel_web)
	for _, m in ipairs({ "mouse:272", "SUPER + mouse:272", "SHIFT + mouse:272", "mouse:274", "mouse_up", "mouse_down" }) do
		hl.bind(m, cancel_web, { mouse = true })
	end
	hl.bind("catchall", cancel_web)
end)

-- Core Desktop Apps (Terminal has 30-second Linux find grace period; others standalone)
bind_locked(mainMod .. " + SHIFT + R", launchPrefix .. TERMINAL, nil, term_lock, term_check)
bind_locked(mainMod .. " + SHIFT + E", launchPrefix .. " " .. FILE_MANAGER)
bind_locked(mainMod .. " + SHIFT + X", launchPrefix .. " " .. EDITOR)
bind_confirm(mainMod .. " + SHIFT + L", "/home/nyrfhello/.local/bin/launch-game")
bind_confirm(mainMod .. " + ALT + L", "/home/nyrfhello/.local/bin/launch-game steam://rungameid/1973530")
bind_locked(mainMod .. " + SHIFT + D", launchPrefix .. " " .. MESSAGE)
bind_locked(mainMod .. " + SHIFT + C", launchPrefix .. " " .. CODE)
bind_locked(mainMod .. " + ALT + C", launchPrefix .. " " .. CODE2)
bind_locked(mainMod .. " + SHIFT + W", launchPrefix .. " " .. CHAT)

-- Terminal Visualizers, Clocks & Toys (30-minute terminal unlock session cache)
-- hl.bind(mainMod .. " + R + C",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e cava'))
-- hl.bind(mainMod .. " + R + T",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e tty-clock -c'))
-- hl.bind(mainMod .. " + R + S",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e sptlrx --player mpris'))
-- hl.bind(mainMod .. " + R + P",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e pipes.sh -p4'))
-- hl.bind(mainMod .. " + R + L",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e lavat'))
-- hl.bind(mainMod .. " + R + U",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e unimatrix'))
-- hl.bind(mainMod .. " + R + M",      hl.dsp.exec_cmd('([ -n "$(find /tmp/.lock_term -mmin -30 2>/dev/null)" ] || pkexec touch /tmp/.lock_term) && ' .. launchPrefix .. TERMINAL .. ' -e mousiki'))

-- Horizon multiplayer start
bind_locked(
	mainMod .. " + ALT + M",
	'sh -c \'if systemctl is-active --quiet tailscaled; then ACT=stop; MSG="Tailscale Stopped"; else ACT=start; MSG="Tailscale Started"; fi; (printf "#!/bin/sh\\nsystemctl $ACT tailscaled\\n" > /tmp/locked && chmod +x /tmp/locked && timeout 7.5s pkexec /tmp/locked && rm -f /tmp/locked) >/dev/null 2>&1 && (noctalia msg notification-show "Tailscale" "$MSG" 2>/dev/null || notify-send "Tailscale" "$MSG")\'',
	nil,
	nil,
	nil,
	true
)

-- Local XAMPP Web Server Toggle
bind_locked(
	mainMod .. " + ALT + X",
	'sh -c \'if pgrep -f "/opt/lampp/.*([h]ttpd|[m]ysqld)" >/dev/null; then CMD="/opt/lampp/lampp stop"; MSG="XAMPP Stopped"; else CMD="/opt/lampp/lampp start && chown -R '
		.. (os.getenv("USER") or "nyrfhello")
		.. ":"
		.. (os.getenv("USER") or "nyrfhello")
		.. ' /opt/lampp/htdocs"; MSG="XAMPP Started"; fi; (printf "#!/bin/sh\\n%s\\n" "$CMD" > /tmp/locked && chmod +x /tmp/locked && timeout 7.5s pkexec /tmp/locked && rm -f /tmp/locked) >/dev/null 2>&1 && (noctalia msg notification-show "XAMPP" "$MSG" 2>/dev/null || notify-send "XAMPP" "$MSG")\'',
	nil,
	nil,
	nil,
	true
)

-- Waydroid Toggle (Start / Stop only; keeps waydroid-container disabled at boot)
bind_confirm(mainMod .. " + SHIFT + CTRL + ALT + W", "/home/nyrfhello/.local/bin/waydroid-toggle")

-- ============================================================================
-- WORKSPACE NAVIGATION, MULTI-MONITOR FOCUS & SYSTEM MAINTENANCE
-- Handles switching directly to workspaces, cycling adjacent workspaces,
-- scratchpad toggles, classroom-protected network toggle, caffeine, and RAM flush.
-- ============================================================================

-- Direct Monitor Focus (Monitors 1..8, 0)
-- hl.bind(mainMod .. " + ALT + " .. digitCode(1), hl.dsp.focus({ monitor = MONITOR1 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(2), hl.dsp.focus({ monitor = MONITOR2 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(3), hl.dsp.focus({ monitor = MONITOR3 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(4), hl.dsp.focus({ monitor = MONITOR4 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(5), hl.dsp.focus({ monitor = MONITOR5 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(6), hl.dsp.focus({ monitor = MONITOR6 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(7), hl.dsp.focus({ monitor = MONITOR7 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(8), hl.dsp.focus({ monitor = MONITOR8 }))
-- hl.bind(mainMod .. " + ALT + " .. digitCode(0), hl.dsp.focus({ monitor = MONITOR0 }))

-- Absolute Workspace Focus (Supports both SUPER + SHIFT and SHIFT + SUPER modifier orders)
-- Workspaces 1..NUM_WPM
for i = 1, NUM_WPM do
	-- SUPER + SHIFT
	hl.bind(mainMod .. " + SHIFT + " .. digitCode(i), hl.dsp.focus({ workspace = tostring(i) }))
	-- SHIFT + SUPER
	hl.bind("SHIFT + " .. mainMod .. " + " .. digitCode(i), hl.dsp.focus({ workspace = tostring(i) }))
end

-- Alternative Workspace Focus Using SUPER + ALT (1..NUM_WPM)
-- for i = 1, NUM_WPM do
--     hl.bind(mainMod .. " + TAB + " .. digitCode(i), hl.dsp.focus({ workspace = tostring(i) }))
-- end

-- Relative Workspace Navigation (Next, Previous, and Next Empty Workspace on Current Monitor)
hl.bind(mainMod .. " + SHIFT + Right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + SHIFT + Left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + SHIFT + Down", hl.dsp.focus({ workspace = "emptym" }))

-- Mouse Wheel Workspace Cycling on Current Monitor
hl.bind(mainMod .. " + SHIFT + mouse_down", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + SHIFT + mouse_up",   hl.dsp.focus({ workspace = "m+1" }))

-- Special Workspace (Scratchpad) Move & Toggle
-- hl.bind(mainMod .. " + SHIFT + S",     hl.dsp.window.move({ workspace = "special" }))
-- hl.bind(mainMod .. " + S",             hl.dsp.window.toggle_special())

-- Network Killswitch / Toggle (Hold Super + Ctrl + Shift + Alt, then press Return - Classroom Protected)
bind_locked(mainMod .. " + CTRL + SHIFT + ALT + Return", "/home/nyrfhello/.local/bin/toggle-network")

-- System Memory / RAM Cache Flush (Interactive & Silent Numpad Trigger)
hl.bind(mainMod .. " + CTRL + SHIFT + ALT + Backspace", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/clean-ram"))
-- hl.bind("KP_Enter", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/clean-ram --silent"))

-- Silent Faillock Lockout Failsafe Reset
hl.bind(mainMod .. " + CTRL + SHIFT + ALT + mouse:273", hl.dsp.exec_cmd("/home/nyrfhello/.local/bin/faillock-failsafe"))

-- ============================================================================
-- LOCKED CONFIRMATION SUBMAP DEFINITION
-- Activates whenever any locked shortcut is pressed. Right-click (mouse:273)
-- executes confirmation. Any other key/mouse click cancels. Consecutive locked
-- shortcuts switch targets and reset the 2.5s window.
-- ============================================================================
hl.define_submap("locked_confirm", function()
	-- Confirmation triggers: Right-click (mouse:273) or KP_Enter (with or without held modifiers)
	local confirm_keys = {
		-- Right-click mouse triggers
		{ key = "mouse:273", mouse = true },
		{ key = "SUPER + mouse:273", mouse = true },
		{ key = "SHIFT + mouse:273", mouse = true },
		{ key = "ALT + mouse:273", mouse = true },
		{ key = "CTRL + mouse:273", mouse = true },
		{ key = "SUPER + SHIFT + mouse:273", mouse = true },
		{ key = "SUPER + ALT + mouse:273", mouse = true },
		{ key = "SUPER + CTRL + mouse:273", mouse = true },
		{ key = "SUPER + CTRL + SHIFT + mouse:273", mouse = true },
		{ key = "SUPER + CTRL + SHIFT + ALT + mouse:273", mouse = true },

		-- Keypad Enter triggers
		{ key = "KP_Enter" },
		{ key = "SUPER + KP_Enter" },
		{ key = "SHIFT + KP_Enter" },
		{ key = "ALT + KP_Enter" },
		{ key = "CTRL + KP_Enter" },
		{ key = "SUPER + SHIFT + KP_Enter" },
		{ key = "SUPER + ALT + KP_Enter" },
		{ key = "SUPER + CTRL + KP_Enter" },
		{ key = "SUPER + CTRL + SHIFT + KP_Enter" },
		{ key = "SUPER + CTRL + SHIFT + ALT + KP_Enter" },
	}
	for _, k in ipairs(confirm_keys) do
		hl.bind(k.key, confirm_locked, k.mouse and { mouse = true } or nil)
	end

	-- Allow switching to another locked shortcut seamlessly within the 2.5s window
	for _, b in ipairs(locked_binds) do
		hl.bind(b.key, b.on_submap, b.opts)
	end

	-- Any other mouse button immediately cancels
	local cancel_mouse_keys = {
		"mouse:272",
		"SUPER + mouse:272",
		"SHIFT + mouse:272",
		"mouse:274",
		"mouse_up",
		"mouse_down",
	}
	for _, k in ipairs(cancel_mouse_keys) do
		hl.bind(k, cancel_locked, { mouse = true })
	end

	-- Escape cancels explicitly五
	hl.bind("escape", cancel_locked)

	-- Any other keyboard key immediately cancels
	hl.bind("catchall", cancel_locked)
end)

-- 日本五 (Toggle input method between normal and Japanese)
hl.bind(mainMod .. " + ALT + Return", hl.dsp.exec_cmd("fcitx5-remote -t"))
