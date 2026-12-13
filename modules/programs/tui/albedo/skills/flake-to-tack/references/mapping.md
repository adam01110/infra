# Flake input to tack mapping

Source: tack 2.0 docs (`docs/pins-toml.md`, `docs/basic.md`) and
`src/commands/convert.rs`. Check `tack <command> --help` if a flag differs.

## What `tack init --convert` does

It runs `nix eval --file flake.nix --apply 'f: f.inputs'` and, per input:

| flake input | pins.toml result |
|---|---|
| `url = "..."` | `[inputs.x] url = "..."` (type `flake`) |
| `flake = false` | `type = "fetch"` |
| `dir`, `submodules` | same keys |
| `inputs.child.follows = "pin"` | `follows = { child = "pin" }` |
| `x.follows = "a/b"` | top-level follow `[inputs.x] follows = "a/b"` |
| no `url` (attrset form `{ type = "github"; owner = ...; }`) | skipped, warning |
| name reserved (`_meta`, `_patched`, `_nested`) or not a plain file name | skipped, warning |
| follows target that does not resolve | skipped, warning |

It never reads `flake.lock`; `tack update` locks current upstream revisions.

## Manual mappings

| flake construct | tack |
|---|---|
| attrset input `{ type = "github"; owner = "o"; repo = "r"; ref = "b"; }` | `url = "github:o/r?ref=b"` |
| registry ref `url = "nixpkgs"` or `flake:nixpkgs` | explicit url, e.g. `github:NixOS/nixpkgs/nixos-unstable` |
| `?rev=` / `?ref=` / `?host=` queries | kept as-is; `rev` must be a full hash |
| `git+https://`, `git+ssh://`, `git+file://` | same url |
| `path:./sub` | same; relative to the directory holding `.tack`. Prefer absolute `git+file://` (sees committed changes only) |
| tarball / channel / flakehub `.tar.gz` url | same url; channels lock by redirect url. No commit to freeze |
| `inputs.a.inputs.b.inputs.c.follows = "c"` (deeper than one level) | `[all_follow] c = "c"`, or make `b` a top-level pin with its own `follows` |
| same follow repeated on many inputs | `[all_follow] nixpkgs = "nixpkgs"` (or `nixpkgs = ["nixpkgs-stable"]` to alias names) |
| `inputs.a.inputs.b.url = "..."` (child url override) | add `b` as a pin and `follows = { b = "b" }` on `a` |
| `inputs.a.inputs.b.follows = ""` (drop child) | `omit_inputs = ["b"]` on `a`, or `[omit_inputs] names = ["b"]` globally; omitted inputs evaluate to `null` |
| `self.submodules = true` / `inputs.self.*` | not a pin; keep in `flake.nix` (`inputs.self`) |
| pinned release asset (`flake = false` file url) | `type = "fixed"`, `unpack = "file"` or `"tarball"`, optional `tag = "v{version}"` |
| `nix flake update` | `tack update` (all) / `tack update x` / `--exclude x` |
| `nix flake lock --override-input x url` | `import ./.tack { overrides = { x = <flake or path>; }; }` or a consumer's `tackOverrides` |
| `nix flake metadata` / lock inspection | `tack tree`, `tack look -v` |
| rollback via VCS on flake.lock | `tack undo` / `tack redo` (VCS still works on `.tack`) |
| local patches via `applyPatches` on an input | `patches = ["patches/x/fix.patch"]` or `tack patch add x <url>` |

## Resolver call

```nix
import ./.tack {
  overrides = { };      # pin name -> replacement (flake outputs or source)
  flakeInputs = { };    # flake `outputs` args; non-placeholder entries override pins
  system = builtins.currentSystem;
  pkgs = null;
}
```

The result holds every pin plus `_meta`, `_patched` and `__functor`. A flake pin
behaves like a flake input (`outPath`, `inputs`, outputs such as `lib` or
`legacyPackages`); a fetch pin is a source tree.

## Pin options worth knowing during migration

- `group = "core"` groups pins for `tack update core` / `--exclude core`.
- `frozen = true` or `frozen = "<full rev>"` holds a pin on plain
  `tack update`; `tack update <name>` still moves it.
- `exclude_follow = ["nixpkgs"]` keeps a pin's own nixpkgs despite
  `[all_follow]` (use where the old flake did not add a follow).
- `[tack] fetch_mode = "build"` defers `fetch` pins to build time.
- `tack dedup` suggests `[all_follow]` entries for duplicated sub-inputs.
