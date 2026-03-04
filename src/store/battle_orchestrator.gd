class_name BattleOrchestrator
extends Node

signal announcement_changed(text)

var _queue: Array = []
var _active := false
var _announcement_timer: Timer
var _enemy_timer: Timer
var _watchdog_timer: Timer

func _ready() -> void:
	_announcement_timer = Timer.new()
	_announcement_timer.one_shot = true
	add_child(_announcement_timer)
	_announcement_timer.timeout.connect(_on_announcement_timeout)

	_enemy_timer = Timer.new()
	_enemy_timer.one_shot = true
	add_child(_enemy_timer)
	_enemy_timer.timeout.connect(_on_enemy_timeout)

	_watchdog_timer = Timer.new()
	_watchdog_timer.one_shot = true
	add_child(_watchdog_timer)
	_watchdog_timer.timeout.connect(_on_watchdog_timeout)

func enqueue_announcement(text: String, duration: float) -> void:
	if text.strip_edges().is_empty():
		return
	_queue.append({"text": text, "duration": duration})
	_try_play_next()

func clear_announcements() -> void:
	_queue.clear()
	_active = false
	_announcement_timer.stop()
	emit_signal("announcement_changed", "")

func schedule_enemy_action(delay_sec: float, watchdog_sec: float) -> void:
	_enemy_timer.stop()
	_watchdog_timer.stop()
	_enemy_timer.wait_time = delay_sec
	_watchdog_timer.wait_time = watchdog_sec
	_enemy_timer.start()
	_watchdog_timer.start()

func cancel_enemy_timers() -> void:
	_enemy_timer.stop()
	_watchdog_timer.stop()

func _try_play_next() -> void:
	if _active:
		return
	if _queue.is_empty():
		return
	var next: Dictionary = _queue.pop_front()
	_active = true
	emit_signal("announcement_changed", String(next["text"]))
	_announcement_timer.wait_time = float(next["duration"])
	_announcement_timer.start()

func _on_announcement_timeout() -> void:
	_active = false
	emit_signal("announcement_changed", "")
	_try_play_next()

func _on_enemy_timeout() -> void:
	if has_node("/root/RunStore"):
		var store = get_node("/root/RunStore")
		store.enemy_act()
		store.set_enemy_thinking(false)

func _on_watchdog_timeout() -> void:
	if has_node("/root/RunStore"):
		var store = get_node("/root/RunStore")
		if store.is_enemy_thinking:
			store.set_enemy_thinking(false)
