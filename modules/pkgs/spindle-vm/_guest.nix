# The VM evaluates this file itself, so it can't use anything else from this repo.
{
  # keep-sorted start
  lib,
  pkgs,
  # keep-sorted end
  ...
}: let
  inherit (lib) mkForce;
in {
  microvm = {
    # keep-sorted start block=yes newline_separated=yes
    hypervisor = "qemu";

    interfaces = [
      {
        id = "net0";
        mac = "02:00:00:00:10:01";
        type = "user";
      }
    ];

    # 2048 hangs: https://github.com/microvm-nix/microvm.nix/issues/171
    mem = 4096;

    optimize.enable = true;

    socket = "control.socket";

    vcpu = 2;

    volumes = mkForce [
      {
        fsType = "ext4";
        image = "persist.img";
        mountPoint = "/persist";
        size = 24 * 1024;
      }
    ];

    vsock.cid = 3;
    # keep-sorted end
  };

  boot.kernelModules = ["vsock_loopback"];

  environment.systemPackages = with pkgs; [
    # keep-sorted start
    bzip2
    curlMinimal
    file
    gitMinimal
    gnutar
    jq
    lz4
    p7zip
    unzip
    wget
    xxd
    yq
    zip
    zstd
    # keep-sorted end
  ];
}
