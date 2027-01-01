-- Omarchy already handles PiP. A custom Kitty app-id needs its terminal tag.
o.window("^float-term$", {
  tag = "+terminal", float = true, center = true,
  size = { "monitor_w * 0.4", "monitor_h * 0.5" },
  scroll_touchpad = 1.5, animation = "popin 87%",
})
o.window("^(pavucontrol|org\\.pulseaudio\\.pavucontrol|org\\.keepassxc\\.KeePassXC)$", { float = true })
o.window("^(obs|com\\.obsproject\\.Studio)$", {
  float = true, center = true, size = { "monitor_w * 0.6", "monitor_h * 0.7" },
})

-- Keep glyphs solid. Kitty sets the background alpha independently.
o.window("^(kitty|float-term)$", { opacity = "1.0 1.0" })

-- A new terminal comes from the right of the strip. Only keep this rule
-- through mapping, so closing a window still uses the normal exit style.
local entry = "mcb-kitty-entering"
o.window({ tag = entry, float = false, group = false, modal = false }, { animation = "slide right" })
hl.on("window.open_early", function(w)
  local ws = w.workspace
  if w.class == "kitty" and ws and not ws.special and ws.tiled_layout == "scrolling" then
    hl.dispatch(hl.dsp.window.tag({ window = w, tag = "+" .. entry }))
  end
end)
hl.on("window.open", function(w)
  if o.has_tag(w, entry) then
    hl.dispatch(hl.dsp.window.tag({ window = w, tag = "-" .. entry }))
  end
end)
