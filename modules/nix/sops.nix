{
  # keep-sorted start
  inputs,
  # keep-sorted end
  ...
}: let
  defaultConfig = {
    defaultSopsFormat = "yaml";
    gnupg.sshKeyPaths = [];
    validateSopsFiles = false;
  };

  defaultAgeConfig = {
    sshKeyPaths = [];
    generateKey = false;
  };
in {
  flake-file.inputs.sops-nix = {
    url = "github:Mic92/sops-nix";
    group = "system";
  };

  flake.aspects.sops = {
    nixos = {vars, ...}: let
      inherit (vars) username;
    in {
      imports = [inputs.sops-nix.nixosModules.sops];

      systemd.tmpfiles.rules = [
        "d /home/${username}/.config/sops 0700 ${username} users - -"
        "d /home/${username}/.config/sops/age 0700 ${username} users - -"
      ];

      sops =
        defaultConfig
        // {
          # Use a pre-provisioned age key file on disk.
          age = defaultAgeConfig // {keyFile = "/var/lib/sops-nix/key.txt";};
          useSystemdActivation = true;
        };
    };

    homeManager = {
      # keep-sorted start
      config,
      vars,
      # keep-sorted end
      ...
    }: let
      inherit (vars) username;
    in {
      imports = [inputs.sops-nix.homeManagerModules.sops];

      sops =
        defaultConfig
        // {
          # User service cannot read the root-owned system key.
          age = defaultAgeConfig // {keyFile = "/home/${username}/.config/sops/age/key.txt";};
        };

      # Lets the sops CLI find the same key; its default is keys.txt.
      home.sessionVariables.SOPS_AGE_KEY_FILE = config.sops.age.keyFile;
    };
  };
}
