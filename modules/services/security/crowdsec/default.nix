{
  # Carries the crowdsec-blocklist-import package and module until the PR merges; tack drops it then.
  # uptrail: github:NixOS/nixpkgs#486054 until=merged
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/486054"];
}
