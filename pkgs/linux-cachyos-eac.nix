{
  lib,
  runCommand,
  zstd,
  kmod,
  linuxPackages_latest,
  sources,
  randstructSeed ? "",
  kernelPatches ? [],
  features ? {},
}: let
  inherit (sources) baseKernelVersion modDirVersion;
in
  runCommand "linux-cachyos-eac-${baseKernelVersion}" {
    version = baseKernelVersion;
    nativeBuildInputs = [zstd kmod];
    passthru = {
      inherit modDirVersion kernelPatches;
      inherit (linuxPackages_latest.kernel) buildDTBs target config configfile;
      kernelAtLeast = lib.versionAtLeast baseKernelVersion;
      kernelOlder = lib.versionOlder baseKernelVersion;
      features = linuxPackages_latest.kernel.features // features;
    };
    meta = {
      description = "Prebuilt CachyOS EAC Linux kernel";
      platforms = ["x86_64-linux"];
    };
  } ''
    mkdir -p "$out"
    tar --zstd -xf ${sources.fetchCachyPkg "linux-cachyos-eac"} \
      -C "$out" --strip-components=1 "usr/lib/modules/${modDirVersion}"
    mv "$out/lib/modules/${modDirVersion}/vmlinuz" "$out/bzImage"
    : > "$out/lib/modules/${modDirVersion}/modules.cer"
    depmod -b "$out" "${modDirVersion}"
  ''
