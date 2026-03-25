extends Node

const ACTION_SCOPE_ANY = "any"
const ACTION_SCOPE_ITEM = "item"
const ACTION_SCOPE_WEAPON = "weapon"
const ACTION_SCOPE_CHARACTER = "character"

const HOOK_SHOP_READY = "shop_ready"
const HOOK_PLAYER_CONTAINER_READY = "player_container_ready"
const HOOK_REROLL = "reroll"
const HOOK_POPUP_BOUND = "popup_bound"

var _popup_actions := {}
var _player_status_widgets := {}
var _shop_hooks := {}


func register_popup_action(definition: Dictionary) -> void:
	var action_id = _require_id(definition, "popup action")
	_validate_popup_action(definition)
	_popup_actions[action_id] = definition.duplicate(false)


func unregister_popup_action(action_id: String) -> void:
	_popup_actions.erase(action_id)


func get_popup_actions(context: Dictionary) -> Array:
	var result := []

	for action_id in _popup_actions.keys():
		var definition = _popup_actions[action_id]
		if not _action_matches_scope(definition, context):
			continue
		if not _call_optional_bool(definition, "visible_target", "visible_method", [context], true):
			continue

		result.append(definition)

	result.sort_custom(self, "_sort_actions")
	return result


func register_player_status_widget(definition: Dictionary) -> void:
	var widget_id = _require_id(definition, "player status widget")
	_validate_player_status_widget(definition)
	_player_status_widgets[widget_id] = definition.duplicate(false)


func unregister_player_status_widget(widget_id: String) -> void:
	_player_status_widgets.erase(widget_id)


func get_player_status_widgets() -> Array:
	var result := []

	for widget_id in _player_status_widgets.keys():
		result.append(_player_status_widgets[widget_id])

	result.sort_custom(self, "_sort_widgets")
	return result


func register_shop_hook(definition: Dictionary) -> void:
	var hook_id = _require_id(definition, "shop hook")
	var hook_name = str(definition.get("hook", ""))
	if hook_name == "":
		push_error("RemusUtils shop hook requires a hook name.")
		return
	if not definition.has("target") or not definition.has("method"):
		push_error("RemusUtils shop hook requires target and method.")
		return

	if not _shop_hooks.has(hook_name):
		_shop_hooks[hook_name] = {}

	_shop_hooks[hook_name][hook_id] = definition.duplicate(false)


func unregister_shop_hook(hook_name: String, hook_id: String) -> void:
	if not _shop_hooks.has(hook_name):
		return
	_shop_hooks[hook_name].erase(hook_id)
	if _shop_hooks[hook_name].empty():
		_shop_hooks.erase(hook_name)


func get_shop_hooks(hook_name: String) -> Array:
	var result := []
	if not _shop_hooks.has(hook_name):
		return result

	for hook_id in _shop_hooks[hook_name].keys():
		result.append(_shop_hooks[hook_name][hook_id])

	result.sort_custom(self, "_sort_hooks")
	return result


func connect_signal_once(emitter: Object, signal_name: String, target: Object, method_name: String) -> bool:
	if emitter == null or target == null:
		return false
	if not emitter.has_signal(signal_name):
		return false
	if emitter.is_connected(signal_name, target, method_name):
		return false

	emitter.connect(signal_name, target, method_name)
	return true


func call_action_text(definition: Dictionary, context: Dictionary, fallback_text := "") -> String:
	return str(_call_optional(definition, "text_target", "text_method", [context], fallback_text))


func call_action_enabled(definition: Dictionary, context: Dictionary) -> bool:
	return _call_optional_bool(definition, "enabled_target", "enabled_method", [context], true)


func call_action_pressed(definition: Dictionary, context: Dictionary) -> void:
	_call_required(definition, "pressed_target", "pressed_method", [context])


func call_widget_create(definition: Dictionary, player_container: Node, shop: Node) -> Control:
	return _call_required(definition, "create_target", "create_method", [player_container, shop])


