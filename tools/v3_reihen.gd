# PURPOSE: Versuch 03 (docs/grammatik-experiment-03-plan.md): führt die Reihen R0 bis R7 aus, wertet die vorab festgelegten Kriterien aus
# PURPOSE: und schreibt grammatik/v3/ergebnisse.json. Referenzkern = grammatik/kern.gd, Versuchskern = grammatik/v3/kern3.gd (zur Laufzeit geladen).
# ARCHITECTURE: tools
# DEPENDENCIES: Grammatik (Referenz), Grammatik3 (Versuch), tools/hof02_reihen.gd (Klassen)
# PIPELINE: untersuchung
# LAST_VALIDATED: 2026-11-29
extends SceneTree

# Aufruf: godot --headless --path . --script res://tools/v3_reihen.gd -- [--reihe=R0] [--schreiben]

const K0 := preload("res://grammatik/kern.gd")
const H2 := preload("res://tools/hof02_reihen.gd")
const DIR := "res://grammatik/v3/faelle/"
const OUT := "res://grammatik/v3/ergebnisse.json"
const HOF := "res://grammatik/vorgaenge/hof02_linde.json"
const MAX_MS := 300000
const SCHALTER := {
	"aus": {}, "X1k2": {"x_horizont": 2}, "X1k3": {"x_horizont": 3}, "X2": {"x_inferenz": true}, "X3": {"x_integration": true},
	"X2X3": {"x_inferenz": true, "x_integration": true}, "X1X2X3": {"x_horizont": 2, "x_inferenz": true, "x_integration": true},
}

var K3: GDScript
var results := []
var aborted := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var only := ""
	for a in args:
		if a.begins_with("--reihe="):
			only = a.substr(8)
	if ResourceLoader.exists("res://grammatik/v3/kern3.gd"):
		K3 = load("res://grammatik/v3/kern3.gd")
	for r in ["R0", "R1", "R2", "R3", "R4", "R5", "R6"]:
		if only != "" and only != r:
			continue
		if r != "R0" and K3 == null:
			print("%s übersprungen: kern3 fehlt" % r)
			continue
		call("_" + r.to_lower())
	var crit := criteria()
	for c in crit:
		print("%-8s %-60s %s" % [c["kriterium"], c["text"], "ERFÜLLT" if c["erfuellt"] else "NICHT ERFÜLLT"])
	if args.has("--schreiben") and only == "":
		var f := FileAccess.open(OUT, FileAccess.WRITE)
		f.store_string(JSON.stringify({"kern_sha256": FileAccess.get_sha256("res://grammatik/kern.gd"),
			"kern3_sha256": FileAccess.get_sha256("res://grammatik/v3/kern3.gd") if K3 != null else "",
			"abbrueche": aborted, "kriterien": crit, "laeufe": results}, " ", false))
		print("geschrieben: ", OUT)
	quit(0)


# ------------------------------------------------------------ Ausführung

func _case(name: String) -> Dictionary:
	return K0.load_scenario(DIR + name + ".json")


