{ inputs, ... }:
{
  imports = with inputs; [
    noctalia.homeModules.default
    ./niri.nix
    ./noctalia.nix

    ../components/dolphin.nix
    ../components/sysapps.nix
    ../components/kitty.nix
    ../components/fcitx5.nix
    ../components/shell.nix
    ../components/flatpak.nix
    ../components/portal.nix
  ];
}
