{ modules, ... }:
let
  nixosVersion = "26.11";
  hostName = "atropine";
in
{
  imports =
    with modules.nixosModules;
    with system;
    with services;
    with packages;
    [
      disko.luks-btrfs-swap
      users.root users.yuki

      # Base
      boot kernel network zram binfmt
      greetd
      tailscale dae

      # Desktop
      audio bluetooth fonts polkit dbus udev

      # Packages
      fhs nix-ld appimage direnv comma fuse nvim ccache
      podman distrobox libvirt
      extpkgs wireshark

      ./drivers.nix
      ];
  pref.home-manager.yuki = {
    enable = true;
    modules =
      with modules.homeModules;
      with desktop;
      with packages;
      with components;
      [
        # Desktop
        shell fcitx5 flatpak

        # Packages
        obs-studio localconn gearlever remmina chrome #firefox
        devenv develop obsidian splayer
        workstation libreoffice
        game
        chatapp

        ./home.nix
      ];
  };
  disko.devices.disk.main.device = "/dev/nvme0n1";

  pref = {
    nix-cnmirror = true;
    nix-autogc = true;
    ssh-strict = true;
    sudo-strict = false;
  };

  services.desktopManager.plasma6.enable = true;


}
// {
  home-manager.users.yuki.home.stateVersion = nixosVersion;
  system.stateVersion = nixosVersion;
  networking.hostName = hostName;
}