func call_widget_refresh(definition: Dictionary, widget: Control, player_index: int, shop: Node) -> void:
	_call_required(definition, "refresh_target", "refresh_method", [widget, player_index, shop])


func call_shop_hook(definition: Dictionary, context: Dictionary) -> void:
	_call_required(definition, "target", "method", [context])


func _validate_popup_action(definition: Dictionary) -> void:
	if not definition.has("pressed_target") or not definition.has("pressed_method"):
		push_error("RemusUtils popup action requires pressed_target and pressed_method.")
	if definition.has("scope") and not _is_valid_scope(str(definition["scope"])):
		push_error("RemusUtils popup action has invalid scope: %s" % definition["scope"])


func _validate_player_status_widget(definition: Dictionary) -> void:
	if not definition.has("create_target") or not definition.has("create_method"):
		push_error("RemusUtils player status widget requires create_target and create_method.")
	if not definition.has("refresh_target") or not definition.has("refresh_method"):
		push_error("RemusUtils player status widget requires refresh_target and refresh_method.")


func _require_id(definition: Dictionary, label: String) -> String:
	var value = str(definition.get("id", ""))
	if value == "":
		push_error("RemusUtils %s requires a non-empty id." % label)
	return value


func _is_valid_scope(scope: String) -> bool:
	return scope in [
		ACTION_SCOPE_ANY,
		ACTION_SCOPE_ITEM,
		ACTION_SCOPE_WEAPON,
		ACTION_SCOPE_CHARACTER
	]


func _action_matches_scope(definition: Dictionary, context: Dictionary) -> bool:
	var scope = str(definition.get("scope", ACTION_SCOPE_ANY))
	match scope:
		ACTION_SCOPE_ANY:
			return true
		ACTION_SCOPE_ITEM:
			return bool(context.get("is_item", false)) and not bool(context.get("is_character", false))
		ACTION_SCOPE_WEAPON:
			return bool(context.get("is_weapon", false))
		ACTION_SCOPE_CHARACTER:
			return bool(context.get("is_character", false))
		_:
			return false


func _call_optional(definition: Dictionary, target_key: String, method_key: String, args: Array, fallback):
	if not definition.has(target_key) or not definition.has(method_key):
		return fallback

	var target = definition[target_key]
	var method_name = str(definition[method_key])
	if target == null or method_name == "":
		return fallback
	if not target.has_method(method_name):
		return fallback

	return target.callv(method_name, args)


func _call_optional_bool(definition: Dictionary, target_key: String, method_key: String, args: Array, fallback: bool) -> bool:
	return bool(_call_optional(definition, target_key, method_key, args, fallback))


func _call_required(definition: Dictionary, target_key: String, method_key: String, args: Array):
	if not definition.has(target_key) or not definition.has(method_key):
		push_error("RemusUtils required callback is missing: %s / %s" % [target_key, method_key])
		return null

	var target = definition[target_key]
	var method_name = str(definition[method_key])
	if target == null or method_name == "":
		push_error("RemusUtils required callback is empty: %s / %s" % [target_key, method_key])
		return null
	if not target.has_method(method_name):
		push_error("RemusUtils target %s does not implement method %s" % [target, method_name])
		return null

	return target.callv(method_name, args)


func _sort_actions(a: Dictionary, b: Dictionary) -> bool:
	var a_order = int(a.get("order", 1000))
	var b_order = int(b.get("order", 1000))
	if a_order != b_order:
		return a_order < b_order
	return str(a.get("id", "")) < str(b.get("id", ""))


func _sort_widgets(a: Dictionary, b: Dictionary) -> bool:
	var a_order = int(a.get("order", 1000))
	var b_order = int(b.get("order", 1000))
	if a_order != b_order:
		return a_order < b_order
	return str(a.get("id", "")) < str(b.get("id", ""))


func _sort_hooks(a: Dictionary, b: Dictionary) -> bool:
	var a_order = int(a.get("order", 1000))
	var b_order = int(b.get("order", 1000))
	if a_order != b_order:
		return a_order < b_order
	return str(a.get("id", "")) < str(b.get("id", ""))
