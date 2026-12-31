# The VM evaluates this file itself, so it can't use anything else from this repo.
{lib, ...}: let
  inherit (lib) mkDefault mkForce;
in {
  microvm = {
    # keep-sorted start block=yes newline_separated=yes
    mem = mkForce (8 * 1024);

    # Pack small files together, mostly for the nixpkgs source.
    storeDiskErofsFlags = mkForce [
      "-zlz4hc"
      "-Eztailpacking,fragments"
      "-C131072"
    ];

    vcpu = mkForce 4;

    # Publishing the container images ran out of space on the default 24 GiB.
    volumes = mkForce [
      {
        fsType = "ext4";
        image = "persist.img";
        mountPoint = "/persist";
        size = 32 * 1024;
      }
    ];
    # keep-sorted end
  };

  # The Python yq is the only package that pulls in Python.
  nixpkgs.overlays = [(_: prev: {yq = prev.yq-go;})];

  # The image import service is the only thing that pulls in GnuPG.
  systemd.suppressedSystemUnits = [
    # keep-sorted start
    "dbus-org.freedesktop.import1.service"
    "systemd-importd.service"
    "systemd-importd.socket"
    # keep-sorted end
  ];

  # The /etc overlay and userborn replace the Perl setup scripts.
  system.etc.overlay.enable = true;

  # The mkDefault switches are unused in CI, but a workflow can turn them back on.
  boot = {
    # The /etc overlay mounts its metadata image through a loop device.
    initrd.kernelModules = mkForce ["loop"];

    # keep-sorted start
    bcache.enable = mkDefault false;
    kexec.enable = mkDefault false;
    # keep-sorted end
  };

  documentation.man.enable = mkDefault false;

  fonts.fontconfig.enable = mkDefault false;

  services = {
    # keep-sorted start
    logrotate.enable = mkDefault false;
    lvm.enable = mkDefault false;
    userborn.enable = true;
    # keep-sorted end
  };
}
