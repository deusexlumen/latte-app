# PURPOSE: Versuch 02 (docs/grammatik-experiment-02-plan.md): führt die vorab festgelegten Versuchsreihen R1 bis R8 für HOF-02 aus
# PURPOSE: und schreibt die Ergebnisse nach grammatik/vorgaenge/hof02_ergebnisse.json. Mit --pruefen nur die Formprüfung, ohne Simulation.
# ARCHITECTURE: tools
# DEPENDENCIES: Grammatik, GrammatikVorgang
# PIPELINE: untersuchung
# LAST_VALIDATED: 2026-11-29
extends SceneTree

# Aufruf: godot --headless --path . --script res://tools/hof02_reihen.gd -- [--pruefen] [--reihe=R3] [--protokoll=<lauf-id>] [--schreiben]

const G := preload("res://grammatik/kern.gd")
const V := preload("res://grammatik/vorgang.gd")
const PATH := "res://grammatik/vorgaenge/hof02_linde.json"
const OUT := "res://grammatik/vorgaenge/hof02_ergebnisse.json"
## Abbruchkriterium aus dem Plan: ein einzelner Lauf länger als 120 s.
const MAX_MS := 120000
## Ereignisse, die den Ausgang bestimmen (für Agency und Sichtbarkeit).
const OUTCOME_RULES := ["ast_bricht", "faellen", "sperren", "freigeben", "band_spannen", "haftung", "gutachten_ergebnis", "aktenkundig"]

## Feste Spielerstrategien aus dem Plan (Takt: Handlung).
const POLICIES := {
	"P0": {},
	"P1": {"1": "hof_gehen"},
	"P2": {"1": "vermerk(true)"},
	"P3": {"1": "hof_gehen", "3": "sagen(albers,true)"},
	"P4": {"1": "hof_gehen", "3": "vermerk(true)"},
	"P5": {"1": "hof_gehen", "3": "band_spannen"},
	"P6": {"1": "vermerk(false)"},
	"P7": {"alle": "*"},
}
const P7_INTERESTS := {"hof.verletzt": -5, "spieler.ansehen": 1}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var base := G.load_scenario(PATH)
	if args.has("--pruefen"):
		var errs := lint(base)
		print("FORM_OK" if errs.is_empty() else "FORM_FEHLER %s" % str(errs))
		quit(0 if errs.is_empty() else 1)
		return
	var only := ""
	var show := ""
	for a in args:
		if a.begins_with("--reihe="):
			only = a.substr(8)
		if a.begins_with("--protokoll="):
			show = a.substr(12)
	var runs := plan(base)
	var results := []
	var aborted := ""
	for r in runs:
		if only != "" and not str(r["id"]).begins_with(only + "-"):
			continue
		if show != "" and str(r["id"]) != show:
			continue
		var res := execute(r)
		results.append(res)
		print("%-34s %6d ms  %s" % [res["id"], res["ms"], res["klasse"]])
		if show != "":
			print_protocol(res["_S"])
		res.erase("_S")
		if int(res["ms"]) > MAX_MS:
			aborted = "Lauf %s dauerte %d ms (Abbruchkriterium 120 s)" % [res["id"], res["ms"]]
			break
	if aborted != "":
		print("ABBRUCH: ", aborted)
	if args.has("--schreiben") and only == "" and show == "":
		var f := FileAccess.open(OUT, FileAccess.WRITE)
		f.store_string(JSON.stringify({"kern_sha256": FileAccess.get_sha256("res://grammatik/kern.gd"), "szenario_sha256": FileAccess.get_sha256(PATH), "abbruch": aborted, "laeufe": results}, "  ", false))
		print("geschrieben: ", OUT)
	quit(0)


# ------------------------------------------------------------ Formprüfung (keine Simulation)

## Formfehler des Kerns und Schlüssel, die eine Regel liest, die es nirgends gibt.
static func lint(scn: Dictionary) -> Array:
	var errs := G.scenario_errors(scn)
	var known := {}
	for id in scn["entities"]:
		for a in scn["entities"][id].get("attrs", {}):
			known["%s.%s" % [id, a]] = true
	var rel_types := {}
	for r in scn.get("relations", []):
		rel_types[r[0]] = true
	var all_rules: Array = (scn["rules"] as Array).duplicate()
	for vn in scn.get("variants", {}):
		for r in scn["variants"][vn].get("rules_add", []):
			all_rules.append(r)
	for r in all_rules:
		_walk(r.get("when", true), r, known, rel_types, errs)
		for e in r.get("do", []):
			for k in e:
				_walk(e[k], r, known, rel_types, errs)
		for atom in r.get("match", []):
			if str(atom[0]) == "rel" and not rel_types.has(atom[1]):
				errs.append("%s: Beziehung %s gibt es nicht" % [r["id"], atom[1]])
	for a in scn["actors"]:
		for k in scn["actors"][a].get("interests", {}):
			var key := str(k).trim_prefix("pub:")
			if not known.has(key):
				errs.append("Interesse %s: %s gibt es nicht" % [a, k])
	for k in scn.get("priors", {}):
		if not known.has(k):
			errs.append("Vorannahme zu unbekanntem Schlüssel %s" % k)
	for k in scn.get("outcome", {}):
		_walk(scn["outcome"][k], {"id": "outcome." + k}, known, rel_types, errs)
	return errs


