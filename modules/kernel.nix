{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.cachyos-eac;
  cachyPkgs = import ../pkgs pkgs;

  kernel = cachyPkgs.linux-cachyos-eac;

  kernelPackages = lib.makeExtensible (_:
    {
      inherit kernel;
      inherit (kernel) kernelAtLeast kernelOlder;
      inherit (pkgs) stdenv;
      inherit (pkgs.linuxPackages_latest) cpupower;
    }
    // lib.optionalAttrs cfg.nvidia.enable {
      nvidiaPackages = {
        stable = cfg.nvidia._package;
        latest = cfg.nvidia._package;
      };
    });
in {
  options.cachyos-eac.kernel = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      defaultText = lib.literalExpression "config.cachyos-eac.enable";
      description = "Enable the CachyOS EAC kernel, lockdown/IOMMU kernel parameters, and LSM configuration.";
    };
  };

  config = lib.mkIf (cfg.kernel.enable && cfg._inTarget) {
    boot = {
      kernelPackages = lib.mkForce kernelPackages;
      kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
    };

    security = {
      protectKernelImage = true;
      lsm = lib.mkForce [
        "landlock"
        "lockdown"
        "yama"
        "integrity"
        "bpf"
      ];
    };
  };
}
