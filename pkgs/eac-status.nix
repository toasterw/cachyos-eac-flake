{
  lib,
  runCommand,
  zstd,
  makeWrapper,
  coreutils,
  gawk,
  glibc,
  gnugrep,
  gnused,
  gzip,
  openssl,
  sbctl,
  sbsigntool,
  systemd,
  tpm2-tools,
  sources,
  cachyos-eac-signing-key,
  kernelRelPath ? "EFI/cachyos-eac/vmlinuz-linux-cachyos-eac",
}: let
  inherit (sources.lock.cachyos-settings) version;
in
  runCommand "eac-status-${lib.replaceStrings [":"] ["_"] version}" {
    inherit version;
    nativeBuildInputs = [zstd makeWrapper];
    meta = {
      description = "Diagnostic tool for checking CachyOS EAC boot and Secure Boot status";
      mainProgram = "eac-status";
      platforms = ["x86_64-linux"];
    };
  } ''
    mkdir -p "$out"
    tar --zstd -xf ${sources.fetchCachyPkg "cachyos-settings"} \
      -C "$out" --strip-components=1 usr/bin/eac-status
    patchShebangs "$out/bin/eac-status"
    substituteInPlace "$out/bin/eac-status" \
      --replace-fail '/boot/vmlinuz-linux-cachyos-eac \' \
        '"$esp/${kernelRelPath}" \'
    wrapProgram "$out/bin/eac-status" \
      --set-default EAC_CA "${cachyos-eac-signing-key}/share/cachyos-eac/cachyos-eac-ca.crt" \
      --prefix PATH : ${lib.makeBinPath [
      coreutils
      gawk
      glibc.bin
      gnugrep
      gnused
      gzip
      openssl
      sbctl
      sbsigntool
      systemd
      tpm2-tools
    ]}
  ''
