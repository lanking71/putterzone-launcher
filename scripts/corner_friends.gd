class_name CornerFriends
extends Control
## 화면 아래 두 구석에서 바다 친구가 손 흔들어요. (연출이 "끄기" 면 가만히 서 있어요)

var _items: Array[Dictionary] = []
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("seal", Vector2(20, 1080 - 150), 150.0, 0.0)
	_add("penguin", Vector2(1920 - 20 - 140, 1080 - 150), 140.0, 1.7)


func _add(id: String, pos: Vector2, side: float, phase: float) -> void:
	var tex := ScreenViews.friend(id)
	if tex == null:
		return
	var pic := ScreenViews.picture(tex, pos, Vector2(side, side))
	pic.pivot_offset = Vector2(side / 2.0, side)   # 발끝을 중심으로 흔들어요
	add_child(pic)
	_items.append({"node": pic, "phase": phase, "base": pos})


func _process(delta: float) -> void:
	if not Fx.on():
		for it in _items:
			(it["node"] as Control).rotation = 0.0
		return
	_t += delta
	for it in _items:
		var n: Control = it["node"]
		var wave := sin(_t * 4.5 + it["phase"])
		n.rotation = wave * 0.16
		n.position = it["base"] + Vector2(0, -absf(sin(_t * 2.2 + it["phase"])) * 14.0)
