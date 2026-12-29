{
  # Fixes the television man page path until the merged PR reaches the channel.
  # uptrail: github:NixOS/nixpkgs#607607
  flake-file.inputs.nixpkgs.patches = ["https://github.com/NixOS/nixpkgs/pull/607607"];

  flake.aspects.television.homeManager = {
    programs.television = let
      # Disable shell hooks and use explicit invocation only.
      enableShellIntegration = false;
    in {
      enable = true;

      # keep-sorted start
      enableBashIntegration = enableShellIntegration;
      enableFishIntegration = enableShellIntegration;
      enableZshIntegration = enableShellIntegration;
      # keep-sorted end
    };
  };
}
