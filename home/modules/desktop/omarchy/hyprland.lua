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
hl.config({ decoration = { blur = { size = 8, passes = 2 } } })
