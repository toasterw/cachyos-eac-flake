{
  runCommand,
  zstd,
  sources,
}: let
  inherit (sources.lock.systemd-boot-cachyos-signed) version;
in
  runCommand "systemd-boot-cachyos-signed-${version}" {
    inherit version;
    nativeBuildInputs = [zstd];
    meta = {
      description = "CachyOS-signed systemd-boot EFI binary for EAC";
      platforms = ["x86_64-linux"];
    };
  } ''
    mkdir -p "$out/lib/systemd/boot/efi"
    tar --zstd -xOf ${sources.fetchCachyPkg "systemd-boot-cachyos-signed"} \
      usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed \
      > "$out/lib/systemd/boot/efi/systemd-bootx64.efi"
  ''
