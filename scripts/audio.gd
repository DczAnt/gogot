extends Node

# 音频中枢：SFX池 + BGM循环 + 事件驱动音效
var players := {}
var bgm: AudioStreamPlayer

func _ready() -> void:
	for nm in ["click", "coin", "sheep", "alert", "error"]:
		var path := "res://assets/audio/sfx/%s.wav" % nm
		if not ResourceLoader.exists(path):
			continue
		var p := AudioStreamPlayer.new()
		p.stream = load(path)
		p.volume_db = -6.0
		add_child(p)
		players[nm] = p
	var bp := "res://assets/audio/bgm.wav"
	if ResourceLoader.exists(bp):
		bgm = AudioStreamPlayer.new()
		bgm.stream = load(bp)
		bgm.volume_db = -14.0
		bgm.finished.connect(func(): bgm.play())
		add_child(bgm)
		bgm.play()
	Economy.event_happened.connect(_on_event)
	Economy.sheep_bought.connect(func(_n: String): play("sheep"))

func play(nm: String) -> void:
	var p = players.get(nm)
	if p != null:
		p.play()

func _on_event(t: String) -> void:
	var s := str(t)
	if s.begins_with("🏆"):
		play("coin")
	elif s.begins_with("💥") or s.begins_with("🚀"):
		play("alert")
	elif s.contains("金币不足") or s.contains("已满"):
		play("error")