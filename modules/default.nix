{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.cachyos-eac;
  cachyPkgs = import ../pkgs pkgs;
in {
  imports = [
    ./kernel.nix
    ./nvidia.nix
    ./bootloader.nix
    ./service.nix
  ];

  options.cachyos-eac = {
    enable = lib.mkEnableOption "CachyOS EAC kernel, boot entry, and runtime tools";

    extraConfig = lib.mkOption {
      type = lib.types.deferredModule;
      default = {};
      description = ''
        Extra NixOS module configuration applied only inside the side-by-side
        CachyOS EAC boot target (e.g. to disable host-specific out-of-tree
        kernel modules).
      '';
    };

    _inProfile = lib.mkOption {
      type = lib.types.bool;
      default = false;
      internal = true;
    };

    _inTarget = lib.mkOption {
      type = lib.types.bool;
      default = cfg._inProfile || !cfg.bootloader.enable;
      readOnly = true;
      internal = true;
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cachyPkgs.cachyos-eac-signing-key
      cachyPkgs.eac-status
      cachyPkgs.eac-boot
    ];
  };
}
