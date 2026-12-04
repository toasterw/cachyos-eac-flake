{
  lib,
  fetchurl,
}: let
  lock = builtins.fromJSON (builtins.readFile ../cachyos.lock);

  kernelParts = lib.splitString "-" lock.linux-cachyos-eac.version;
  verParts = lib.splitString "." (lib.head kernelParts);
  baseKernelVersion = lib.concatStringsSep "." (
    verParts ++ lib.optional (lib.length verParts == 2) "0"
  );
  modDirVersion = "${baseKernelVersion}-${lib.elemAt kernelParts 1}-cachyos-eac";

  sanitize = lib.replaceStrings [":"] ["_"];

  # Keep exact fetchurl `name` format so cached tarballs in /nix/store are reused.
  fetchCachyPkg = name: let
    pkg = lock.${name};
  in
    fetchurl {
      name = "${name}-${sanitize pkg.version}.pkg.tar.zst";
      inherit (pkg) url sha256;
    };
in {
  inherit
    lock
    baseKernelVersion
    modDirVersion
    fetchCachyPkg
    ;
}
