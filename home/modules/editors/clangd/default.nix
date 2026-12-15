{ pkgs, ... }:

let
  clangd = "${pkgs.clang-tools}/bin/clangd";
in
{
  home.packages = [
    pkgs.clang-tools
    (pkgs.writeShellScriptBin "clangd-project-include" ''
      dir="$PWD"
      while [ "$dir" != "/" ]; do
        if [ -d "$dir/include" ]; then
          export CPATH="$dir/include''${CPATH:+:$CPATH}"
          break
        fi
        dir="$(dirname "$dir")"
      done
      exec ${clangd} "$@"
    '')
  ];

  xdg.configFile."clangd/config.yaml".source = ./config.yaml;
}
