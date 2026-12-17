<!-- rumdl-disable MD033 MD041 -->

<div align="center">
  <img src="./assets/face.png" alt="Avatar" width="112" />
  <img src="./assets/nix.png" alt="Nix logo" width="112" />

  # adam0's infra

  NixOS and Home Manager configuration for my desktop, laptop and homelab server.

  [![Repo Size](https://img.shields.io/github/repo-size/adam01110/infra?style=flat-square&labelColor=504945&label=repo%20size&color=3c3836)](https://github.com/adam01110/infra)
  <br />
  [![Nix](https://img.shields.io/badge/Nix-flakes-8ec07c?style=flat-square&labelColor=504945&logo=nixos&logoColor=ebdbb2)](https://nixos.wiki/wiki/Flakes)
  [![NixOS](https://img.shields.io/badge/NixOS-unstable-83a598?style=flat-square&labelColor=504945&logo=nixos&logoColor=ebdbb2)](https://nixos.org)
  [![Home Manager](https://img.shields.io/badge/Home%20Manager-managed-d3869b?style=flat-square&labelColor=504945)](https://github.com/nix-community/home-manager)
  [![Stylix](https://img.shields.io/badge/Stylix-theming-fabd2f?style=flat-square&labelColor=504945)](https://github.com/nix-community/stylix)
  [![SOPS Nix](https://img.shields.io/badge/SOPS%20Nix-secrets-fe8019?style=flat-square&labelColor=504945)](https://github.com/Mic92/sops-nix)
  [![Disko](https://img.shields.io/badge/Disko-storage-b8bb26?style=flat-square&labelColor=504945)](https://github.com/nix-community/disko)

  [Machines](#machines) - [Configuration](#configuration) - [Layout](#layout) - [Making changes](#making-changes)
</div>

<!-- rumdl-enable MD033 MD041 -->

This repo contains the NixOS and Home Manager configuration for my `desktop`,
`laptop` and `euclid` server.

If you want to use parts of it, check the hardware settings, disk layouts and
secrets first. Those are configured for these machines, so they will need
changes before using them on another system.

## Machines

| Host | Purpose | Configuration |
| --- | --- | --- |
| `desktop` | Desktop | [Desktop configuration](modules/hosts/desktop/) |
| `laptop` | Laptop | [Laptop configuration](modules/hosts/laptop/) |
| `euclid` | Homelab server | [Server configuration](modules/hosts/euclid/) |

## Configuration

The desktop and laptop use Hyprland with UWSM, Noctalia Shell and tuigreet.
Stylix handles theming, and the application configuration includes Zen Browser,
Neovim, Fish and the other programs in [`modules/programs/`](modules/programs/).

The server configuration includes Traefik, Authentik, WireGuard and CrowdSec,
with databases, notifications and container services. The server's service
imports are in
[`modules/hosts/euclid/default.nix`](modules/hosts/euclid/default.nix).

Disko defines the disk layouts in
[`modules/profiles/partitioning/`](modules/profiles/partitioning/). Secrets
are split by topic into [`secrets/`](secrets/) and loaded through SOPS Nix.
They are encrypted only to post-quantum Age keys (`age1pq...`) for me and each
host, listed in [`.sops.yaml`](.sops.yaml); there is no PGP key anymore.
Nothing generates the keys: the system expects one at
`/var/lib/sops-nix/key.txt`, and Home Manager one at
`~/.config/sops/age/key.txt`, which is also exported as `SOPS_AGE_KEY_FILE`
for the `sops` CLI.

Euclid is the WireGuard hub for homelab traffic between hosts. Adding a peer is
covered in [`modules/hosts/WIREGUARD.md`](modules/hosts/WIREGUARD.md).

## Layout

| Path | What is there |
| --- | --- |
| [`.tack/`](.tack/) | Generated tack pins, lock file and resolver |
| [`.tangled/`](.tangled/) | Tangled CI workflows for checks and pin updates |
| [`assets/`](assets/) | README images |
| [`lib/`](lib/) | Helper functions used by the modules |
| [`modules/desktop/`](modules/desktop/) | Hyprland, Noctalia, login and desktop settings |
| [`modules/development/`](modules/development/) | Development shell and formatter configuration |
| [`modules/hosts/`](modules/hosts/) | Host configuration, hardware settings and WireGuard notes |
| [`modules/nix/`](modules/nix/) | Nix, Home Manager, secrets, boot and input configuration |
| [`modules/pkgs/`](modules/pkgs/) | Local packages, overlays and helper scripts |
| [`modules/profiles/`](modules/profiles/) | Base, personal, server and gaming profiles, partitioning and theming |
| [`modules/programs/`](modules/programs/) | Application and shell configuration |
| [`modules/services/`](modules/services/) | Networking, security, storage and server services |
| [`modules/*.nix`](modules/) | User account, shell abbreviations and host capability options |
| [`secrets/`](secrets/) | SOPS-encrypted secrets per topic, with recipients set in [`.sops.yaml`](.sops.yaml) |
| [`AGENTS.md`](AGENTS.md) | Comment and `let` ordering rules for Nix files |
| [`flake.nix`](flake.nix) | Flake entry point, loads the tack pins and `modules/` |
| [`vars.nix`](vars.nix) | Shared user, locale and domain settings |

## Making changes

For a machine-specific change, start in [`modules/hosts/`](modules/hosts/).
The desktop and laptop import the `personal` and `gaming` profiles; `euclid`
imports `server`. The profiles select the application and service modules for
each setup.

The flake uses `flake-parts` and `import-tree` to load the files under
`modules/`. Defining a named NixOS or Home Manager module does not enable it;
it still needs to be imported by a host or profile.

Inputs are pinned with [tack](https://github.com/manic-systems/tack) instead of
flakes. Each module declares the inputs it uses through `flake-file`, and
the core ones are in [`modules/nix/dendritic.nix`](modules/nix/dendritic.nix).

Run `tack update` to update the pins, or `tack update nixpkgs` for specific
ones. After adding or removing an input, run `nix run .#write-tack` to
regenerate `.tack/pins.toml` rather than editing it by hand.
