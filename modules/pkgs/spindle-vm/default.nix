{
  # keep-sorted start
  inputs,
  lib,
  # keep-sorted end
  ...
}: let
  inherit (inputs) tangled;
  inherit (lib) mkForce;

  runner = builtins.path {
    name = "runner.nix";
    path = ./_guest.nix;
  };

  nixosSystem = tangled.nixosConfigurations.spindle-nixos.extendModules {
    modules = [
      runner
      {
        disabledModules = ["${tangled}/nix/microvm/qemu.nix"];
        environment.etc."spindle/nixos/runner.nix".source = mkForce runner;
      }
    ];
  };
in {
  # Keep this on the same version as the spindle container.
  flake-file.inputs.tangled = {
    url = "tangled:tangled.org/core";
    tag = "v{version}";
    group = "services";
    excludeFollow = ["nixpkgs"];
  };

  perSystem.packages.spindle-vm-image =
    nixosSystem.pkgs.callPackage "${tangled}/nix/pkgs/spindle-nixos-image.nix" {inherit nixosSystem;};
}
