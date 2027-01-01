-- Omarchy supplies the shell, system controls and per-monitor slot allocation.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")
omarchy_preinstalled_bindings = false
omarchy_default_gestures = false
require("default.hypr.omarchy")

require("hypr.monitors")
require("hypr.looknfeel")
require("hypr.rules.windows")
require("hypr.bindings")
require("hypr.input")
require("hypr.autostart")

-- Keep display-panel overrides, device toggles and workspace modes functional.
require("default.hypr.toggles")

-- Glassy bar/dock toggles set their own blur parameters. Apply one material
-- after them, without fading opaque clients or overriding reduced effects.
if hl.get_config("animations.enabled") and not o.tiny() and not o.software_rendering_defaults() then
  hl.config({
    decoration = {
      blur = {
        enabled = true, variant = "acrylic",
        size = 10, passes = 3,
        brightness = 1.0, contrast = 1.08, noise = 0.001,
        vibrancy = 0.45, vibrancy_darkness = 0.15,
        popups = true, popups_ignorealpha = 0.30,
        acrylic = {
          refraction = 36.0, bulb = 64.0,
          clarity = 0.48, aberration = 0.028,
          tint = "rgba(e6f1ff10)",
        },
      },
    },
  })
end
