class_name CardView
extends Button

signal card_pressed(card_id)

@export var selected := false : set = set_selected
@export var small := false : set = set_small

var card_data: Dictionary = {}
var _hovered := false

@onready var _top_rank: Label = $Margin/TopLeft/TopRank
@onready var _top_suit: Label = $Margin/TopLeft/TopSuit
@onready var _bottom_rank: Label = $Margin/BottomRight/BottomRank
@onready var _bottom_suit: Label = $Margin/BottomRight/BottomSuit
@onready var _center_rank: Label = $Margin/Center/CenterVBox/CenterRank
@onready var _center_suit: Label = $Margin/Center/CenterVBox/CenterSuit

const SUIT_META := {
	"S": {"symbol": "♠", "color": Color("#111827")},
	"H": {"symbol": "♥", "color": Color("#e11d48")},
	"C": {"symbol": "♣", "color": Color("#111827")},
	"D": {"symbol": "♦", "color": Color("#e11d48")},
	"J": {"symbol": "🃏", "color": Color("#b45309")},
}

func _ready() -> void:
	pressed.connect(_on_pressed)
	mouse_entered.connect(func():
		_hovered = true
		_update_visual()
	)
	mouse_exited.connect(func():
		_hovered = false
		_update_visual()
	)
	_apply_card_content()
	_update_visual()

func set_card(card: Dictionary) -> void:
	card_data = card.duplicate(true)
	_apply_card_content()
	_update_visual()

func _apply_card_content() -> void:
	if not is_node_ready():
		return

	var suit := String(card_data.get("suit", "S"))
	var rank := String(card_data.get("rank", "?"))
	var suit_data: Dictionary = SUIT_META.get(suit, SUIT_META["S"])
	var symbol := String(suit_data["symbol"])
	var color: Color = suit_data["color"]
	var edge_top := _edge_rank(rank, true)
	var edge_bottom := _edge_rank(rank, false)
	var center_rank := _render_rank(rank)

	_top_rank.text = edge_top
	_top_suit.text = symbol
	_bottom_rank.text = edge_bottom
	_bottom_suit.text = symbol
	_center_rank.text = center_rank
	_center_suit.text = symbol

	for label in [_top_rank, _top_suit, _bottom_rank, _bottom_suit, _center_rank, _center_suit]:
		label.modulate = color

func set_selected(value: bool) -> void:
	selected = value
	_update_visual()

func set_small(value: bool) -> void:
	small = value
	_update_visual()

func _render_rank(rank: String) -> String:
	if rank == "BJ":
		return "BJ"
	if rank == "RJ":
		return "RJ"
	return rank

func _edge_rank(rank: String, top: bool) -> String:
	if rank == "BJ":
		return "小" if top else "鬼"
	if rank == "RJ":
		return "大" if top else "鬼"
	return rank

func _update_visual() -> void:
	if not is_node_ready():
		return

	custom_minimum_size = Vector2(50, 66) if small else Vector2(90, 132)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color.WHITE
	bg.border_color = Color("#cbd5e1")
	bg.border_width_left = 2
	bg.border_width_top = 2
	bg.border_width_right = 2
	bg.border_width_bottom = 2
	bg.corner_radius_top_left = 8
	bg.corner_radius_top_right = 8
	bg.corner_radius_bottom_left = 8
	bg.corner_radius_bottom_right = 8

	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color("#ffffff")
	shadow.border_color = bg.border_color
	shadow.border_width_left = bg.border_width_left
	shadow.border_width_top = bg.border_width_top
	shadow.border_width_right = bg.border_width_right
	shadow.border_width_bottom = bg.border_width_bottom
	shadow.corner_radius_top_left = bg.corner_radius_top_left
	shadow.corner_radius_top_right = bg.corner_radius_top_right
	shadow.corner_radius_bottom_left = bg.corner_radius_bottom_left
	shadow.corner_radius_bottom_right = bg.corner_radius_bottom_right

	if selected:
		bg.border_color = Color("#0ea5e9")
		position.y = -16
	elif _hovered and not disabled and not small:
		position.y = -8
	else:
		position.y = 0

	add_theme_stylebox_override("normal", bg)
	add_theme_stylebox_override("hover", bg)
	add_theme_stylebox_override("pressed", bg)
	add_theme_stylebox_override("disabled", shadow)

	var edge_size := 10 if small else 12
	var center_suit_size := 18 if small else 34
	var center_rank_size := 10 if small else 12

	for label in [_top_rank, _top_suit, _bottom_rank, _bottom_suit]:
		label.add_theme_font_size_override("font_size", edge_size)
	_top_rank.add_theme_font_size_override("font_size", edge_size)
	_bottom_rank.add_theme_font_size_override("font_size", edge_size)
	_center_suit.add_theme_font_size_override("font_size", center_suit_size)
	_center_rank.add_theme_font_size_override("font_size", center_rank_size)
	_center_rank.visible = not small

func _on_pressed() -> void:
	if card_data.has("id"):
		emit_signal("card_pressed", String(card_data["id"]))
