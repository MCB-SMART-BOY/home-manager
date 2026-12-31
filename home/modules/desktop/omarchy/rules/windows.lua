-- Omarchy already handles PiP. A custom Kitty app-id needs its terminal tag.
o.window("^float-term$", {
  tag = "+terminal", float = true, center = true,
  size = { "monitor_w * 0.4", "monitor_h * 0.5" },
  scroll_touchpad = 1.5,
})
o.window("^(pavucontrol|org\\.pulseaudio\\.pavucontrol|org\\.keepassxc\\.KeePassXC)$", { float = true })
o.window("^(obs|com\\.obsproject\\.Studio)$", {
  float = true, center = true, size = { "monitor_w * 0.6", "monitor_h * 0.7" },
})
