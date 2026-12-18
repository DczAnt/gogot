extends Node

# 语言中枢：默认中文，en 英文；I18n.t("中文原文") 命中字典即翻译
var lang := "zh"
var en := {}
const LANG_PATH := "user://gogot_lang.txt"

const HELP_ZH := """核心循环：放牧吃草 → 羊长毛/产羔 → 看行情卖羊(毛) → 换钱扩产。

· 顶栏：金币 / 天数季节。按钮：市场、图鉴、帮助、存档、读档。
· 市场面板：左买(羊/饲料/地)，右卖(羊/毛)，按价格排序。
· 行情窗(右上)：C/B/A/S 四档价格+走势，低买高卖。
· 行情每3秒跳动；新闻冲击价格；狂热期后可能泡沫破裂。
· 每20天自动剪毛产羊毛；羊群随天数繁殖(受容量限制)。
· 买地扩容量，升级牧区提容量与产出加成。
· 图鉴：买到/拥有品种即解锁；集齐64品种有成就。
· 成就：羊群/资产/牧区/图鉴里程碑发奖金。
· 离线也结算(最多60天，收益80%)。"""

const HELP_EN := """Core loop: graze -> grow wool & lambs -> watch the market, sell sheep/wool -> reinvest & expand.

· Top bar: money / day-season. Buttons: Market, Codex, Help, Save, Load.
· Market panel: buy (sheep/feed/land) left, sell (sheep/wool) right, sorted by price.
· Quote window (top right): C/B/A/S prices + sparklines; buy low, sell high.
· Prices tick every 3s; news shocks move prices; booms may bubble & crash.
· Shear wool every 20 days; the flock breeds over time (capacity-limited).
· Buy land to expand capacity; upgrade pastures for capacity & output bonus.
· Codex: breeds unlock when bought/owned; collect all 64 for an achievement.
· Achievements pay bonuses for flock/wealth/land/codex milestones.
· Offline progress settles up to 60 days (80% yield)."""

func _ready() -> void:
	_load_dict()
	if FileAccess.file_exists(LANG_PATH):
		lang = FileAccess.get_file_as_string(LANG_PATH).strip_edges()

func _load_dict() -> void:
	var f := FileAccess.open("res://i18n_en.txt", FileAccess.READ)
	if f == null:
		return
	while not f.eof_reached():
		var l := f.get_line()
		if l == "" or l.begins_with("#"):
			continue
		var parts := l.split("\t")
		if parts.size() >= 2:
			en[parts[0]] = parts[1].replace("\\n", "\n")
	f.close()

func t(s: String) -> String:
	if s == "__HELP__":
		return HELP_EN if lang == "en" else HELP_ZH
	if lang == "en":
		return en.get(s, s)
	return s

func toggle() -> void:
	lang = "en" if lang == "zh" else "zh"
	var f := FileAccess.open(LANG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(lang)
		f.close()
	var eco := get_tree().root.get_node_or_null("Economy")
	if eco != null and eco.has_method("reload_news"):
		eco.reload_news()
	get_tree().reload_current_scene()