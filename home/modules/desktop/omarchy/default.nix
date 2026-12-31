{ lib, pkgs, ... }:

# The host supplies Omarchy, its shell and Hyprland. Deploy the user
# overrides only. Display-panel state and mutable shell.json stay local.
let
  hyprFiles = [
    "hyprland.lua"
    "autostart.lua"
    "bindings.lua"
    "input.lua"
    "looknfeel.lua"
    "monitors.lua"
    "hyprsunset.conf"
    "xdph.conf"
    "actions/columns.lua"
    "actions/switcher.lua"
    "actions/workspaces.lua"
    "bindings/desktop.lua"
    "bindings/tiling.lua"
    "bindings/workspaces.lua"
    "overview/shell.qml"
    "rules/windows.lua"
    "scripts/capture.sh"
    "scripts/desktop.sh"
  ];
in
{
  # Ask before logging out, even on hosts without Omarchy's optional apps.
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.zenity ];

  xdg.configFile = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
    {
      "omarchy/shell.toml".source = ./shell.toml;
    }
    // lib.listToAttrs (
      map (file: lib.nameValuePair "hypr/${file}" { source = ./. + "/${file}"; }) hyprFiles
    )
  );
}
