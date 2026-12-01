{ config, pkgs, lib, ... }:
let
  modDirVersion = "7.4.0-rc3";
  kernel = (pkgs.buildLinux {
    src = pkgs.fetchzip {
        url = "https://github.com/torvalds/linux/archive/refs/tags/v7.4-rc3.tar.gz";
        hash = "sha256-Rj3JJU5xpoDEpIr2ukwAmyJkFguNRWvK8m2JUOykA18=";
      };
    kernelPatches = with pkgs.kernelPatches; [
      bridge_stp_helper
      request_key_helper
      {
        # TODO: https://lore.kernel.org/all/20261116075101.862234-2-qianghua.wang@senarytech.com
        name = "sn6245-ptl";
        patch = ../../../patches/sn6245-ptl.patch;
      }
      {
        name = "sn624x-soundwire-status";
        patch = ../../../patches/sn624x-soundwire-status.patch;
      }
      {
        name = "uniwill-platform-profile";
        patch = ../../../patches/uniwill-platform-profile.patch;
      }
      {
        name = "uniwill-laptop";
        patch = null;
        structuredExtraConfig = with pkgs.lib.kernel; {
          X86_PLATFORM_DEVICES = yes;
          X86_PLATFORM_DRIVERS_UNIWILL = yes;
          UNIWILL_LAPTOP = module;
        };
      }
      {
        name = "dae-workround";
        patch = null;
        structuredExtraConfig = with pkgs.lib.kernel; {
          DEBUG_INFO_BTF_INLINE = no;
        };
      }
    ];
    stdenv = pkgs.ccacheStdenv.override {
      extraConfig = ''
        export CCACHE_DIR=${config.programs.ccache.cacheDir}
        export CCACHE_COMPRESS=1
        export CCACHE_SLOPPINESS=random_seed
      '';
    };
    version = "7.4-rc3";
    inherit modDirVersion;
    ignoreConfigErrors = true;
  }).overrideAttrs (old: {
    # make ccache happy
    preUnpack = ''
      mkdir -p "$dev/lib/modules/${modDirVersion}"
      cd "$NIX_BUILD_TOP"
    '';
    postInstall = ''
      mv -- "$NIX_BUILD_TOP/source" "$dev/lib/modules/${modDirVersion}/source"
      cd "$dev/lib/modules/${modDirVersion}/source"
    '' + old.postInstall;
  });
  kernelPackages = pkgs.linuxPackagesFor kernel;

  v4l2loopback-patched = kernelPackages.v4l2loopback.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      ../../../patches/v4l2loopback-fktencent.patch
    ];
  });

  # TODO: https://github.com/alsa-project/alsa-ucm-conf/pull/849 
  alsa-ucm-conf-patched = pkgs.alsa-ucm-conf.overrideAttrs (oldAttrs: {
    patches = (oldAttrs.patches or [ ]) ++ [
      ../../../patches/sn624x-ucm-1.2.16.1.patch
    ];
  });

  nvidia-patched = kernelPackages.nvidiaPackages.latest.overrideAttrs (old: {
    passthru = old.passthru // {
      open = old.passthru.open.overrideAttrs (prev: {
        patches = (prev.patches or [ ]) ++ [
          # TODO
          ../../../patches/nvidia-open-615.78.08-linux-7.4-rc1.patch
          ../../../patches/nvidia-open-rtd3-fix.patch
        ];
      });
    };
  });
in
{
  boot.kernelPackages = lib.mkForce kernelPackages;
  environment.sessionVariables = {
    ALSA_CONFIG_UCM2 = "${alsa-ucm-conf-patched}/share/alsa/ucm2";
  };

  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "udev-rules-custom";
      text = ''
        SUBSYSTEM=="hidraw", GROUP="input", MODE="0660", TAG+="uaccess"
        SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="0ac3", ATTR{idProduct}=="ff0f", TAG+="uaccess"
        SUBSYSTEM=="kvmfr", GROUP="kvm", MODE="0660", TAG+="uaccess"
      '';
      destination = "/etc/udev/rules.d/70-rules-custom.rules";
      checkPhase = ''
        ${config.systemd.package}/bin/udevadm verify --resolve-names=late $out/etc/udev/rules.d/70-rules-custom.rules
      '';
    })
    pkgs.localPkgs.uu-remote-linux
  ];

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    #branch = "production";
    package = nvidia-patched;

    nvidiaSettings = true;
    modesetting.enable = true;
    powerManagement = {
      enable = true;
      finegrained = true;
    };
    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0@0:2:0";
      nvidiaBusId = "PCI:2@0:0:0";
    };
  };

  boot.kernelParams = [
    "intel_iommu=on"
    "iommu=pt"
    #"kvm.ignore_msrs=1"
  ];
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
    options uniwill-laptop force=1
    options kvmfr static_size_mb=64
    #options vfio-pci ids=10de:2d19,10de:22eb
  '';
  /*boot.initrd.kernelModules = [
    "vfio"
    "vfio_pci"
    "vfio_iommu_type1"
  ];
  boot.blacklistedKernelModules = [
    "nvidia"
    "nvidia_drm"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_wmi_ec_backlight"
  ];*/
  boot.extraModulePackages = [
    config.boot.kernelPackages.kvmfr
    v4l2loopback-patched
  ];
  boot.kernelModules = [ "uniwill-laptop" "kvmfr" ];
  virtualisation.libvirtd.qemu.verbatimConfig = ''
    namespaces = []
    cgroup_device_acl = [
      "/dev/null", "/dev/full", "/dev/zero",
      "/dev/random", "/dev/urandom",
      "/dev/ptmx", "/dev/kvm", "/dev/kqemu",
      "/dev/rtc", "/dev/hpet",
      "/dev/vfio/vfio", "/dev/kvmfr0"
    ]
  '';

  hardware.opentabletdriver.enable = true;

}
