{ pkgs, inputs, ... }:
{
  home.packages = [
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
  programs.noctalia = {
    enable = true;
  };
}
