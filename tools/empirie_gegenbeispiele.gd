# PURPOSE: Führt die minimalen Gegenbeispiele (grammatik/empirie/gegenbeispiele/*.json) auf dem unveränderten Kern aus,
# PURPOSE: dazu GB7 (Regel als Zustand) und GB8 (Rechenaufwand einer Abstimmung mit n Personen, Tiefe 1).
# ARCHITECTURE: tools
# DEPENDENCIES: Grammatik
# PIPELINE: untersuchung (docs/empirie/bericht-2026-11.md)
# LAST_VALIDATED: 2026-11-29
extends SceneTree

# Aufruf: godot --headless --path . --script res://tools/empirie_gegenbeispiele.gd [-- --skalierung]

const G := preload("res://grammatik/kern.gd")
const DIR := "res://grammatik/empirie/gegenbeispiele/"


func _init() -> void:
	var ok := true
	var names := Array(DirAccess.get_files_at(DIR))
	names.sort()
	for f in names:
		if not str(f).ends_with(".json"):
			continue
		var scn := G.load_scenario(DIR + f)
		print("== %s: %s" % [scn["id"], scn["mechanismus"]])
		for v in ["basis"] + (scn.get("variants", {}) as Dictionary).keys():
			var S := G.run_variant(scn, v)
			var acts := []
			for e in S["log"]:
				if str(e["kind"]) == "action":
					acts.append("T%d %s %s" % [int(e["tick"]), e["actor"], e["decision"]["chosen"]])
			var bel := {}
			for a in S["beliefs"]:
				for k in S["beliefs"][a]:
					var d: Array = S["beliefs"][a][k]["d"]
					if d.size() > 1 or not (scn.get("common", []) as Array).has(k):
						if not str(k).begins_with("@") and not str(k).contains("("):
							bel["%s:%s" % [a, k]] = d
			print("  [%s] Handlungen: %s" % [v, acts])
			print("  [%s] Welt: %s" % [v, _pick(S["world"], ["gesetz.angenommen", "vertrag.unterzeichnet", "entscheider.nutzen", "markt.verbot", "ladung.eingegangen"])])
			print("  [%s] Überzeugungen: %s" % [v, bel])
		for c in G.checks(scn):
			print("  %s [%s] %s" % ["OK  " if c["ok"] else "FAIL", c["variant"], c["text"]])
			ok = ok and c["ok"]
	# GB7: Eine Handlung, die eine Regel erzeugt (Gesetz schafft neue Befugnis), ist keine zulässige Änderung.
	var gb7 := {"id": "gb7", "entities": {"p": {"type": "person"}}, "actors": {"p": {"interests": {}}},
		"rules": [{"id": "gesetz_beschliessen", "by": "?a", "match": [["is", "?a", "person"]], "do": [{"add_rule": {"id": "neue_befugnis"}}]}]}
	print("== gb7_regel_als_zustand: Formfehler des Kerns: ", G.scenario_errors(gb7))
	ok = ok and not G.scenario_errors(gb7).is_empty()
	if OS.get_cmdline_user_args().has("--skalierung"):
		var scn6 := G.load_scenario(DIR + "gb6_abstimmung.json")
		for n in [3, 5, 7, 9]:
			var s := _vote(scn6, n)
			var t0 := Time.get_ticks_msec()
			var S := G.run(s)
			print("== gb8_skalierung n=%d Tiefe 1: %d ms, angenommen=%s" % [n, Time.get_ticks_msec() - t0, S["world"]["gesetz.angenommen"]])
	print("GEGENBEISPIELE_OK" if ok else "GEGENBEISPIELE_FAIL")
	quit(0 if ok else 1)


func _pick(w: Dictionary, keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		if w.has(k):
			out[k] = w[k]
	return out


## Abstimmung wie GB6 mit n Personen und Tiefe 1.
static func _vote(base: Dictionary, n: int) -> Dictionary:
	var s := base.duplicate(true)
	s["entities"] = {"gesetz": {"type": "sache", "attrs": {"angenommen": false}}}
	s["actors"] = {}
	s["order"] = []
	for i in range(1, n + 1):
		var a := "mdb%d" % i
		s["order"].append(a)
		s["entities"][a] = {"type": "person", "attrs": {"ja": false, "abgestimmt": false}}
		s["actors"][a] = {"interests": {"gesetz.angenommen": 5, a + ".ja": -1}}
	s["rules"][1]["when"] = [">=", ["count", [["is", "?x", "person"]], ["get", "?x", "ja"]], n / 2 + 1]
	s["options"] = {"depth": 1, "stop_when_quiet": false}
	return s
