local wezterm = require("wezterm")
local config = wezterm.config_builder()

local is_darwin = wezterm.target_triple:find("darwin") ~= nil
local is_windows = wezterm.target_triple:find("windows") ~= nil

-- Rendering & Performance
config.front_end = "WebGpu"
config.max_fps = 120
config.animation_fps = 120
config.term = "xterm-256color"

-- Font (exact typography)
config.font = wezterm.font_with_fallback({
  { family = "JetBrainsMono Nerd Font", weight = "Medium" },
  { family = "MesloLGM Nerd Font" },
})
config.font_size = 14.0
config.line_height = 1.12

-- Theme & Dynamic Per-Window Frosted Glass Backgrounds (Misty Forest + Hellfire Editor)
config.colors = {
  foreground = "#f8fafc",
  background = "#08120e",
  cursor_bg = "#6ee7b7",
  cursor_fg = "#08120e",
  cursor_border = "#6ee7b7",
  selection_bg = "#134e4a",
  selection_fg = "#f8fafc",
  scrollbar_thumb = "#475569",
  split = "#334155",
  ansi = {
    "#1e293b", -- black
    "#fb7185", -- red (crisp rose)
    "#34d399", -- green (emerald)
    "#fbbf24", -- yellow (bright amber)
    "#38bdf8", -- blue (sky blue)
    "#c4b5fd", -- magenta (soft violet)
    "#67e8f9", -- cyan (bright cyan)
    "#e2e8f0", -- white
  },
  brights = {
    "#94a3b8", -- bright black (readable slate)
    "#fda4af", -- bright red
    "#6ee7b7", -- bright green
    "#fde68a", -- bright yellow
    "#7dd3fc", -- bright blue
    "#ddd6fe", -- bright magenta
    "#a5f3fc", -- bright cyan
    "#f8fafc", -- bright white
  },
}

-- Wallpapers are not shipped: drop PNGs with these names into ~/.config/wezterm/.
-- Any background whose image is missing falls back to the flat theme color.
local function file_exists(path)
  local f = io.open(path, "r")
  if f then f:close() return true end
  return false
end
local PLAIN_BG = { { source = { Color = "#08120e" }, width = "100%", height = "100%" } }
local function or_plain(layers)
  local src = layers[1] and layers[1].source
  if src and src.File and not file_exists(src.File) then return PLAIN_BG end
  return layers
end

local function image_bg(file, dim)
  dim = dim or {}
  return {
    {
      source = { File = wezterm.home_dir .. "/.config/wezterm/" .. file },
      hsb = { brightness = dim.brightness or 0.78, saturation = 0.95 },
      horizontal_align = "Center",
      vertical_align = "Middle",
    },
    { source = { Color = "#08120e" }, opacity = dim.overlay or 0.72, width = "100%", height = "100%" },
  }
end

local forest_bg = {
  {
    source = { File = wezterm.home_dir .. "/.config/wezterm/misty-forest.png" },
    hsb = { brightness = 0.78, saturation = 0.95 },
    horizontal_align = "Center",
    vertical_align = "Middle",
  },
  {
    source = { Color = "#08120e" },
    opacity = 0.72,
    width = "100%",
    height = "100%",
  },
}

local hellfire_bg = {
  {
    source = { File = wezterm.home_dir .. "/.config/wezterm/hellfire-editor.png" },
    hsb = { brightness = 0.78, saturation = 1.0 },
    horizontal_align = "Center",
    vertical_align = "Middle",
  },
  {
    source = { Color = "#140709" },
    opacity = 0.74,
    width = "100%",
    height = "100%",
  },
}

local ocean_bg = {
  {
    source = { File = wezterm.home_dir .. "/.config/wezterm/ocean-github.png" },
    hsb = { brightness = 0.78, saturation = 0.95 },
    horizontal_align = "Center",
    vertical_align = "Middle",
  },
  {
    source = { Color = "#06101c" },
    opacity = 0.74,
    width = "100%",
    height = "100%",
  },
}

local sakura_bg = {
  {
    source = { File = wezterm.home_dir .. "/.config/wezterm/sakura-editor.png" },
    hsb = { brightness = 0.78, saturation = 0.95 },
    horizontal_align = "Center",
    vertical_align = "Middle",
  },
  {
    source = { Color = "#0d0b1a" },
    opacity = 0.76,
    width = "100%",
    height = "100%",
  },
}

local aurora_bg = {
  {
    source = { File = wezterm.home_dir .. "/.config/wezterm/aurora-usage.png" },
    hsb = { brightness = 0.85, saturation = 1.0 },
    horizontal_align = "Center",
    vertical_align = "Middle",
  },
  {
    source = { Color = "#070b18" },
    opacity = 0.66,
    width = "100%",
    height = "100%",
  },
}

config.background = or_plain(forest_bg)

config.window_background_opacity = 0.88
if is_darwin then
  config.macos_window_background_blur = 28
elseif is_windows then
  config.win32_system_backdrop = "Acrylic"
  config.default_domain = "WSL:Ubuntu" -- match actual WSL distro name from `wsl -l -q`
end

-- Minimalist Window & Tab Bar (tmux manages tabs/windows)
config.window_decorations = "RESIZE"
if is_darwin then
  config.native_macos_fullscreen_mode = false
end
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true
config.window_padding = {
  left = 12,
  right = 12,
  top = 10,
  bottom = 10,
}
config.inactive_pane_hsb = {
  saturation = 0.9,
  brightness = 0.8,
}

-- macOS Option/Alt key handling (Meta/Alt shortcuts for Neovim & tmux)
if is_darwin then
  config.send_composed_key_when_left_alt_is_pressed = false
  config.send_composed_key_when_right_alt_is_pressed = false
