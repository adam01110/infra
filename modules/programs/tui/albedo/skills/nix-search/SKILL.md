---
name: nix-search
description: >-
  Use when the required Nix package or NixOS, Home Manager, flake, or custom
  module option is unknown.
license: AGPL-3.0-only
compatibility: Requires nix-search-tv and access to its configured indexes.
metadata:
  author: Adam0
  version: "1.1.0"
  short-description: Search Nix packages and module options
---

# nix search

`nix-search-tv` has no search command. Find keys by filtering `print` output,
then pass an exact key to `preview`, `source`, or `homepage`.

Builtin indexes: `home-manager`, `nixos`, `nixpkgs`, `noogle`, `nur`.

Custom option indexes: `albedo-suite`, `authentik-nix`, `determinate`, `disko`,
`eh`, `home-manager-nixos`, `hylix`, `lanzaboote`, `nix-cachyos-kernel`,
`nix-flatpak`, `nix-index-database`, `nixcord`, `nvf`, `overzicht`, `sops-nix`,
`sops-nix-home-manager`, `spicetify-nix`, `stylix`, `stylix-home-manager`,
`tangled`, `zen-browser`.

## Rules

- Always pass `--indexes`. Without it every index is used: `print` emits
  about 200k lines and `preview` fails with `multiple indexes requested, but
  the package has no index prefix`.
- Never read raw `print` output. `nixpkgs` is about 150k lines (3.7 MB),
  `nixos` 26k lines (1 MB); `job.text()` or `job.read()` on it fails at the
  1 MiB limit or floods context. Always `.pipe("grep", "-iE", ...)` first.
- `grep` exits 1 when nothing matches, so use `.text(check=False)`; empty
  output means no match, not an error.
- Keys are full attribute paths exactly as `print` shows them, such as
  `programs.zen-browser.enable`, not `enable`. A wrong key fails with
  `load key: iter failed: Key not found`; go back to `print` and filter.
- With one index, pass the bare key. With several, `print` prefixes each line
  (`stylix-home-manager/ stylix.enable`) and the other commands need that
  whole line, prefix and space included. A prefixed key with one index fails.
- `preview --json` gives machine-readable data; the key is in `_key`.
- Set `NO_COLOR=1` when parsing output.

## Python

```python
# Find candidate keys; empty output means no match.
env = {"NO_COLOR": "1"}
job = run("nix-search-tv", "print", "--indexes", "nixpkgs", env=env)
keys = (await job.pipe("grep", "-iE", "^firefox").text(check=False)).splitlines()

# Inspect one exact key.
args = ["preview", "--indexes", "nixpkgs", "--json", "firefox"]
info = json.loads(await run("nix-search-tv", *args).text())

# Option search in a module index: anchor on the attribute path.
job = run("nix-search-tv", "print", "--indexes", "zen-browser", env=env)
print(await job.pipe("grep", "-iE", r"\.enable$").text(check=False))
```

## Verified commands

```bash
nix-search-tv preview --indexes nixpkgs firefox
nix-search-tv preview --indexes nixos boot.loader.systemd-boot.enable
nix-search-tv preview --indexes zen-browser programs.zen-browser.enable
nix-search-tv preview --indexes stylix,stylix-home-manager \
  "stylix-home-manager/ stylix.enable"
nix-search-tv source --indexes authentik-nix services.authentik.enable
nix-search-tv source --indexes home-manager programs.noctalia.settings
nix-search-tv homepage --indexes nixpkgs firefox
```

Index data is cached after the first run. If data looks stale, tell the user;
do not delete the cache yourself.