static func _walk(x: Variant, r: Dictionary, known: Dictionary, rel_types: Dictionary, errs: Array) -> void:
	if not (x is Array) or (x as Array).is_empty():
		return
	var a: Array = x
	if a[0] is String and (a[0] == "get" or a[0] == "pub") and a.size() == 3 and not str(a[1]).begins_with("?"):
		if not known.has("%s.%s" % [a[1], a[2]]):
			errs.append("%s liest %s.%s, das es nicht gibt" % [r["id"], a[1], a[2]])
	if a[0] is String and a[0] == "rel" and a.size() == 4 and not rel_types.has(a[1]):
		errs.append("%s liest Beziehung %s, die es nicht gibt" % [r["id"], a[1]])
	for y in a:
		_walk(y, r, known, rel_types, errs)


# ------------------------------------------------------------ Plan der Läufe

## Alle Läufe der Reihen R1 bis R8, wie im Plan festgelegt. Jeder Lauf ändert gegenüber R1 genau eine Größe (Ausnahme R7: Suche).
static func plan(base: Dictionary) -> Array:
	var runs := []
	runs.append({"id": "R1-passiv", "reihe": "R1", "faktor": "keiner", "scn": base, "policy": POLICIES["P0"]})
	for n in 3:
		runs.append({"id": "R2-wiederholung-%d" % (n + 1), "reihe": "R2", "faktor": "Wiederholung", "scn": base, "policy": POLICIES["P0"]})
	for world in ["basis", "gesund"]:
		for p in ["P1", "P2", "P3", "P4", "P5", "P6", "P7"]:
			var s := G.variant(base, world)
			if p == "P7":
				s["actors"]["spieler"]["interests"] = P7_INTERESTS.duplicate()
			runs.append({"id": "R3-%s-%s" % [world, p], "reihe": "R3", "faktor": "Spieler " + p, "scn": s, "policy": POLICIES[p]})
	for v in ["gesund", "kurz_vor_bruch", "kein_budget", "keine_haftung", "ohne_baumschutz"]:
		for p in ["P0", "P4"]:
			runs.append({"id": "R4-%s-%s" % [v, p], "reihe": "R4", "faktor": v, "scn": G.variant(base, v), "policy": POLICIES[p]})
	for v in ["brehm_nicht_im_hof", "kein_dienstweg_brehm_albers", "kein_vermerk"]:
		for p in ["P0", "P4"]:
			runs.append({"id": "R5-%s-%s" % [v, p], "reihe": "R5", "faktor": v, "scn": G.variant(base, v), "policy": POLICIES[p]})
	for a in ["brehm", "albers", "hanke", "okafor"]:
		for k in base["actors"][a]["interests"]:
			for f in [0.0, 2.0]:
				var s2 := base.duplicate(true)
				s2["actors"][a]["interests"][k] = float(base["actors"][a]["interests"][k]) * f
				runs.append({"id": "R6-%s-%s-x%d" % [a, k, int(f)], "reihe": "R6", "faktor": "%s %s ×%d" % [a, k, int(f)], "scn": s2, "policy": POLICIES["P0"]})
	# R7: Gegenbeispielsuche. Jede einzelne Spielerhandlung in Takt 1, 2 oder 3; Hofhandlungen nach hof_gehen in Takt 1.
	for world in ["basis", "gesund"]:
		var s3 := G.variant(base, world)
		var ticks := [1] if world == "gesund" else [1, 2, 3]
		for t in ticks:
			for label in _labels_at(s3, {}, t):
				runs.append({"id": "R7-%s-T%d-%s" % [world, t, label], "reihe": "R7", "faktor": "einzelne Handlung", "scn": s3, "policy": {str(t): label}})
			if world == "basis" and t > 1:
				for label in _labels_at(s3, {"1": "hof_gehen"}, t):
					if label == "hof_gehen":
						continue
					runs.append({"id": "R7-%s-hof-T%d-%s" % [world, t, label], "reihe": "R7", "faktor": "hof_gehen + einzelne Handlung", "scn": s3, "policy": {"1": "hof_gehen", str(t): label}})
	# R8: Entscheidungslogik ohne Vorausschau auf andere (Tiefe 0 für alle).
	for p in ["P0", "P4"]:
		var s4 := base.duplicate(true)
		s4["options"]["depth"] = 0
		runs.append({"id": "R8-tiefe0-%s" % p, "reihe": "R8", "faktor": "Tiefe 0", "scn": s4, "policy": POLICIES[p]})
	return runs


## Handlungen, die dem Spieler in Takt t zur Wahl stehen, wenn er bis dahin der Strategie prefix folgt.
static func _labels_at(scn: Dictionary, prefix: Dictionary, t: int) -> Array:
	var run := V.start(scn, str(scn["player"]))
	while not bool(run["over"]) and int(run["S"]["tick"]) < t:
		V.act(run, str(prefix.get(str(int(run["S"]["tick"])), G.PASS)))
	if bool(run["over"]):
		return []
	return V.option_labels(run)