end

-- Quality of Life
config.scrollback_lines = 10000
config.audible_bell = "Disabled"
config.adjust_window_size_when_changing_font_size = false
config.window_close_confirmation = "NeverPrompt"

-- Quick Select patterns (URLs, Git hashes, IPs, paths)
config.quick_select_patterns = {
  "[0-9a-f]{7,40}",
  "https?://\\S+",
  "\\b(?:[0-9]{1,3}\\.){3}[0-9]{1,3}\\b",
}

-- Launch maximized automatically
wezterm.on("gui-startup", function(cmd)
  local _, _, window = wezterm.mux.spawn_window(cmd or {})
  window:gui_window():maximize()
end)

-- Dynamic per-tmux-window background switcher (sakura for `editor`, hellfire for `slaves`, ocean for `github`, aurora for `usage`, misty forest elsewhere)
local last_theme = {}
local theme_backgrounds = {
  sakura = or_plain(sakura_bg),
  hellfire = or_plain(hellfire_bg),
  ocean = or_plain(ocean_bg),
  aurora = or_plain(aurora_bg),
  forest = or_plain(forest_bg),
  alpine = or_plain(image_bg("alpine-frost-mountains.png", { brightness = 0.5, overlay = 0.86 })),
  chill = or_plain(image_bg("chill.png")),
  -- tmux windows without a theme of their own: theme color only, no image
  plain = { { source = { Color = "#08120e" }, width = "100%", height = "100%" } },
}

-- local's image is supplied separately; until it exists, local falls back to plain
local LOCAL_IMAGE = wezterm.home_dir .. "/.config/wezterm/local.png"
local function local_bg_ready()
  local f = io.open(LOCAL_IMAGE, "r")
  if f then
    f:close()
    theme_backgrounds["local"] = theme_backgrounds["local"] or image_bg("local.png")
    return true
  end
  return false
end

local function apply_window_theme(window, raw_name, in_tmux)
  local overrides = window:get_config_overrides() or {}
  if overrides.window_background_opacity == 1.0 then
    return
  end

  local title = (raw_name or ""):lower()
  -- outside tmux keep the forest default; unknown tmux windows get plain
  local want = in_tmux and "plain" or "forest"
  if title == "orchestrator" or title:sub(1, 12) == "orchestrator" then
    want = "alpine"
  elseif title == "chill" or title:sub(1, 5) == "chill" then
    want = "chill"
  elseif title == "local" or title:sub(1, 5) == "local" then
    want = local_bg_ready() and "local" or "plain"
  elseif title == "editor" or title:sub(1, 6) == "editor" then
    want = "sakura"
  elseif title == "slaves" or title:sub(1, 6) == "slaves" then
    want = "hellfire"
  elseif title == "github" or title:sub(1, 6) == "github" then
    want = "ocean"
  elseif title == "usage" or title:sub(1, 5) == "usage" then
    want = "aurora"
  end

  local win_id = window:window_id()
  if last_theme[win_id] == want then
    return
  end

  last_theme[win_id] = want
  overrides.background = theme_backgrounds[want]
  window:set_config_overrides(overrides)
end

wezterm.on("user-var-changed", function(window, pane, name, value)
  if name == "TMUX_WINDOW" then
    apply_window_theme(window, value, true)
  end
end)

wezterm.on("update-status", function(window, pane)
  local vars = pane:get_user_vars() or {}
  local name = vars.TMUX_WINDOW
  local in_tmux = name ~= nil and name ~= ""
  if not in_tmux then
    name = pane:get_title()
  end
  apply_window_theme(window, name, in_tmux)
end)

-- Toggle frosted glass opacity on the fly
wezterm.on("toggle-glass-opacity", function(window)
  local overrides = window:get_config_overrides() or {}
  if overrides.window_background_opacity == 1.0 then
    overrides.window_background_opacity = nil
    overrides.macos_window_background_blur = nil
    overrides.win32_system_backdrop = nil
    overrides.background = nil
    last_theme[window:window_id()] = nil
  else
    overrides.window_background_opacity = 1.0
    overrides.background = {
      {
        source = { Color = "#08120e" },
        opacity = 1.0,
        width = "100%",
        height = "100%",
      },
    }
    if is_darwin then
      overrides.macos_window_background_blur = 0
    elseif is_windows then
      overrides.win32_system_backdrop = "Disable"
    end
  end
  window:set_config_overrides(overrides)
end)

-- Keybindings (Cmd on macOS; Ctrl+Shift / Alt on Windows since Windows intercepts Win/SUPER)
if is_darwin then
  config.keys = {
    { key = "b", mods = "SUPER", action = wezterm.action.SendKey({ key = "b", mods = "CTRL" }) },
    { key = "Enter", mods = "SUPER", action = wezterm.action.ToggleFullScreen },
    { key = "r", mods = "SUPER|SHIFT", action = wezterm.action.ReloadConfiguration },
    { key = "o", mods = "SUPER|SHIFT", action = wezterm.action.EmitEvent("toggle-glass-opacity") },
    { key = "Space", mods = "SUPER|SHIFT", action = wezterm.action.QuickSelect },
  }
else
  config.keys = {
    { key = "Enter", mods = "ALT", action = wezterm.action.ToggleFullScreen },
    { key = "r", mods = "CTRL|SHIFT", action = wezterm.action.ReloadConfiguration },
    { key = "o", mods = "CTRL|SHIFT", action = wezterm.action.EmitEvent("toggle-glass-opacity") },
    { key = "Space", mods = "CTRL|SHIFT", action = wezterm.action.QuickSelect },
  }
end

return config
