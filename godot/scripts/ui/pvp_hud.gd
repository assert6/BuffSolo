class_name PvpHud
extends TrainingHud
## Shared touch controls, with no local pause or modal card draft in PvP.

var room_code: String = ""
var player_id: int = 1
var connection_label: Label
var _exit_dialog: ConfirmationDialog

func _build_top() -> void:
	var scoreboard: PanelContainer = _panel()
	scoreboard.name = "PvpScoreboard"
	_place(scoreboard, Vector2(0.5, 0), Vector2(-230, 16), Vector2(460, 88))
	var box: VBoxContainer = _vbox(scoreboard, 2)
	_mission_label = _label(box, "你  0  :  0  对手", 25, TEXT)
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label = _label(box, "00:00  ·  三次击杀或摧毁核心", 14, MUTED)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	connection_label = _label(self, "", 13, MUTED)
	connection_label.position = Vector2(24, 24)
	connection_label.size = Vector2(390, 40)
	var exit_button: Button = _button("退出对局", Vector2(116, 48))
	exit_button.name = "PvpExitButton"
	_place(exit_button, Vector2(1, 0), Vector2(-140, 22), Vector2(116, 48))
	exit_button.pressed.connect(toggle_pause)
	_exit_dialog = ConfirmationDialog.new()
	_exit_dialog.title = "退出对局"
	_exit_dialog.dialog_text = "退出将判为放弃，本场战斗不会暂停。"
	_exit_dialog.ok_button_text = "退出对局"
	_exit_dialog.cancel_button_text = "继续对战"
	_exit_dialog.confirmed.connect(func() -> void: home_requested.emit())
	add_child(_exit_dialog)

func _build_controls() -> void:
	super._build_controls()
	var hints: Control = get_node_or_null("BattleHints") as Control
	if hints != null:
		for child: Node in hints.get_children():
			if child is Label:
				child.text = "◆  三次击杀 · 或摧毁核心  ◆"

func toggle_pause() -> void:
	clear_combat_input()
	joystick.cancel()
	_exit_dialog.popup_centered(Vector2i(420, 160))

func is_modal_open() -> bool:
	return super.is_modal_open() or (is_instance_valid(_exit_dialog) and _exit_dialog.visible)

func update_battle(state: Dictionary) -> void:
	super.update_battle(state)
	var own_kills: int = 0
	var other_kills: int = 0
	for player: Dictionary in state.get("players", []):
		if int(player.id) == player_id:
			own_kills = int(player.get("kills", 0))
		else:
			other_kills = int(player.get("kills", 0))
	_mission_label.text = "你  %d  :  %d  对手" % [own_kills, other_kills]
	var seconds: int = int(state.get("elapsed", 0.0))
	_timer_label.text = "%02d:%02d  ·  三次击杀或摧毁核心" % [seconds / 60, seconds % 60]
	_boss_locator.hide()

func show_card_choices(_options: Array) -> void:
	pass # PvpDraftPanel owns the non-blocking draft.
