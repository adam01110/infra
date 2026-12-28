{
  flake.aspects.goandbypasscloudflare.nixos = {
    # keep-sorted start
    lib,
    pkgs,
    # keep-sorted end
    ...
  }: let
    inherit (lib) getExe;

    stateDir = "/var/lib/goandbypasscloudflare";
  in {
    systemd.services.goandbypasscloudflare = {
      description = "GoAndBypassCloudflare";
      after = ["network.target"];
      wantedBy = ["multi-user.target"];

      environment = {
        # Keeps browser profile data in the state directory.
        HOME = stateDir;
        CF_DASHBOARD_HISTORY_FILE = "${stateDir}/dashboard-history.jsonl";
      };

      serviceConfig = {
        # Bind only to WireGuard; containers route via wg0.
        ExecStart = "${getExe pkgs.nur.repos.adam0.goandbypasscloudflare} --host 10.100.0.1";
        Restart = "always";
        RestartSec = 5;
        DynamicUser = true;
        UMask = "0077";
        StateDirectory = "goandbypasscloudflare";
        WorkingDirectory = stateDir;
        TimeoutStopSec = 30;

        # The browser loads untrusted pages, so keep it away from home directories.
        ProtectHome = true;
      };
    };

    networking.firewall.extraInputRules = ''
      iifname "podman*" tcp dport 8191 accept
    '';
  };
}
