{
  # Disables the failing Python metadata check until the merged PR reaches the channel.
  # uptrail: github:NixOS/nixpkgs#607213
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/607213"];

  flake.aspects.proton.homeManager = {pkgs, ...}: {
    home.packages = [pkgs.proton-vpn];
  };
}
