{
  # Carries the crowdsec-blocklist-import package and module until the PR merges; tack drops it then.
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/486054"];
}
