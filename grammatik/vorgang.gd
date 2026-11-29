# PURPOSE: Treiber für einen spielbaren Vorgang auf dem unveränderten Grammatik-Kern: dieselbe Rundenfolge wie Grammatik.run,
# PURPOSE: aber ein Akteur (der Spieler) wählt von außen, per Oberfläche oder per festgelegter Strategie.
# ARCHITECTURE: grammatik (Versuch 02, docs/grammatik-experiment-02-plan.md). Ändert den Kern nicht und nutzt nur dessen Funktionen.
# DEPENDENCIES: Grammatik
# PIPELINE: runtime (Versuch), test, untersuchung
# LAST_VALIDATED: 2026-11-29
class_name GrammatikVorgang
extends RefCounted

const G := preload("res://grammatik/kern.gd")
## Strategie-Eintrag: Der Kern wählt für den Spieler nach dessen Interessen (Spieler als Akteur).
const AUTO := "*"


## Beginnt einen Lauf. player: Kennung des Spielers in scn["order"].
static func start(scn: Dictionary, player: String) -> Dictionary:
	var S := G.new_state(scn)
	S["initial"] = {"world": (S["world"] as Dictionary).duplicate(true), "beliefs": (S["beliefs"] as Dictionary).duplicate(true)}
	var ctx := {"reads": {}, "missing": ""}
	G.settle(scn, S, ctx)
	var run := {"scn": scn, "S": S, "player": player, "over": false, "tick_start": 0, "unavailable": []}
	_begin_tick(run)
	return run


static func _order(run: Dictionary) -> Array:
	return run["scn"].get("order", (run["scn"]["actors"] as Dictionary).keys())


## Was der Spieler jetzt tun kann: dieselbe Funktion, mit der der Kern die Möglichkeiten der anderen bestimmt, im Weltbild des Spielers.
static func options(run: Dictionary) -> Array:
	var scn: Dictionary = run["scn"]
	var S: Dictionary = run["S"]
	return G.candidates(scn, G.model(scn, S, run["player"]), run["player"])


static func option_labels(run: Dictionary) -> Array:
	var out := []
	for c in options(run):
		out.append(c["label"])
	return out


static func _begin_tick(run: Dictionary) -> void:
	var S: Dictionary = run["S"]
	if bool(run["over"]):
		return
	S["tick"] = int(S["tick"]) + 1
	run["tick_start"] = (S["log"] as Array).size()
	# Wer in der Reihenfolge vor dem Spieler steht, handelt zuerst.
	for i in _order(run):
		if i == run["player"]:
			break
		_npc(run, i)


static func _npc(run: Dictionary, i: String) -> void:
	var scn: Dictionary = run["scn"]
	var S: Dictionary = run["S"]
	if not (S["world"] as Dictionary).has(G.ekey(i)):
		return
	var ctx := {"reads": {}, "missing": ""}
	var c := G.choose(scn, S, i)
	if c.has("rule"):
		var decision := {"chosen": c["label"], "u": snappedf(float(c["u"]), 0.0001), "options": c["options"], "grounds": c["grounds"], "grounds_ev": c["grounds_ev"]}
		G.fire(scn, S, c["rule"], c["bind"], i, "action", ctx, decision)
		G.settle(scn, S, ctx)
	elif (c["options"] as Array).size() > 1:
		G._log_pass(scn, S, i, c)


## Der Spieler handelt (label aus options(), G.PASS für Abwarten oder AUTO), dann die übrigen Akteure, dann das Ende des Takts.
## Gibt false zurück, wenn die Handlung nicht zur Wahl stand (dann gilt Abwarten, und das wird vermerkt).
static func act(run: Dictionary, label: String) -> bool:
	if bool(run["over"]):
		return false
	var scn: Dictionary = run["scn"]
	var S: Dictionary = run["S"]
	var player: String = run["player"]
	var ok := true
	var opts := options(run)
	var labels := [G.PASS]
	for c in opts:
		labels.append(c["label"])
	var listed := []
	for l in labels:
		listed.append({"label": l})
	if label == AUTO:
		_npc(run, player)
	else:
		var chosen := {}
		for c in opts:
			if c["label"] == label:
				chosen = c
		if label != G.PASS and chosen.is_empty():
			ok = false
			(run["unavailable"] as Array).append({"tick": int(S["tick"]), "label": label})
		var decision := {"chosen": label if ok else G.PASS, "u": 0.0, "options": listed, "grounds": {}, "grounds_ev": [], "by_player": true}
		if ok and not chosen.is_empty():
			var ctx := {"reads": {}, "missing": ""}
			G.fire(scn, S, chosen["rule"], chosen["bind"], player, "action", ctx, decision)
			G.settle(scn, S, ctx)
		elif labels.size() > 1:
			G._log_pass(scn, S, player, decision)
	var after := false
	for i in _order(run):
		if after:
			_npc(run, i)
		if i == player:
			after = true
	var ctx2 := {"reads": {}, "missing": ""}
	G.tick_end(scn, S, ctx2)
	_check_end(run)
	_begin_tick(run)
	return ok


## Natürliches Ende wie im Kern: letzter Takt erreicht, oder ein Takt ohne jede Handlung und ohne Ereignis der Welt.
static func _check_end(run: Dictionary) -> void:
	var scn: Dictionary = run["scn"]
	var S: Dictionary = run["S"]
	var acted := false
	for e in (S["log"] as Array).slice(int(run["tick_start"])):
		if str(e["kind"]) != "pass":
			acted = true
	var quiet_stop := bool(scn.get("options", {}).get("stop_when_quiet", true))
	if int(S["tick"]) >= int(scn.get("ticks", 5)) or (quiet_stop and not acted):
		run["over"] = true


## Spielt eine feste Strategie: {Takt: Handlung}. Fehlende Takte heißen Abwarten. "*" je Takt: der Kern wählt für den Spieler.
static func play(scn: Dictionary, player: String, policy: Dictionary) -> Dictionary:
	var run := start(scn, player)
	while not bool(run["over"]):
		var t := int(run["S"]["tick"])
		act(run, str(policy.get(str(t), policy.get(t, policy.get("alle", G.PASS)))))
	return run


## Werte der vorab festgelegten Ergebnisgrößen (scn["outcome"]) im Endzustand.
static func outcome(scn: Dictionary, S: Dictionary) -> Dictionary:
	var out := {}
	for k in scn.get("outcome", {}):
		out[k] = G.ev(scn, S, scn["outcome"][k], {}, {"reads": {}, "missing": ""})
	return out


## Was der Spieler über einen Schlüssel glaubt (Verteilung) oder null.
static func belief(run: Dictionary, key: String) -> Variant:
	var b: Variant = (run["S"]["beliefs"].get(run["player"], {}) as Dictionary).get(key, null)
	return b["d"] if b != null else null


## Ereignisse, die der Spieler gesehen hat, in Reihenfolge.
static func seen_events(run: Dictionary) -> Array:
	var ids: Array = run["S"]["seen"].get(run["player"], [])
	var out := []
	for e in run["S"]["log"]:
		if ids.has(e["id"]):
			out.append(e)
	return out
