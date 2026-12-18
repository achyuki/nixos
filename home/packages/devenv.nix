{ config, pkgs, ... }:
{
  home = {
    packages = with pkgs; [
      android-tools
      gcc clang-tools gdb
      gnumake cmake
      rustup
      #(python3.withPackages (ps: with ps; [ pip ]))
      python3 uv
      nodejs_26 pnpm
      nixd nixfmt
      chsrc

    ];
    sessionPath = [
      "$HOME/.npm/bin"
      "$HOME/.local/share/pnpm/bin"
    ];
    file = {
      ".npmrc".text = ''
        registry=https://registry.npmmirror.com
        prefix=${config.home.homeDirectory}/.npm
      '';
    };
  };
}
