pkgs: let
  sources = pkgs.callPackage ./sources.nix {};
  cachyos-eac-signing-key = pkgs.callPackage ./cachyos-eac-signing-key.nix {inherit sources;};
in {
  inherit cachyos-eac-signing-key;
  eac-status = pkgs.callPackage ./eac-status.nix {inherit sources cachyos-eac-signing-key;};
  eac-boot = pkgs.callPackage ./eac-boot.nix {};
  systemd-boot-cachyos-signed = pkgs.callPackage ./systemd-boot-cachyos-signed.nix {inherit sources;};
  linux-cachyos-eac = pkgs.callPackage ./linux-cachyos-eac.nix {inherit sources;};
  linux-cachyos-eac-nvidia-open = pkgs.callPackage ./linux-cachyos-eac-nvidia-open.nix {inherit sources;};
}
