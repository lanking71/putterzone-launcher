class_name ScreenViews
extends RefCounted
## 화면 3개가 같이 쓰는 것: 제목 글자, 로고 그림.

const TITLE := "퍼터존 게임 천국"
const LOGO_WHITE := "res://assets/ui/start_logo.png"
const LOGO_COLOR := "res://assets/ui/start_logo_color.png"
const FRIENDS := ["penguin", "seal", "turtle", "octopus", "dolphin", "crab", "seahorse", "whale"]


## 로고 그림 (없으면 null). 흰색 로고는 검은 바탕용, 컬러 로고는 밝은 바탕용.
static func logo(color: bool) -> Texture2D:
	var path := LOGO_COLOR if color else LOGO_WHITE
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func friend(id: String) -> Texture2D:
	var path := "res://assets/characters/%s.png" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func picture(texture: Texture2D, pos: Vector2, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # 먼저! (안 하면 그림 크기보다 작게 못 줄여요)
	r.position = pos
	r.size = size
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
