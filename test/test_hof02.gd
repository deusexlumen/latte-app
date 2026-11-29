# PURPOSE: Versuch 02 (HOF-02 „Die Linde“): eingefrorene Dateien, Treiber gleich Kern, Reproduzierbarkeit, Kausalität,
# PURPOSE: Spieler sieht nur eigenes Wissen, Flur ohne Einschaltung unverändert, gespeicherte Ergebnisse reproduzierbar.
# ARCHITECTURE: test
# DEPENDENCIES: Grammatik, GrammatikVorgang, grammatik/vorgang_ansicht.tscn, flur/flur.gd
# PIPELINE: test
# LAST_VALIDATED: 2026-11-29
extends GutTest

const G := preload("res://grammatik/kern.gd")
const V := preload("res://grammatik/vorgang.gd")
const FlurScript := preload("res://flur/flur.gd")
const PATH := "res://grammatik/vorgaenge/hof02_linde.json"
const RESULTS := "res://grammatik/vorgaenge/hof02_ergebnisse.json"

## Eingefroren vor dem ersten Lauf (docs/grammatik-experiment-02-plan.md, Abschnitt 0).
const FROZEN := {
	"res://grammatik/kern.gd": "0d98a981d6fcb6da065d06d3e61e229a3a38b9e82a033258355f3468ccb2f168",
	"res://grammatik/vorgang.gd": "7a4ff0a6fb0ca69e2fee9d74268d2d4e4c103c5c964fa0be59b6b9ee0b2c6e4f",
	"res://grammatik/vorgaenge/hof02_linde.json": "6c215ae59d8f6abf070a43be3ac23af6fb3ec3e776640890e49f8e7c6a71bc10",
	# Eingefroren 65df3b73…; Korrektur K1 vor jedem Ergebnis (Auswertung, Abschnitt Integrität):
	"res://tools/hof02_reihen.gd": "d7e1cfab0440b2afd09ef721bdf4f0a0043901557451083d76495ee5a28a6ac3",
}


func _scn() -> Dictionary:
	return G.load_scenario(PATH)


func test_frozen_files_are_unchanged() -> void:
	for path in FROZEN:
		assert_eq(FileAccess.get_sha256(path), FROZEN[path], "eingefroren: %s" % path)


func test_scenario_separates_the_layers() -> void:
	var scn := _scn()
	assert_eq(G.scenario_errors(scn), [])
	var layers := {}
	for r in scn["rules"]:
		layers[str(r.get("schicht", "?"))] = true
		# Handlungen hängen an Beziehungen (Rolle), nie an einer Kennung.
		if r.has("by"):
			assert_false(JSON.stringify(r.get("when", "")).contains("\"==\",\"?a\""), "%s: keine Sonderregel für eine Figur" % r["id"])
	assert_eq(layers.keys(), ["welt", "institution", "handlung"], "drei Regelebenen")


## Schnelle Fassung (Tiefe 0, wie R8): Tiefe 1 braucht je Lauf 90 s und mehr (Auswertung, Laufzeit).
func _fast() -> Dictionary:
	var scn := _scn()
	scn["options"]["depth"] = 0
	return scn


func test_driver_without_player_action_equals_the_kernel_for_everyone_else() -> void:
	var scn := _fast()
	var kernel := G.run(scn)
	var driven := V.play(scn, "spieler", {})
	var a := []
	var b := []
	for e in kernel["log"]:
		if str(e["actor"]) != "spieler":
			a.append([e["tick"], e["kind"], e["rule"], e["actor"], e["changes"]])
	for e in driven["S"]["log"]:
		if str(e["actor"]) != "spieler":
			b.append([e["tick"], e["kind"], e["rule"], e["actor"], e["changes"]])
	assert_eq(JSON.stringify(a), JSON.stringify(b), "Treiber und Kern ergeben dieselben Ereignisse aller anderen")
	assert_eq(JSON.stringify(G.final_view(kernel)["world"], "", true), JSON.stringify(G.final_view(driven["S"])["world"], "", true), "gleiche Welt")


