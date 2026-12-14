# Brotato Mods

Monorepo for additive Brotato mods and compatibility layers.

## Find overlapping Godot mods

[Compare ZIPs in your browser](https://remusrd.github.io/godot-mod-overlap/)
or [download the offline HTML](https://github.com/RemusRD/godot-mod-overlap/releases/latest).
Files stay on your device. For unpacked folders or CI, use the Python scanner below.

[Mod overlap scanner](docs/mod-overlap.md) lists the scripts and methods
multiple mods change, with source line numbers. Run it locally or in CI.
Python 3.10+ only, no game installation or dependencies required.

```sh
python3 scripts/mod_overlap.py first.zip second.zip
```

## Packages

- `packages/remus-utils`
  - shared UI extension points for shop popup actions, player status widgets,
    and shop lifecycle hooks

## Repository Shape

Each package should be independently shippable:

- its own `mods-unpacked/<Namespace-Name>` payload
- its own tests
- its own release packaging scripts if needed
- its own license notes when they differ from the repo default

## Current Direction

The first package, `remus-utils`, is infrastructure only. It exists to reduce
last-wins UI conflicts between feature mods such as trading, curse actions,
shop modifications, and later upgrade or HUD extensions.
