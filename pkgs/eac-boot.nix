{
  lib,
  writeShellApplication,
  coreutils,
  efibootmgr,
  gnugrep,
  gnused,
  systemd,
  util-linux,
  efiLoader ? ''\EFI\cachyos-eac\systemd-bootx64.efi'',
  bootEntryLabel ? "CachyOS EAC",
  bootEntryConf ? "cachyos-eac.conf",
}:
writeShellApplication {
  name = "eac-boot";
  runtimeInputs = [
    coreutils
    efibootmgr
    gnugrep
    gnused
    systemd
    util-linux
  ];
  meta = {
    description = "Reboot once into the CachyOS EAC UEFI boot entry";
    mainProgram = "eac-boot";
    platforms = ["x86_64-linux"];
  };
  text = ''
    [ "$(id -u)" -eq 0 ] || { echo "Error: eac-boot must be run as root." >&2; exit 1; }

    esp=$(bootctl --print-esp-path)
    [ -f "$esp/loader/entries/${bootEntryConf}" ] || {
      echo "Error: $esp/loader/entries/${bootEntryConf} not found. Run nixos-rebuild switch first." >&2
      exit 1
    }

    partuuid=$(lsblk -no PARTUUID "$(findmnt -no SOURCE "$esp")")
    bootnum=$(
      efibootmgr -v \
        | grep -iF "$partuuid" \
        | grep -iF ${lib.escapeShellArg efiLoader} \
        | grep -F ${lib.escapeShellArg " ${bootEntryLabel}"}$'\t' \
        | sed -n 's/^Boot\([0-9A-F]\{4\}\)\*\? .*/\1/p' \
        | head -n1 || true
    )
    [ -n "$bootnum" ] || {
      echo "Error: UEFI boot entry '${bootEntryLabel}' not found. Run nixos-rebuild switch first." >&2
      exit 1
    }

    efibootmgr --quiet --bootnext "$bootnum"
    bootctl set-oneshot ${lib.escapeShellArg bootEntryConf}
    if ! systemctl reboot; then
      efibootmgr --quiet --delete-bootnext || true
      bootctl set-oneshot "" || true
      exit 1
    fi
  '';
}
