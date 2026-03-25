# Brotato Mods

Monorepo for additive Brotato mods and compatibility layers.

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
