# PURPOSE: Spielbare Oberfläche für einen Grammatik-Vorgang (Versuch 02, HOF-02 „Die Linde“): links, was Sie wissen und gesehen haben,
# PURPOSE: oben Ihre Möglichkeiten. Die Welt selbst zeigt die Oberfläche erst nach dem Ende (Aufklärung mit Ursachenkette).
# ARCHITECTURE: ui (Versuch, nur bei eingeschaltetem Versuch über den Flur erreichbar; rückbaubar durch Löschen von grammatik/vorgang*.gd, vorgaenge/ und der Zeilen im Flur)
# DEPENDENCIES: Grammatik, GrammatikVorgang, AmtTheme
# PIPELINE: runtime, test
# LAST_VALIDATED: 2026-11-29
extends Control

const G := preload("res://grammatik/kern.gd")
const V := preload("res://grammatik/vorgang.gd")
const AmtTheme := preload("res://app/amt_theme.gd")
const DEFAULT_PATH := "res://grammatik/vorgaenge/hof02_linde.json"

var scenario_path := DEFAULT_PATH
var scn := {}
var run := {}
var _seen_before := 0
var _body: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = AmtTheme.make()
	var bg := ColorRect.new()
	bg.color = AmtTheme.CONCRETE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	scn = G.load_scenario(scenario_path)
	show_intro()


func show_intro() -> void:
	_clear()
	_title("Versuch: %s" % scn.get("title", ""))
	_text(str(scn.get("premise", "")))
	_text("Hier wird nicht gewürfelt. Was geschieht, folgt aus dem, was Sie und die anderen tun und wissen. Sie sehen nur, was Sie selbst gesehen oder gehört haben. Dies ist ein Versuch; nichts wird gespeichert und nichts wirkt auf andere Teile des Amts.")
	_button("Vorgang beginnen", begin)


func begin() -> void:
	run = V.start(scn, str(scn["player"]))
	_seen_before = 0
	refresh()


func choose(label: String) -> void:
	_seen_before = V.seen_events(run).size()
	V.act(run, label)
	refresh()


func refresh() -> void:
	if bool(run["over"]):
		show_end()
		return
	_clear()
	_title("Takt %d von %d" % [int(run["S"]["tick"]), int(scn.get("ticks", 5))])
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 14)
	actions.add_theme_constant_override("v_separation", 12)
	_body.add_child(actions)
	for c in V.options(run):
		_button(_option_text(c), choose.bind(str(c["label"])), actions)
	_button("Abwarten", choose.bind(G.PASS), actions)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_body.add_child(row)
	row.add_child(_make_panel("Was Sie wissen", akte_lines()))
	row.add_child(_make_panel("Was Sie mitbekommen haben", seen_lines(_seen_before)))


func show_end() -> void:
	_clear()
	_title("Ende des Vorgangs nach Takt %d" % int(run["S"]["tick"]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_body.add_child(row)
	row.add_child(_make_panel("Was Sie wussten", akte_lines()))
	row.add_child(_make_panel("Wie es war", truth_lines()))
	_panel("Aufklärung: alles, was geschah, mit Ursachen (⟵)", full_lines())
	_button("Noch einmal", begin)
	_button("Zum Anfang", show_intro)


# ---------------------------------------------------------------- Inhalte (auch für Tests)

## Nur die Überzeugungen des Spielers. Die Welt selbst wird hier nie gelesen.
func akte_lines() -> Array:
	var out := []
	var names: Dictionary = scn.get("names", {})
	var mine: Dictionary = run["S"]["beliefs"].get(run["player"], {})
	for k in names:
		if not mine.has(k):
			continue
		out.append("%s: %s" % [names[k], _dist_text(mine[k]["d"])])
	return out


func seen_lines(from: int = 0) -> Array:
	var out := []
	var evs := V.seen_events(run)
	for i in range(from, evs.size()):
		var e: Dictionary = evs[i]
		if str(e["kind"]) == "pass":
			continue
		out.append(_event_text(e))
	if out.is_empty():
		out.append("Nichts Neues.")
	return out


func truth_lines() -> Array:
	var out := []
	var names: Dictionary = scn.get("names", {})
	for k in names:
		if (run["S"]["world"] as Dictionary).has(k):
			out.append("%s: %s" % [names[k], _value_text(run["S"]["world"][k])])
	return out


func full_lines() -> Array:
	var out := []
	var seen: Array = run["S"]["seen"].get(run["player"], [])
	for e in run["S"]["log"]:
		if str(e["kind"]) == "pass" and not e.has("decision"):
			continue
		var mark := "" if seen.has(e["id"]) else "[nicht gesehen] "
		out.append(mark + G.describe(e))
	return out


func _event_text(e: Dictionary) -> String:
	var names: Dictionary = scn.get("names", {})
	var who := str(names.get(str(e["actor"]), e["actor"])) if str(e["actor"]) != "" else "Im Hof"
	var t := str(e.get("text", ""))
	for k in names:
		t = t.replace(str(k), str(names[k]))
	t = t.replace("true", "ja").replace("false", "nein")
	if t == "":
		t = str(e["rule"])
	return "Takt %d · %s: %s" % [int(e["tick"]), who, t] if str(e["actor"]) == "" else "Takt %d · %s" % [int(e["tick"]), t]


func _option_text(c: Dictionary) -> String:
	var names: Dictionary = scn.get("names", {})
	var t := str(c["rule"].get("text", c["label"]))
	for k in c["bind"]:
		t = t.replace(str(k), str(names.get(str(c["bind"][k]), c["bind"][k])))
	return t.replace("true", "ja").replace("false", "nein")


func _dist_text(d: Array) -> String:
	if d.size() == 1:
		return _value_text(d[0][0])
	var parts := []
	for pair in d:
		parts.append("%s (%d %%)" % [_value_text(pair[0]), roundi(float(pair[1]) * 100.0)])
	return "vermutlich " + ", ".join(parts)


func _value_text(v: Variant) -> String:
	if v is bool:
		return "ja" if v else "nein"
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return str(v)


func button_texts() -> Array:
	var out: Array = []
	for b in _body.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return out


# ---------------------------------------------------------------- Bausteine

func _clear() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _title(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 26)
	_body.add_child(l)


func _text(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	_body.add_child(l)


func _button(text: String, action: Callable, parent: Node = null) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(action)
	(parent if parent != null else _body).add_child(b)


func _panel(heading: String, lines: Array) -> void:
	_body.add_child(_make_panel(heading, lines))


func _make_panel(heading: String, lines: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AmtTheme.block(AmtTheme.PAPER, AmtTheme.INK, 3, 6))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 18)
	h.add_theme_color_override("font_color", AmtTheme.SIGNAL)
	column.add_child(h)
	for line in lines:
		var l := Label.new()
		l.text = str(line)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(420, 0)
		l.add_theme_color_override("font_color", AmtTheme.INK)
		column.add_child(l)
	return panel
