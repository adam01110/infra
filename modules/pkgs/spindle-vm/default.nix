{
  # keep-sorted start
  inputs,
  lib,
  # keep-sorted end
  ...
}: let
  inherit (inputs) tangled;
  inherit (lib) mkForce;

  guest = builtins.path {
    name = "guest.nix";
    path = ./_guest.nix;
  };
  qemu = builtins.path {
    name = "qemu.nix";
    path = "${tangled}/nix/microvm/qemu.nix";
  };

  # The VM rebuilds itself from this file, so it has to import the guest module too.
  runner = builtins.toFile "runner.nix" "{imports = [${qemu} ${guest}];}";

  nixosSystem = tangled.nixosConfigurations.spindle-nixos.extendModules {
    modules = [
      guest
      {environment.etc."spindle/nixos/runner.nix".source = mkForce runner;}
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
