{
  # Jailbreaks language-docker and spdx for GHC 9.12 until the PR merges; tack drops it then.
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/596044"];
}
