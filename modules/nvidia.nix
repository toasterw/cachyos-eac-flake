{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.cachyos-eac;
  sources = pkgs.callPackage ../pkgs/sources.nix {};
  cachyPkgs = import ../pkgs pkgs;

  baseNvidia = pkgs.linuxPackages_latest.nvidiaPackages.latest;
  cachyosNvidia =
    (
      if baseNvidia.version == sources.lock.nvidia.version
      then baseNvidia
      else
        pkgs.linuxPackages_latest.nvidiaPackages.mkDriver {
          inherit (sources.lock.nvidia) version url;
          sha256_64bit = sources.lock.nvidia.sha256;
          openSha256 = lib.fakeHash;
          useSettings = false;
          usePersistenced = false;
        }
    )
    // {
      open = cachyPkgs.linux-cachyos-eac-nvidia-open;
      inherit (baseNvidia) settings persistenced;
    };
in {
  options.cachyos-eac.nvidia = {
    enable = lib.mkEnableOption "CachyOS EAC signed NVIDIA open kernel modules and matched userspace driver";

    _package = lib.mkOption {
      type = lib.types.package;
      default = cachyosNvidia;
      readOnly = true;
      internal = true;
    };
  };

  config = lib.mkIf (cfg.nvidia.enable && cfg._inTarget) {
    hardware.nvidia = {
      open = lib.mkForce true;
      package = lib.mkForce cfg.nvidia._package;
    };
  };
}
