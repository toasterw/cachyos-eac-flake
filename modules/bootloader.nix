{
  config,
  lib,
  options,
  pkgs,
  extendModules,
  ...
}: let
  cfg = config.cachyos-eac;
  sources = pkgs.callPackage ../pkgs/sources.nix {};
  cachyPkgs = import ../pkgs pkgs;

  efiLoader = ''\EFI\cachyos-eac\systemd-bootx64.efi'';
  bootTools = with pkgs; [coreutils efibootmgr gnugrep gnused systemd util-linux];

  eacCfg =
    (extendModules {
      modules = [
        {cachyos-eac._inProfile = true;}
        cfg.extraConfig
      ];
    }).config;
  eacToplevel = eacCfg.system.build.toplevel;

  eacSdBoot = "${cachyPkgs.systemd-boot-cachyos-signed}/lib/systemd/boot/efi/systemd-bootx64.efi";

  eacOptions = lib.concatStringsSep " " (
    ["init=${eacToplevel}/init"]
    ++ lib.subtractLists cfg.bootloader.removeKernelParams eacCfg.boot.kernelParams
  );

  entryConf = pkgs.writeText "cachyos-eac.conf" ''
    title    NixOS (CachyOS EAC)
    version  ${sources.modDirVersion}
    sort-key zzz-cachyos-eac
    linux    /EFI/cachyos-eac/vmlinuz-linux-cachyos-eac
    initrd   /EFI/cachyos-eac/initrd
    options  ${eacOptions}
  '';

  installEacBoot = pkgs.writeShellApplication {
    name = "install-cachyos-eac-boot";
    runtimeInputs = bootTools;
    text = ''
      esp="${config.boot.loader.efi.efiSysMountPoint}"
      install -Dm644 "${eacSdBoot}" "$esp/EFI/cachyos-eac/systemd-bootx64.efi"
      install -Dm644 "${eacToplevel}/kernel" "$esp/EFI/cachyos-eac/vmlinuz-linux-cachyos-eac"
      install -Dm644 "${eacToplevel}/initrd" "$esp/EFI/cachyos-eac/initrd"
      install -Dm644 "${entryConf}" "$esp/loader/entries/cachyos-eac.conf"

      ${lib.optionalString config.boot.loader.efi.canTouchEfiVariables ''
        if [ -d /sys/firmware/efi/efivars ]; then
          dev=$(findmnt -no SOURCE "$esp")
          partuuid=$(lsblk -no PARTUUID "$dev")
          bootnum=$(
            efibootmgr -v \
              | grep -iF "$partuuid" \
              | grep -iF '${efiLoader}' \
              | grep -F $' CachyOS EAC\t' \
              | sed -n 's/^Boot\([0-9A-F]\{4\}\)\*\? .*/\1/p' \
              | head -n1 || true
          )
          if [ -z "$bootnum" ]; then
            efibootmgr --quiet --create-only \
              --disk "/dev/$(lsblk -no PKNAME "$dev")" \
              --part "$(lsblk -no PARTN "$dev")" \
              --label "CachyOS EAC" \
              --loader '${efiLoader}'
          fi
        fi
      ''}
    '';
  };
in {
  options.cachyos-eac.bootloader = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      defaultText = lib.literalExpression "config.cachyos-eac.enable";
      description = "Build a side-by-side CachyOS EAC boot target and install its signed systemd-boot entry to the ESP.";
    };

    removeKernelParams = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["acpi_enforce_resources=lax"];
      description = "Kernel parameters to strip from the generated CachyOS EAC boot entry.";
    };
  };

  config = lib.mkIf cfg.bootloader.enable (lib.mkMerge [
    # Inside the EAC target evaluation, disable host bootloaders so the EAC profile
    # only produces kernel/initrd/toplevel without fighting over bootloader installation.
    (lib.mkIf cfg._inProfile {
      boot =
        {
          loader.grub.enable = lib.mkForce false;
          loader.systemd-boot.enable = lib.mkForce false;
          loader.external.enable = lib.mkForce false;
        }
        // lib.optionalAttrs (options.boot ? lanzaboote) {
          lanzaboote.enable = lib.mkForce false;
        };
    })

    # On the primary host, hook into the active bootloader installer.
    (lib.mkIf (!cfg._inProfile) {
      assertions = [
        {
          assertion = config.boot.loader.systemd-boot.enable || config.boot.loader.external.enable;
          message = "cachyos-eac.bootloader.enable requires either boot.loader.systemd-boot.enable or boot.loader.external.enable (e.g. Lanzaboote).";
        }
      ];

      system.extraDependencies = [eacToplevel];

      boot.loader.systemd-boot.extraInstallCommands = lib.mkIf config.boot.loader.systemd-boot.enable ''
        ${lib.getExe installEacBoot}
      '';

      system.build.installBootLoader = lib.mkIf config.boot.loader.external.enable (
        lib.mkForce (lib.getExe (pkgs.writeShellApplication {
          name = "install-bootloader";
          text = ''
            ${config.boot.loader.external.installHook} "$@"
            ${lib.getExe installEacBoot}
          '';
        }))
      );
    })
  ]);
}
