-- Horizontal columns, vertical workspaces. Keep the theme's focus colours.
hl.config({
  general = {
    layout = "scrolling",
    gaps_in = 3, gaps_out = 6, border_size = 1,
    no_focus_fallback = true,
  },
  decoration = {
    rounding = 18, dim_inactive = false,
    shadow = { enabled = true, range = 36, render_power = 3, offset = { 0, 6 }, color = "rgba(0b111b99)" },
  },
  scrolling = {
    column_width = 1.0,
    explicit_column_widths = "0.33333, 0.5, 0.66667",
    fullscreen_on_one_column = false,
    focus_fit_method = 1,
    follow_focus = 1,
    follow_min_visible = 1.0,
    wrap_focus = false,
    wrap_swapcol = false,
  },
  group = { group_on_movetoworkspace = false },
  binds = {
    window_direction_monitor_fallback = false,
    scroll_event_delay = 150,
    allow_workspace_cycles = true,
  },
  cursor = { warp_on_change_workspace = 0 },
})

hl.animation({ leaf = "workspaces", enabled = true, speed = 2.4, bezier = "easeOutQuint", style = "slidevert" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "easeOutQuint", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "easeOutQuint", style = "popin 94%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.3, bezier = "easeOutQuint" })
hl.layer_rule({ match = { namespace = "omarchy-notifications" }, blur = true, ignore_alpha = 0.55 })
