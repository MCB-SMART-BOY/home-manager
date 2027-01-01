{ lib, pkgs, ... }:

# The host supplies Omarchy, its shell and Hyprland. Deploy the user
# overrides only. Display-panel state and mutable shell.json stay local.
let
  wpeId = "lbarto12.omarchy-wpe";
  # Scope renderer compatibility fixes to the Omarchy plugin. Noctalia keeps
  # the stock linux-wallpaperengine from the shared user profile.
  wpeRenderer = pkgs.linux-wallpaperengine.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./linux-wallpaperengine-compat.patch ];
  });
  wpePath = lib.makeBinPath [
    wpeRenderer
    pkgs.util-linux # setsid and flock for wpe.sh
    pkgs.jq
  ];

  wpePlugin = pkgs.applyPatches {
    name = "omarchy-wpe";
    src = pkgs.fetchFromGitHub {
      owner = "lbarto12";
      repo = "omarchy-wpe";
      rev = "602fe447a0585b28e9453f7b9b867b5a02488182";
      hash = "sha256-nrLM5bllhshNmEcVp0eMzjUvCOvT5I3kLFES0w3NquM=";
    };
    patches = [ ./omarchy-wpe.patch ];
  };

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

  # Enable the overlay and service without adding a bar widget. Omarchy owns
  # shell.json, so keep its other settings and any explicit disable intact.
  home.activation.enableOmarchyWpe = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      (
        target="$HOME/.config/omarchy/shell.json"
        [[ ! -L "$target" && ! -v DRY_RUN ]] || exit 0
        before=$(stat -c '%d:%i:%y' "$target" 2>/dev/null || true)
        source="$target"
        [[ -n "$before" ]] || source="''${OMARCHY_PATH:-/usr/share/omarchy}/config/omarchy/shell.json"
        [[ -f "$source" ]] || exit 0
        if jq -e --arg id "${wpeId}" '
          any((.plugins[]?, .bar.layout[]?[]?, .disabledPlugins[]?); (.id? // .) == $id)
        ' "$source" >/dev/null; then
          exit 0
        fi
        tmp=$(mktemp "$target.XXXXXX")
        trap 'rm -f -- "$tmp"' EXIT
        jq -es --arg id "${wpeId}" '
          if length != 1 or .[0].version != 1 then error("Unsupported Omarchy shell.json")
          else .[0] | .plugins += [{id: $id}] end
        ' "$source" > "$tmp"
        if [[ $(stat -c '%d:%i:%y' "$target" 2>/dev/null || true) != "$before" ]]; then
          echo "Omarchy shell.json changed during activation. Please retry." >&2
          exit 1
        fi
        mv -T -- "$tmp" "$target"
      )
    ''
  );

  # Keep the normal Kitty profile on Niri and other desktops.
  programs.kitty.extraConfig = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
    lib.mkAfter ''
      globinclude desktop-$XDG_CURRENT_DESKTOP.conf
    ''
  );

  xdg.configFile = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
    {
      "omarchy/shell.toml".source = ./shell.toml;
      "omarchy/plugins/${wpeId}".source = wpePlugin;
      # wpe.sh sources this before looking up the renderer.
      "omarchy-wpe/config".text = ''
        export PATH="${wpePath}:$PATH"
      ''
      + builtins.readFile ./omarchy-wpe.conf;
      "kitty/desktop-Hyprland.conf".source = ./kitty-Hyprland.conf;
    }
    // lib.listToAttrs (
      map (file: lib.nameValuePair "hypr/${file}" { source = ./. + "/${file}"; }) hyprFiles
    )
  );
}
