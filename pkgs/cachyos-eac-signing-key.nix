{
  runCommand,
  zstd,
  sources,
}: let
  inherit (sources.lock.cachyos-eac-signing-key) version;
in
  runCommand "cachyos-eac-signing-key-${version}" {
    inherit version;
    nativeBuildInputs = [zstd];
    meta = {
      description = "CachyOS EAC Secure Boot signing CA certificate";
      platforms = ["x86_64-linux"];
    };
  } ''
    mkdir -p "$out"
    tar --zstd -xf ${sources.fetchCachyPkg "cachyos-eac-signing-key"} \
      -C "$out" --strip-components=1 usr/share/cachyos-eac
  ''
