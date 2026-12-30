{
  # keep-sorted start
  inputs,
  self,
  # keep-sorted end
  ...
}: {
  flake.aspects.spindleMicrovm.nixos = {pkgs, ...}: {
    imports = [
      # keep-sorted start
      inputs.tangled.nixosModules.cilogs
      self.modules.nixos.virtualizationHost
      # keep-sorted end
    ];

    services.tangled.cilogs.enable = true;

    boot.kernelModules = [
      # keep-sorted start
      "tun"
      "vhost_vsock"
      "vsock_loopback"
      # keep-sorted end
    ];

    # Makes host tools available for read-only bind mounting.
    environment.systemPackages = [
      # keep-sorted start
      pkgs.e2fsprogs
      pkgs.iproute2
      pkgs.nix
      pkgs.qemu
      pkgs.slirp4netns
      pkgs.util-linux
      # keep-sorted end
    ];

    systemd.tmpfiles.rules = [
      # keep-sorted start
      "L+ /var/lib/spindle-images/nixos - - - - ${pkgs.spindle-vm-image}"
      "d /var/lib/spindle-images 0755 root root -"
      "d /var/lib/spindle/overlays 0700 1000 1000 -"
      # keep-sorted end
    ];
  };
}
