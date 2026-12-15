class_name GameFilter
extends RefCounted
## 분류 탭 · 인원 · 초성으로 게임 목록을 거르는 규칙. (화면과 따로 있어서 시험하기 쉬워요)

## 자동 분류 이름 (분류 id 와 안 겹치게 _ 로 시작)
const ALL := "_all"
const FEATURED := "_featured"   ## ⭐ 추천: 직원이 F2 에서 고른 것
const POPULAR := "_popular"     ## 🔥 인기: 지난 30일 많이 켜진 순서
const NEW := "_new"             ## 🆕 새 게임: 추가한 지 30일 안
const RECENT := "_recent"       ## 🕘 최근: 이 PC 에서 마지막으로 한 게임 8개

const POPULAR_DAYS := 30
const RECENT_COUNT := 8
## 게임이 이 수 이하면 탭 없이 전체를 바로 보여 줘요
const SMALL_LIBRARY := 12

const CHOSUNG := "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
## 쌍자음은 기본 자음으로 묶어요 (ㄲ → ㄱ). 터치 자판에는 기본 14개만 있어요.
const DOUBLE := {"ㄲ": "ㄱ", "ㄸ": "ㄷ", "ㅃ": "ㅂ", "ㅆ": "ㅅ", "ㅉ": "ㅈ"}
const KEYS := ["ㄱ", "ㄴ", "ㄷ", "ㄹ", "ㅁ", "ㅂ", "ㅅ", "ㅇ", "ㅈ", "ㅊ", "ㅋ", "ㅌ", "ㅍ", "ㅎ"]


## 이름의 초성만 뽑아요. "볼링" → "ㅂㄹ", "다트 2" → "ㄷㅌ2"  (띄어쓰기는 뺌, 영어는 소문자)
static func chosung_of(text: String) -> String:
	var out := ""
	for i in range(text.length()):
		var code := text.unicode_at(i)
		if code >= 0xAC00 and code <= 0xD7A3:
			out += _base(CHOSUNG[(code - 0xAC00) / 588])
		elif text[i] == " " or text[i] == "\t":
			continue
		elif CHOSUNG.contains(text[i]):
			out += _base(text[i])
		else:
			out += text[i].to_lower()
	return out


static func _base(ch: String) -> String:
	return DOUBLE.get(ch, ch)


## 이름이 이 초성으로 시작하나요? (빈 초성은 모두 통과)
static func matches_chosung(game_name: String, query: String) -> bool:
	if query == "":
		return true
	return chosung_of(game_name).begins_with(chosung_of(query))


## 분류 탭 하나에 들어갈 게임들.
## ctx: {"featured": [id...], "stats": PlayStats, "now": 현재 unix 시간}
static func by_tab(games: Array[GameInfo], tab: String, ctx: Dictionary = {}) -> Array[GameInfo]:
	var out: Array[GameInfo] = []
	var stats: PlayStats = ctx.get("stats")
	var now: int = int(ctx.get("now", Time.get_unix_time_from_system()))
	match tab:
		ALL:
			out.assign(games)
		FEATURED:
			var ids: Array = ctx.get("featured", [])
			for g in games:
				if g.id in ids:
					out.append(g)
		NEW:
			for g in games:
				if g.is_new(now):
					out.append(g)
		POPULAR:
			if stats:
				var since := now - POPULAR_DAYS * 86400
				var counted: Array = []
				for g in games:
					var n := stats.count_since(g.id, since)
					if n > 0:
						counted.append([n, g])
				counted.sort_custom(func(a: Array, b: Array) -> bool:
					return a[0] > b[0] or (a[0] == b[0] and a[1].game_name < b[1].game_name))
				for c in counted:
					out.append(c[1])
		RECENT:
			if stats:
				var by_id := {}
				for g in games:
					by_id[g.id] = g
				for id in stats.recent_ids(RECENT_COUNT * 4):
					if by_id.has(id) and out.size() < RECENT_COUNT:
						out.append(by_id[id])
		_:
			for g in games:
				if tab in g.category:
					out.append(g)
	return out


## 탭 + 인원(0 = 상관없음) + 초성 을 모두 만족하는 게임들
static func apply(games: Array[GameInfo], tab: String, players: int, chosung: String, ctx: Dictionary = {}) -> Array[GameInfo]:
	var out: Array[GameInfo] = []
	for g in by_tab(games, tab, ctx):
		if players > 0 and not (g.players[0] <= players and players <= g.players[1]):
			continue
		if not matches_chosung(g.game_name, chosung):
			continue
		out.append(g)
	return out