## Ein Lauf: Szenario-Variante mit Schaltern auf Kern K. Kennzahlen: Handlungen, Endüberzeugung von c bzw. Beobachterin, Weltwerte.
func _run(reihe: String, K: GDScript, fall: String, variante: String, schalter: String, extra: Dictionary = {}) -> Dictionary:
	if aborted.has(reihe):
		return {}
	var scn: Dictionary = K0.variant(_case(fall), variante)
	for k in SCHALTER[schalter]:
		scn["options"][k] = SCHALTER[schalter][k]
	for k in extra:
		scn["options"][k] = extra[k]
	var t0 := Time.get_ticks_msec()
	var S: Dictionary = K.run(scn)
	var ms := Time.get_ticks_msec() - t0
	var acts := []
	for e in S["log"]:
		if str(e["kind"]) == "action":
			acts.append("T%d %s %s" % [int(e["tick"]), e["actor"], e["decision"]["chosen"]])
	var bel := {}
	for a in S["beliefs"]:
		for key in S["beliefs"][a]:
			var d: Array = S["beliefs"][a][key]["d"]
			if key == "sache.x" or key == "lage.angriff" or key == "recht.gilt":
				var p := 0.0
				for pair in d:
					if pair[0] is bool and pair[0]:
						p += float(pair[1])
				bel["%s:%s" % [a, key]] = snappedf(p, 0.000001)
	var res := {"reihe": reihe, "kern": "K0" if K == K0 else "K3", "fall": fall, "variante": variante, "schalter": schalter, "extra": extra, "ms": ms,
		"handlungen": acts, "p_wahr": bel, "welt": _pick(S["world"]), "fingerabdruck": K.fingerprint(S).substr(0, 16),
		"kausalfehler": K.causality_errors(S).size(), "fehler": S["errors"], "nachgespielt": _replay_ok(K, S),
		"ja_stimmen": K._happened(S, "ja", ""), "inferenzen": _count_kind(S, "inference")}
	results.append(res)
	print("%-3s %-3s %-14s %-18s %-7s %7d ms  %s %s" % [reihe, res["kern"], fall, variante, schalter, ms, acts, bel])
	if ms > MAX_MS:
		aborted[reihe] = "%s/%s/%s: %d ms" % [fall, variante, schalter, ms]
	return res


func _pick(w: Dictionary) -> Dictionary:
	var out := {}
	for k in ["vertrag.gebunden", "a.nutzen", "markt.massnahme", "gesetz.angenommen", "ausfuehrung.bestand", "gesetz.grenze", "gesetz.missbilligt"]:
		if w.has(k):
			out[k] = w[k]
	return out


func _count_kind(S: Dictionary, kind: String) -> int:
	var n := 0
	for e in S["log"]:
		if str(e["kind"]) == kind:
			n += 1
	return n


func _replay_ok(K: GDScript, S: Dictionary) -> bool:
	var rp: Dictionary = K.replay(S)
	var fv: Dictionary = K.final_view(S)
	for k in ["world", "public", "beliefs"]:
		if JSON.stringify(rp[k], "", true) != JSON.stringify(fv[k], "", true):
			return false
	return true


func _variants(fall: String) -> Array:
	return ["basis"] + (_case(fall).get("variants", {}) as Dictionary).keys()


# ------------------------------------------------------------ Reihen

func _r0() -> void:
	for fall in ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz", "f5_abstimmung", "f6_befugnis"]:
		for v in _variants(fall):
			_run("R0", K0, fall, v, "aus")


## Regression: kern3 mit allen Schaltern aus gegen die Referenz.
func _r1() -> void:
	var sets := []
	for f in DirAccess.get_files_at("res://grammatik/szenarien/"):
		if str(f).ends_with(".json"):
			sets.append("res://grammatik/szenarien/" + f)
	for f in DirAccess.get_files_at("res://grammatik/empirie/gegenbeispiele/"):
		if str(f).ends_with(".json"):
			sets.append("res://grammatik/empirie/gegenbeispiele/" + f)
	for f in DirAccess.get_files_at(DIR):
		if str(f).ends_with(".json"):
			sets.append(DIR + f)
	for path in sets:
		var base := K0.load_scenario(path)
		for v in ["basis"] + (base.get("variants", {}) as Dictionary).keys():
			var scn: Dictionary = K0.variant(base, v)
			var a: String = K0.fingerprint(K0.run(scn))
			var b: String = K3.fingerprint(K3.run(scn))
			results.append({"reihe": "R1", "fall": str(base["id"]), "variante": v, "gleich": a == b})
			if a != b:
				print("R1 ABWEICHUNG %s/%s" % [base["id"], v])
	for policy in [{}, {"1": "hof_gehen", "3": "vermerk(true)"}]:
		var hof := K0.load_scenario(HOF)
		hof["options"]["depth"] = 0
		var a2: String = K0.fingerprint(_play(K0, hof, policy)["S"])
		var b2: String = K3.fingerprint(_play(K3, hof, policy)["S"])
		results.append({"reihe": "R1", "fall": "hof02_tiefe0", "variante": JSON.stringify(policy), "gleich": a2 == b2})
	var same := 0
	var total := 0
	for r in results:
		if r["reihe"] == "R1":
			total += 1
			same += 1 if r["gleich"] else 0
	print("R1 Regression: %d von %d gleich" % [same, total])


