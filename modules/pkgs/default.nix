{self, ...}: {
  flake.overlays.pkgs = final: _prev: let
    inherit (final.stdenv.hostPlatform) system;

    packages = self.packages.${system};
  in {
    inherit
      (packages)
      # keep-sorted start
      audio-pm-ctl
      crowdsec-blocklist-gotify-proxy
      dashboard-gh-notify
      dashboard-vcs-status
      discord-bubble-usernames
      discord-exp-profile
      discord-solar-icons
      djvutorga-adapter
      dyninput-nvim
      figma-mcp-oauth
      gotify-optimize-images
      jj-conflict-nvim
      man-preview
      os-age
      proton-indexer-proxy
      proton-port-forward
      rclone-bisync-runner
      sense-nvim
      spindle-vm-image
      systemd-status-preview
      telescope-all-recent-nvim
      text-preview
      xberg-rga-adapter
      # keep-sorted end
      ;
  };
}
