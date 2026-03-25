# Remus Utils

Initial scaffold for a Brotato utility mod that makes UI-heavy feature mods
additive instead of mutually destructive.

## Status

`WIP`

This is an infrastructure mod. It is meant to be depended on by future `RemusRD`
mods and potentially other mod authors. In its current state, most players
should not expect visible gameplay changes just by enabling it alone.

## License

This project is licensed under `MPL-2.0`.

That means:

- changes to `Remus-Utils` files should remain open when redistributed
- mods can build on top of the API without having to open-source their entire
  project

Important boundary:

- only code written in this project is covered by this license
- third-party Workshop mods without a clear source license should be treated as
  behavioral references, not copied into this codebase

## Goal

Provide small extension points for shop UI composition:

- popup action registration
- player status widget registration
- shop lifecycle hook registration
- duplicate-safe signal hookup

This mod is infrastructure only. It does not implement trading, curse
mechanics, shop balance, or upgrade rules.

## Why

The current mod stack has several last-wins extension conflicts:

- `Sygnano-VoidPearl` and `ENA-TraderTots` both extend `coop_item_popup.gd`
- `ENA-CursedShopPlus`, `Sygnano-VoidPearl`, `Bronti-GuaranteedHook`, and
  `ENA-TraderTots` all extend `coop_shop.gd`
- `Mojimoon-DoubleSidedUpgrades` extends upgrade container UI
- `lrueckert-DmgMeter` extends HUD scripts

`Remus-Utils` starts with the highest-value seam: shop popup actions and
shop-side widgets.

## First Iteration

The first iteration exposes a singleton node named `RemusUtils` under:

`/root/ModLoader/RemusRD-Utils/RemusUtils`

Public API:

- `register_popup_action(definition)`
- `unregister_popup_action(action_id)`
- `get_popup_actions(context)`
- `register_player_status_widget(definition)`
- `unregister_player_status_widget(widget_id)`
- `get_player_status_widgets()`
- `register_shop_hook(definition)`
- `unregister_shop_hook(hook_name, hook_id)`
- `get_shop_hooks(hook_name)`
- `connect_signal_once(emitter, signal_name, target, method_name)`

The API uses dictionaries plus target/method pairs rather than modern
`Callable` objects so it stays compatible with the Godot runtime used by the
current Brotato mod loader.

## Intended Follow-Up

- `Remus-Trading`: trading actions implemented on top of the popup registry
- `Remus-CompatShop`: a thin final popup host that renders registered actions
- later, separate upgrade-layout and HUD-slot registries if those pain points
  keep recurring
