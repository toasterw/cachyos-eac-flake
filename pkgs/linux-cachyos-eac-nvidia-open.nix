{
  runCommand,
  zstd,
  sources,
}: let
  inherit (sources) modDirVersion;
  inherit (sources.lock.linux-cachyos-eac-nvidia-open) version;
in
  runCommand "linux-cachyos-eac-nvidia-open-${version}" {
    inherit version;
    nativeBuildInputs = [zstd];
    meta = {
      description = "Prebuilt signed NVIDIA open kernel modules for linux-cachyos-eac";
      platforms = ["x86_64-linux"];
    };
  } ''
    mkdir -p "$out"
    tar --zstd -xf ${sources.fetchCachyPkg "linux-cachyos-eac-nvidia-open"} \
      -C "$out" --strip-components=1 "usr/lib/modules/${modDirVersion}/extramodules"
    for ko in "$out/lib/modules/${modDirVersion}/extramodules"/*.ko.zst; do
      : > "''${ko%.zst}.cer"
    done
  ''