# ------------------------------------------------------------ Ausführung und Kennzahlen

static func execute(r: Dictionary) -> Dictionary:
	var scn: Dictionary = r["scn"]
	var t0 := Time.get_ticks_msec()
	var run := V.play(scn, str(scn["player"]), r["policy"])
	var ms := Time.get_ticks_msec() - t0
	var S: Dictionary = run["S"]
	var out := V.outcome(scn, S)
	var npc := []
	var mine := []
	var ties := 0
	for e in S["log"]:
		var who := str(e["actor"])
		if str(e["kind"]) == "action":
			if who == str(scn["player"]):
				mine.append("T%d %s" % [int(e["tick"]), e["decision"]["chosen"]])
			else:
				npc.append("T%d %s: %s" % [int(e["tick"]), who, e["decision"]["chosen"]])
		# Korrektur K1 (nach dem Einfrieren, vor jedem Ergebnis): Spielerentscheidungen über die Kennung ausschließen.
		# Vorher über "by_player"; das fehlt beim Abwarten des Spielers, weil der Kern den Datensatz neu baut (Laufzeitfehler).
		if e.has("decision") and who != str(scn["player"]):
			var best := float(e["decision"]["u"])
			var n := 0
			for o in e["decision"]["options"]:
				if absf(float(o["u"]) - best) < 0.000001:
					n += 1
			if n > 1:
				ties += 1
	return {
		"id": r["id"], "reihe": r["reihe"], "faktor": r["faktor"], "policy": r["policy"], "ms": ms,
		"ausgang": out, "klasse": klasse(out), "fingerabdruck": G.fingerprint(S).substr(0, 16),
		"ereignisse": (S["log"] as Array).size(), "takte": int(S["tick"]), "npc_handlungen": npc, "spieler_handlungen": mine,
		"nicht_moeglich": run["unavailable"], "gleichstand_entscheidungen": ties,
		"stillstand": npc.is_empty(), "fehler": S["errors"], "kausalfehler": G.causality_errors(S),
		"nachgespielt": _replay_ok(S), "agency": agency(S, str(scn["player"])), "_S": S,
	}


## Qualitative Klasse: Baum, Verletzte, Sperre, Gutachten, Haftung. Zeitpunkte zählen nicht.
static func klasse(o: Dictionary) -> String:
	var parts := [str(o["baum"])]
	parts.append("verletzt" if bool(o["verletzt"]) else "unverletzt")
	parts.append("gesperrt" if bool(o["jemals_gesperrt"]) else "nie gesperrt")
	if bool(o["gesperrt_am_ende"]):
		parts.append("Sperre bleibt")
	if bool(o["band_am_ende"]):
		parts.append("Band bleibt")
	if bool(o["gutachten"]):
		parts.append("Gutachten")
	if bool(o["haftung"]):
		parts.append("Haftung")
	if bool(o["widerlegt"]):
		parts.append("Behauptung widerlegt")
	return " · ".join(parts)


static func _replay_ok(S: Dictionary) -> bool:
	var rp := G.replay(S)
	var fv := G.final_view(S)
	for k in ["world", "public", "beliefs"]:
		if JSON.stringify(rp[k], "", true) != JSON.stringify(fv[k], "", true):
			return false
	return true


## Liegt eine Spielerhandlung unter den Ursachen eines ausgangsbestimmenden Ereignisses? Wie viel dieser Kette hat der Spieler gesehen?
static func agency(S: Dictionary, player: String) -> Dictionary:
	var by_id := {}
	for e in S["log"]:
		by_id[e["id"]] = e
	var reached := false
	var chain := {}
	for e in S["log"]:
		if not OUTCOME_RULES.has(str(e["rule"])) or str(e["kind"]) == "failed":
			continue
		var queue: Array = [e["id"]]
		while not queue.is_empty():
			var id: String = queue.pop_front()
			if chain.has(id) or not by_id.has(id):
				continue
			chain[id] = true
			var x: Dictionary = by_id[id]
			if str(x["actor"]) == player and str(x["kind"]) == "action":
				reached = true
			for c in x["causes"]:
				queue.append(c)
	var seen: Array = S["seen"].get(player, [])
	var visible := 0
	for id in chain:
		if seen.has(id):
			visible += 1
	return {"spieler_in_kette": reached, "kette": chain.size(), "davon_gesehen": visible}


static func print_protocol(S: Dictionary) -> void:
	for e in S["log"]:
		print("  ", G.describe(e))
		# Korrektur K1 (nach dem Einfrieren, vor jedem Ergebnis): Spielerentscheidungen über die Kennung ausschließen.
		# Vorher über "by_player"; das fehlt beim Abwarten des Spielers, weil der Kern den Datensatz neu baut (Laufzeitfehler).
		if e.has("decision") and who != str(scn["player"]):
			print("      Optionen: ", e["decision"]["options"])