func _cases_x(reihe: String, schalter: Array, faelle: Array) -> void:
	for s in schalter:
		for fall in faelle:
			for v in _variants(fall):
				if fall == "f5_abstimmung" or v in ["bedingt", "offenlegung", "einmal_flag"]:
					continue
				_run(reihe, K3, fall, v, s)
		_hof(reihe, s)


func _r2() -> void:
	_cases_x("R2", ["X1k2", "X1k3"], ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz", "f6_befugnis"])


func _r3() -> void:
	_cases_x("R3", ["X2"], ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz", "f6_befugnis"])


func _r4() -> void:
	_cases_x("R4", ["X3"], ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz", "f6_befugnis"])


func _r5() -> void:
	_cases_x("R5", ["X2X3"], ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz"])


func _r6() -> void:
	_cases_x("R6", ["X1X2X3"], ["f1_abwarten", "f2_signal", "f3_herkunft", "f4_evidenz"])


# ------------------------------------------------------------ F7: HOF-02 bei Tiefe 0 mit Treiber für beliebigen Kern

func _hof(reihe: String, schalter: String) -> void:
	if schalter == "X1k3" or aborted.has(reihe):
		return
	var hof := K0.load_scenario(HOF)
	hof["options"]["depth"] = 0
	for k in SCHALTER[schalter]:
		hof["options"][k] = SCHALTER[schalter][k]
	for world in ["basis", "gesund"]:
		var s: Dictionary = K0.variant(hof, world)
		var policies := [{}]
		for t in [1, 2, 3]:
			for l in _labels_at(s, {}, t):
				policies.append({str(t): l})
			if t > 1:
				for l in _labels_at(s, {"1": "hof_gehen"}, t):
					if l != "hof_gehen":
						policies.append({"1": "hof_gehen", str(t): l})
		var passive := ""
		for p in policies:
			var t0 := Time.get_ticks_msec()
			var run := _play(K3, s, p)
			var ms := Time.get_ticks_msec() - t0
			var S: Dictionary = run["S"]
			var kl: String = H2.klasse(_outcome(s, S))
			if p.is_empty():
				passive = kl
			results.append({"reihe": reihe, "kern": "K3", "fall": "f7_hof02", "variante": world, "schalter": schalter, "policy": p, "ms": ms,
				"klasse": kl, "abweichend": kl != passive, "kausalfehler": K3.causality_errors(S).size(), "nachgespielt": _replay_ok(K3, S),
				"inferenzen": _count_kind(S, "inference")})
			if ms > MAX_MS:
				aborted[reihe] = "f7/%s/%s: %d ms" % [world, schalter, ms]
				return
		var n := 0
		for r in results:
			if r["reihe"] == reihe and r["fall"] == "f7_hof02" and r["variante"] == world and r["schalter"] == schalter and r["abweichend"]:
				n += 1
		print("%-3s F7 %-7s %-7s Strategien: %d, abweichend vom Warten: %d (Warten: %s)" % [reihe, world, schalter, policies.size(), n, passive])


func _outcome(scn: Dictionary, S: Dictionary) -> Dictionary:
	var out := {}
	for k in scn.get("outcome", {}):
		out[k] = K3.ev(scn, S, scn["outcome"][k], {}, {"reads": {}, "missing": ""})
	return out


func _labels_at(scn: Dictionary, prefix: Dictionary, t: int) -> Array:
	var run := _start(K3, scn)
	while not bool(run["over"]) and int(run["S"]["tick"]) < t:
		_act(run, str(prefix.get(str(int(run["S"]["tick"])), K3.PASS)))
	if bool(run["over"]):
		return []
	var out := []
	for c in K3.candidates(scn, K3.model(scn, run["S"], "spieler"), "spieler"):
		out.append(c["label"])
	return out


## Treiber wie grammatik/vorgang.gd, aber für einen wählbaren Kern K (dort ist der Referenzkern fest eingebunden).
func _start(K: GDScript, scn: Dictionary) -> Dictionary:
	var S: Dictionary = K.new_state(scn)
	S["initial"] = {"world": (S["world"] as Dictionary).duplicate(true), "beliefs": (S["beliefs"] as Dictionary).duplicate(true)}
	K.settle(scn, S, {"reads": {}, "missing": ""})
	var run := {"K": K, "scn": scn, "S": S, "over": false, "tick_start": 0}
	_begin(run)
	return run


func _begin(run: Dictionary) -> void:
	if bool(run["over"]):
		return
	run["S"]["tick"] = int(run["S"]["tick"]) + 1
	run["tick_start"] = (run["S"]["log"] as Array).size()


func _npc(run: Dictionary, i: String) -> void:
	var K: GDScript = run["K"]
	var c: Dictionary = K.choose(run["scn"], run["S"], i)
	if c.has("rule"):
		var decision := {"chosen": c["label"], "u": snappedf(float(c["u"]), 0.0001), "options": c["options"], "grounds": c["grounds"], "grounds_ev": c["grounds_ev"]}
		K.fire(run["scn"], run["S"], c["rule"], c["bind"], i, "action", {"reads": {}, "missing": ""}, decision)
		K.settle(run["scn"], run["S"], {"reads": {}, "missing": ""})
	elif (c["options"] as Array).size() > 1:
		K._log_pass(run["scn"], run["S"], i, c)


func _act(run: Dictionary, label: String) -> void:
	var K: GDScript = run["K"]
	var scn: Dictionary = run["scn"]
	var S: Dictionary = run["S"]
	var chosen := {}
	for c in K.candidates(scn, K.model(scn, S, "spieler"), "spieler"):
		if c["label"] == label:
			chosen = c
	if not chosen.is_empty():
		K.fire(scn, S, chosen["rule"], chosen["bind"], "spieler", "action", {"reads": {}, "missing": ""},
			{"chosen": label, "u": 0.0, "options": [], "grounds": {}, "grounds_ev": [], "by_player": true})
		K.settle(scn, S, {"reads": {}, "missing": ""})
	for i in scn["order"]:
		if i != "spieler":
			_npc(run, i)
	K.tick_end(scn, S, {"reads": {}, "missing": ""})
	var acted := false
	for e in (S["log"] as Array).slice(int(run["tick_start"])):
		if str(e["kind"]) != "pass":
			acted = true
	if int(S["tick"]) >= int(scn.get("ticks", 5)) or not acted:
		run["over"] = true
	_begin(run)


func _play(K: GDScript, scn: Dictionary, policy: Dictionary) -> Dictionary:
	var run := _start(K, scn)
	while not bool(run["over"]):
		_act(run, str(policy.get(str(int(run["S"]["tick"])), K.PASS)))
	return run


# ------------------------------------------------------------ Kriterien (Plan, Abschnitt 6)

func _find(reihe: String, fall: String, v: String, s: String) -> Dictionary:
	for r in results:
		if r["reihe"] == reihe and r["fall"] == fall and r["variante"] == v and r.get("schalter", "") == s and not r.has("policy"):
			return r
	return {}


func _p(r: Dictionary, key: String) -> float:
	return float(r.get("p_wahr", {}).get(key, -1.0))


func criteria() -> Array:
	var out := []
	var r1 := results.filter(func(r): return r["reihe"] == "R1")
	if not r1.is_empty():
		out.append({"kriterium": "R1", "text": "kern3 (aus) gleich Referenz in allen F8-Läufen", "erfuellt": r1.all(func(r): return r["gleich"])})
	for pair in [["R2", "X1k2"], ["R2", "X1k3"], ["R6", "X1X2X3"]]:
		var a := _find(pair[0], "f1_abwarten", "basis", pair[1])
		var b := _find(pair[0], "f1_abwarten", "gilt", pair[1])
		if a.is_empty() or b.is_empty():
			continue
		var first_b := 99
		for h in b["handlungen"]:
			if str(h).contains("binden"):
				first_b = min(first_b, int(str(h).substr(1, str(h).find(" ") - 1)))
		var ok: bool = not str(a["handlungen"]).contains("binden") and first_b >= 4 and is_equal_approx(float(b["welt"].get("a.nutzen", 0)), 10.0)
		out.append({"kriterium": "X1/" + pair[1], "text": "F1: nie binden, wenn ungültig; nach Bekanntgabe binden, wenn gültig", "erfuellt": ok})
	for pair in [["R3", "X2"], ["R5", "X2X3"], ["R6", "X1X2X3"]]:
		var a2 := _find(pair[0], "f2_signal", "basis", pair[1])
		var u2 := _find(pair[0], "f2_signal", "uninformativ", pair[1])
		var h1 := _find(pair[0], "f3_herkunft", "basis", pair[1])
		var h2 := _find(pair[0], "f3_herkunft", "neutral", pair[1])
		if a2.is_empty():
			continue
		var ok2 := _p(a2, "c:sache.x") <= 0.3 + 0.000001 and absf(_p(u2, "c:sache.x") - 0.4) < 0.000001 and absf(_p(h1, "aufsicht:lage.angriff") - _p(h2, "aufsicht:lage.angriff")) < 0.000001
		out.append({"kriterium": "X2/" + pair[1], "text": "F2 Schluss ≥ 0,1 Richtung Handelnde; Kontrolle unverändert; F3 Herkunftsverlust bleibt", "erfuellt": ok2})
	for pair in [["R4", "X3"], ["R5", "X2X3"], ["R6", "X1X2X3"]]:
		var b4 := _find(pair[0], "f4_evidenz", "basis", pair[1])
		if b4.is_empty():
			continue
		var g := func(v): return _p(_find(pair[0], "f4_evidenz", v, pair[1]), "c:sache.x")
		var h1b := _find(pair[0], "f3_herkunft", "basis", pair[1])
		var h2b := _find(pair[0], "f3_herkunft", "neutral", pair[1])
		var ok3: bool = absf(g.call("basis") - g.call("umgekehrt")) <= 0.05 and absf(g.call("wiederholung") - g.call("einzeln")) < 0.000001 \
			and absf(g.call("revision") - g.call("einzeln_falsch")) < 0.000001 and g.call("unabhaengig") > g.call("einzeln") + 0.01 \
			and absf(_p(h1b, "aufsicht:lage.angriff") - _p(h2b, "aufsicht:lage.angriff")) < 0.000001
		out.append({"kriterium": "X3/" + pair[1], "text": "F4 Reihenfolge ≤ 0,05, Wiederholung = einzeln, Revision = letzte, unabhängig > einzeln; F3 bleibt", "erfuellt": ok3})
	var f6 := _find("R0", "f6_befugnis", "basis", "aus")
	if not f6.is_empty():
		var kauf := []
		for h in f6["handlungen"]:
			if str(h).contains("kaufen"):
				kauf.append(int(str(h).substr(1, str(h).find(" ") - 1)))
		var ok6: bool = int(f6["welt"].get("ausfuehrung.bestand", 0)) == 4 and bool(f6["welt"].get("gesetz.missbilligt", false)) and kauf.all(func(t): return t <= 3)
		out.append({"kriterium": "H-D", "text": "F6 auf Referenz: bis 2, nach Stufe bis 4, nach Widerruf kein Kauf", "erfuellt": ok6})
	var pos := _find("R0", "f5_abstimmung", "positionen", "aus")
	if not pos.is_empty():
		out.append({"kriterium": "H-P", "text": "F5 positionen auf Referenz erzeugt Ja-Stimmen", "erfuellt": int(pos["ja_stimmen"]) > 0})
		var deep := false
		for v in ["tiefe2", "tiefe3", "tiefe4"]:
			var r := _find("R0", "f5_abstimmung", v, "aus")
			if not r.is_empty() and int(r["ja_stimmen"]) > 0:
				deep = true
		out.append({"kriterium": "H-P/S", "text": "F5 Tiefe 2–4 erzeugt Ja-Stimmen (sonst strukturell)", "erfuellt": deep})
	var bad := results.filter(func(r): return r.has("kausalfehler") and (int(r["kausalfehler"]) > 0 or not r["nachgespielt"]))
	out.append({"kriterium": "R7", "text": "alle Läufe kausal und nachspielbar", "erfuellt": bad.is_empty()})
	return out
