{
  config,
  lib,
  ...
}: let
  cfg = config.cachyos-eac;
in {
  options.cachyos-eac.service = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = cfg.enable;
      defaultText = lib.literalExpression "config.cachyos-eac.enable";
      description = "Enable EAC runtime tmpfiles directories and polkit pkexec wrapper.";
    };
  };

  config = lib.mkIf (cfg.service.enable && cfg._inTarget) {
    security.polkit.enablePkexecWrapper = true;

    systemd.tmpfiles.rules = [
      "d /usr/lib/systemd/system 0755 root root -"
      "d /usr/local/bin 0755 root root -"
    ];
  };
}
