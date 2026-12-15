{
  flake.aspects.gpg.homeManager = {
    # keep-sorted start
    config,
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) mkForce;
  in {
    # keep-sorted start block=yes newline_separated=yes
    # Supply GCR 3 for the GNOME pinentry integration.
    home.packages = [pkgs.gcr_3];

    programs.gpg = {
      enable = true;

      # Use the 2.5 series, packaged separately while 2.4 stays the nixpkgs default.
      package = pkgs.gnupg_25_experimental;

      # Store the keyring under xdg data home instead of ~/.gnupg.
      homedir = "${config.xdg.dataHome}/gnupg";
    };

    services.gpg-agent = {
      enable = true;

      # Expose an ssh agent socket for smartcard and gpg keyring keys.
      enableSshSupport = true;

      # Use the gnome pinentry for passphrase prompts.
      pinentry.package = pkgs.pinentry-gnome3;
    };

    # GnuPG 2.5 renames --supervised; the Home Manager unit still passes the old flag.
    systemd.user.services.gpg-agent.Service.ExecStart = mkForce "${config.programs.gpg.package}/bin/gpg-agent --deprecated-supervised";

    systemd.user.services.set-SSH_AUTH_SOCK.Service.Environment = ["GNUPGHOME=${config.programs.gpg.homedir}"];
    # keep-sorted end
  };
}
