-- Scratchpad rules
local scratchpads = {
  { class = "^(kitty-dropterm)$", workspace = "special:term silent", animation = "slideIn" },
  { class = "^(kitty-yazi)$", workspace = "special:yazi silent" },
  { class = "^(kitty-btop)$", workspace = "special:btop silent" },
}

for _, sp in ipairs(scratchpads) do
  local rule = {
    match = { class = sp.class },
    float = true,
    workspace = sp.workspace,
    size = { "monitor_w * 0.75", "monitor_h * 0.60" },
    move = { "monitor_w * 0.125", "monitor_h * 0.05" },
  }
  if sp.animation then
    rule.animation = sp.animation
  end
  hl.window_rule(rule)
end

-- Pavucontrol
hl.window_rule({
  match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol)$" },
  float = true,
  size = { 800, 600 },
  center = true,
})

-- Floating classes
local float_classes = {
  "^([Rr]ofi)$",
  "^(xdg-desktop-portal-gtk)$",
  "^(org.gnome.Calculator)$",
  "^(nm-applet|nm-connection-editor|blueman-manager)$",
  "^(nwg-look|qt5ct|qt6ct)$",
  "^(file-roller|org.gnome.FileRoller)$",
  "^(gnome-system-monitor|org.gnome.SystemMonitor)$",
  "^(org.prismlauncher.PrismLauncher)$",
  "^(org.kde.polkit-kde-authentication-agent-1)$",
}

for _, cls in ipairs(float_classes) do
  hl.window_rule({ match = { class = cls }, float = true })
end

-- Floating dialogs (class + title)
local float_dialogs = {
  { class = "^([Tt]hunar)$", title = "(File Operation Progress)" },
  { class = "^([Tt]hunar)$", title = "(Confirm to replace files)" },
  { class = "^(code|Code)$", title = "(Add Folder to Workspace)" },
  { class = "^([Ss]team)$", title = "^((?![Ss]team).*|[Ss]team [Ss]ettings)$" },
}

for _, dlg in ipairs(float_dialogs) do
  hl.window_rule({ match = dlg, float = true })
end

-- Floating titles
local float_titles = {
  "^(Open File)$",
  "^(Volume Control)$",
  "^(Media viewer)$",
  "^(branchdialog)$",
}

for _, title in ipairs(float_titles) do
  hl.window_rule({ match = { title = title }, float = true })
end

-- Picture-in-Picture
hl.window_rule({
  match = { title = "^(Picture-in-Picture)$" },
  float = true,
  pin = true,
  size = { "monitor_w * 0.25", "monitor_h * 0.25" },
  move = { "monitor_w * 0.72", "monitor_h * 0.07" },
  opacity = "0.95 0.75",
})

-- Opacity rules
local opacities = {
  { "^([Ff]irefox|org.mozilla.firefox)$", "0.9 0.9" },
  { "^(kitty)$", "0.9 0.8" },
  { "^(code|Code)$", "0.9 0.8" },
  { "^([Tt]hunar)$", "0.9 0.8" },
  { "^(kitty-.*)$", "0.9 0.6" },
  { "^([Rr]ofi)$", "0.9 0.6" },
  { "^(neovide)$", "0.8 0.8" },
}

for _, entry in ipairs(opacities) do
  hl.window_rule({ match = { class = entry[1] }, opacity = entry[2] })
end

-- Tearing (games)
for _, cls in ipairs({ "^(cs2)$", "^(steam_app_.*)$" }) do
  hl.window_rule({ match = { class = cls }, immediate = true })
end
