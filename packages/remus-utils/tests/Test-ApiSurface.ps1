Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'TestHelpers.ps1')

$apiPath = Join-Path $PSScriptRoot '..\mods-unpacked\RemusRD-Utils\remus_utils.gd'

Assert-Contains -Path $apiPath -Pattern 'func register_popup_action(definition: Dictionary) -> void:' -Message 'Missing register_popup_action.'
Assert-Contains -Path $apiPath -Pattern 'func get_popup_actions(context: Dictionary) -> Array:' -Message 'Missing get_popup_actions.'
Assert-Contains -Path $apiPath -Pattern 'func register_player_status_widget(definition: Dictionary) -> void:' -Message 'Missing register_player_status_widget.'
Assert-Contains -Path $apiPath -Pattern 'func register_shop_hook(definition: Dictionary) -> void:' -Message 'Missing register_shop_hook.'
Assert-Contains -Path $apiPath -Pattern 'func connect_signal_once(emitter: Object, signal_name: String, target: Object, method_name: String) -> bool:' -Message 'Missing connect_signal_once.'
Assert-Contains -Path $apiPath -Pattern 'const ACTION_SCOPE_ITEM = "item"' -Message 'Missing ACTION_SCOPE_ITEM.'
Assert-Contains -Path $apiPath -Pattern 'const HOOK_SHOP_READY = "shop_ready"' -Message 'Missing HOOK_SHOP_READY.'