func test_player_run_is_reproducible_replayable_and_causal() -> void:
	var scn := _fast()
	var policy := {"1": "hof_gehen", "3": "vermerk(true)"}
	var a := V.play(scn, "spieler", policy)
	var b := V.play(scn, "spieler", policy)
	assert_eq(G.fingerprint(a["S"]), G.fingerprint(b["S"]), "gleicher Lauf")
	assert_eq(G.causality_errors(a["S"]), [])
	assert_eq(a["S"]["errors"], [])
	var rp := G.replay(a["S"])
	var fv := G.final_view(a["S"])
	for k in ["world", "public", "beliefs"]:
		assert_eq(JSON.stringify(rp[k], "", true), JSON.stringify(fv[k], "", true), "nachgespielt: " + k)
	assert_eq(a["unavailable"], [], "jede Handlung der Strategie stand zur Wahl")


func test_player_options_come_from_the_same_grammar() -> void:
	var scn := _scn()
	var run := V.start(scn, "spieler")
	var labels := V.option_labels(run)
	assert_has(labels, "hof_gehen")
	assert_has(labels, "sagen(albers,true)")
	assert_has(labels, "vermerk(false)")
	assert_does_not_have(labels, "ansehen", "ansehen erst im Hof")
	assert_does_not_have(labels, "sperren(brehm)", "sperren nur, wer zuständig ist")
	assert_false(V.act(run, "sperren(brehm)"), "nicht zur Wahl: gilt als Abwarten")
	assert_eq((run["unavailable"] as Array).size(), 1)


func test_view_shows_only_what_the_player_knows() -> void:
	var view: Control = load("res://grammatik/vorgang_ansicht.tscn").instantiate()
	add_child_autofree(view)
	view.begin()
	var akte := "\n".join(view.akte_lines())
	assert_false(akte.contains("Linde: morsch: ja"), "die Wahrheit (morsch) steht nicht in der Akte des Spielers")
	assert_true(akte.contains("vermutlich"), "Unwissen erscheint als Vermutung")
	assert_has(view.button_texts(), "Abwarten")
	view.choose("hof_gehen")
	assert_eq(int(view.run["S"]["tick"]), 2, "ein Takt vergangen")


func test_flur_is_unchanged_unless_the_experiment_is_switched_on() -> void:
	FlurScript.force_hof02 = false
	var flur: Control = load("res://flur/flur.tscn").instantiate()
	add_child_autofree(flur)
	var texts := []
	for b in flur.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	assert_does_not_have(texts, "Versuch: Die Linde", "aus: kein Knopf")
	FlurScript.force_hof02 = true
	var flur2: Control = load("res://flur/flur.tscn").instantiate()
	add_child_autofree(flur2)
	var found := false
	for b in flur2.find_children("*", "Button", true, false):
		if (b as Button).text == "Versuch: Die Linde":
			found = true
			assert_eq((b as Button).pressed.get_connections()[0]["callable"].get_bound_arguments(), [FlurScript.VERSUCH_HOF02])
	assert_true(found, "an: Knopf führt in den Versuch")
	FlurScript.force_hof02 = null
	assert_false(FlurScript.versuch_hof02_aktiv(), "Standard ohne Startargument und Datei: aus")


## Die gespeicherten Ergebnisse der Versuchsreihen sind reproduzierbar: Stichprobe aus jeder Reihe neu gerechnet.
func test_stored_results_reproduce() -> void:
	if not FileAccess.file_exists(RESULTS):
		fail_test("Ergebnisdatei fehlt")
		return
	var stored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RESULTS))
	assert_eq(stored["kern_sha256"], FROZEN["res://grammatik/kern.gd"])
	assert_eq(stored["szenario_sha256"], FROZEN[PATH])
	var scn := _scn()
	var checked := 0
	for r in stored["laeufe"]:
		if not ["R8-tiefe0-P0", "R8-tiefe0-P4", "R4-kurz_vor_bruch-P0"].has(str(r["id"])):
			continue
		var s := G.variant(scn, "kurz_vor_bruch" if str(r["id"]).contains("kurz_vor_bruch") else "basis")
		if str(r["id"]).begins_with("R8"):
			s["options"]["depth"] = 0
		var run := V.play(s, "spieler", r["policy"])
		assert_eq(G.fingerprint(run["S"]).substr(0, 16), r["fingerabdruck"], "reproduziert: %s" % r["id"])
		checked += 1
	assert_eq(checked, 3, "Stichprobe vollständig")
