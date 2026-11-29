# PURPOSE: Experimenteller Kern der Grammatik politischer Wechselwirkungen: Grundoperation, Akteursmodell, Nachvollziehbarkeit,
# PURPOSE: und die vorab festgelegten Prüfungen aller Szenarien in grammatik/szenarien/ (alle mit demselben Kern).
# ARCHITECTURE: test
# DEPENDENCIES: Grammatik
# PIPELINE: test
# LAST_VALIDATED: 2026-11-29
extends GutTest

const G := preload("res://grammatik/kern.gd")
const DIR := "res://grammatik/szenarien/"


func _scenarios() -> Array:
	var out := []
	var names := Array(DirAccess.get_files_at(DIR))
	names.sort()
	for f in names:
		if str(f).ends_with(".json"):
			out.append(G.load_scenario(DIR + f))
	return out


func _canon(v: Variant) -> String:
	return JSON.stringify(v, "", true)


## Zeuge mit einer Aussage über eine Tatsache, die ihm schadet. Keine Eigenschaft „ehrlich“ oder „lügt“.
func _zeuge(pruefer: bool, vorgeladen: bool) -> Dictionary:
	return {
		"id": "zeuge", "ticks": 2, "options": {"depth": 0},
		"entities": {"zeuge": {"type": "person", "attrs": {"ansehen": 0}}, "sache": {"type": "sache", "attrs": {"belastend": true}},
			"lage": {"type": "lage", "attrs": {"pruefer": pruefer, "vorgeladen": vorgeladen}}},
		"common": ["lage.pruefer", "lage.vorgeladen"],
		"beliefs": {"zeuge": {"sache.belastend": true}},
		"actors": {"zeuge": {"interests": {"pub:sache.belastend": -3, "zeuge.ansehen": 1}}},
		"rules": [
			{"id": "aussage", "by": "?a", "match": [["is", "?a", "person"], ["in", "?v", [true, false]]],
				"when": ["==", ["pub", "sache", "belastend"], null], "do": [{"publish": ["sache", "belastend"], "value": "?v"}]},
			{"id": "pruefung", "credibility": 1.0,
				"when": ["and", ["get", "lage", "pruefer"], ["!=", ["pub", "sache", "belastend"], null], ["!=", ["pub", "sache", "belastend"], ["get", "sache", "belastend"]]],
				"do": [{"publish": ["sache", "belastend"], "value": ["get", "sache", "belastend"]}]},
			{"id": "glaubwuerdigkeit", "match": [["is", "?p", "person"]], "when": [">", ["refuted", "?p"], 0], "do": [{"add": ["?p", "ansehen"], "by": -5}]},
			{"id": "missachtung", "every": "tick", "match": [["is", "?p", "person"]],
				"when": ["and", ["get", "lage", "vorgeladen"], ["==", ["pub", "sache", "belastend"], null]], "do": [{"add": ["?p", "ansehen"], "by": -4}]},
		],
	}


func _said(S: Dictionary) -> String:
	for e in S["log"]:
		if str(e["rule"]) == "aussage":
			return "wahr" if bool(e["bind"]["?v"]) else "falsch"
	return "schweigt"


func test_honesty_is_not_a_trait_but_follows_from_conditions() -> void:
	assert_eq(_said(G.run(_zeuge(false, true))), "falsch", "vorgeladen, niemand prüft: Falschaussage")
	assert_eq(_said(G.run(_zeuge(true, true))), "wahr", "vorgeladen, Prüfung droht: Wahrheit")
	assert_eq(_said(G.run(_zeuge(true, false))), "schweigt", "nicht vorgeladen, Prüfung droht: Schweigen")
	var S := G.run(_zeuge(false, true))
	assert_eq(S["public"]["sache.belastend"]["v"], false, "der öffentliche Bestand enthält die Falschaussage")
	assert_eq(S["world"]["sache.belastend"], true, "die Welt bleibt, wie sie ist")


func _anlage(prior: Variant, voi: bool) -> Dictionary:
	return {
		"id": "anlage", "ticks": 3, "options": {"depth": 0, "voi": voi},
		"entities": {"anleger": {"type": "person", "attrs": {"gewinn": 0, "geprueft": false}}, "projekt": {"type": "sache", "attrs": {"gut": true, "investiert": false}}},
		"common": ["projekt.investiert"],
		"beliefs": {"anleger": {"projekt.gut": prior}},
		"actors": {"anleger": {"interests": {"anleger.gewinn": 1}}},
		"rules": [
			{"id": "investieren", "by": "?a", "match": [["is", "?a", "person"]], "when": ["not", ["get", "projekt", "investiert"]],
				"do": [{"set": ["projekt", "investiert"], "to": true}, {"add": ["?a", "gewinn"], "by": ["if", ["get", "projekt", "gut"], 10, -15]}]},
			{"id": "pruefen", "by": "?a", "cost": 1, "match": [["is", "?a", "person"]], "when": ["and", ["not", ["get", "?a", "geprueft"]], ["not", ["get", "projekt", "investiert"]]],
				"do": [{"learn": ["projekt", "gut"]}, {"set": ["?a", "geprueft"], "to": true}]},
		],
	}


func _rules_of(S: Dictionary) -> Array:
	var out := []
	for e in S["log"]:
		if str(e["kind"]) == "action":
			out.append(str(e["rule"]))
	return out


func test_information_gathering_needs_the_value_of_information() -> void:
	var unsure := [[true, 0.5], [false, 0.5]]
	assert_eq(_rules_of(G.run(_anlage(unsure, true))), ["pruefen", "investieren"], "unsicher: erst prüfen, dann investieren")
	assert_eq(_rules_of(G.run(_anlage(unsure, false))), [], "Gegenbeweis: ohne Informationswert wird nie geprüft und nie investiert")
	assert_eq(_rules_of(G.run(_anlage(true, true))), ["investieren"], "sicher: Prüfen lohnt nicht")
	var bad := _anlage(unsure, true)
	bad["entities"]["projekt"]["attrs"]["gut"] = false
	assert_eq(_rules_of(G.run(bad)), ["pruefen"], "Prüfung zeigt ein schlechtes Projekt: kein Geld")


func test_choice_uses_beliefs_not_the_world() -> void:
	var scn := _anlage(false, true)
	assert_eq(_rules_of(G.run(scn)), [], "glaubt das Projekt schlecht, obwohl es gut ist: investiert nicht")


func _reactions() -> Dictionary:
	return {
		"id": "reaktionen", "ticks": 3, "options": {"stop_when_quiet": false},
		"entities": {"kasse": {"type": "konto", "attrs": {"geld": 10}}, "ziel": {"type": "konto", "attrs": {"geld": 0}}, "amt": {"type": "stelle", "attrs": {"offen": true}}},
		"actors": {},
		"rules": [
			{"id": "auszahlung", "when": ["get", "amt", "offen"], "do": [{"move": ["kasse", "ziel", "geld"], "amount": 15}]},
			{"id": "gruendung", "when": [">=", ["get", "ziel", "geld"], 10], "do": [{"spawn": "verein", "type": "verein", "attrs": {"mitglieder": 3}}, {"link": ["traeger", "ziel", "verein"]}]},
			{"id": "aufloesung", "when": ["exists", "verein"], "do": [{"remove": "verein"}, {"unlink": ["traeger", "ziel", "verein"]}, {"set": ["amt", "offen"], "to": false}]},
		],
	}


func test_derived_operations_reduce_to_assignment() -> void:
	var S := G.run(_reactions())
	assert_eq(float(S["world"]["kasse.geld"]) + float(S["world"]["ziel.geld"]), 10.0, "Übertragung erhält die Summe (und nimmt nicht mehr, als da ist)")
	assert_false((S["world"] as Dictionary).has("@verein"), "entfernte Entität ist weg")
	assert_false((S["world"] as Dictionary).has("verein.mitglieder"), "mit ihren Eigenschaften")
	assert_false((S["world"] as Dictionary).has("traeger(ziel,verein)"), "und ihren Beziehungen")
	assert_eq(G._happened(S, "gruendung", ""), 1, "Reaktion feuert einmal, solange die Bedingung gilt (keine Ereignisvermehrung)")
	var layers := {}
	for e in S["log"]:
		for c in e["changes"]:
			layers[str(c["layer"]).get_slice(":", 0)] = true
	assert_eq(layers.keys(), ["world"], "alle Änderungen sind Zuweisungen in einer Schicht")


func test_every_scenario_is_well_formed() -> void:
	var scns := _scenarios()
	assert_gt(scns.size(), 1, "mehrere Szenarien")
	for scn in scns:
		assert_eq(G.scenario_errors(scn), [], "Form: %s" % scn.get("id", "?"))
		assert_true(bool(scn["mechanism"].get("defined_before_simulation", false)), "Mechanismus vorab festgelegt: %s" % scn["id"])
		assert_false((scn.get("sources", []) as Array).is_empty(), "Quellen genannt: %s" % scn["id"])
		for src in scn["sources"]:
			assert_true(str(src.get("url", "")).begins_with("https://"), "Quelle mit Adresse: %s" % src.get("ref", ""))


func test_every_registered_check_behaves_as_documented() -> void:
	for scn in _scenarios():
		for c in G.checks(scn):
			assert_true(c["ok"], "%s [%s] %s" % [scn["id"], c["variant"], c["text"]])


func test_runs_are_reproducible_replayable_and_causal() -> void:
	for scn in _scenarios():
		for name in ["basis"] + (scn.get("variants", {}) as Dictionary).keys():
			var v := G.variant(scn, name)
			var a := G.run(v)
			var b := G.run(v)
			var tag := "%s/%s" % [scn["id"], name]
			assert_eq(G.fingerprint(a), G.fingerprint(b), "gleicher Lauf: " + tag)
			var rp := G.replay(a)
			var fv := G.final_view(a)
			assert_eq(_canon(rp["world"]), _canon(fv["world"]), "Welt aus dem Protokoll nachgespielt: " + tag)
			assert_eq(_canon(rp["public"]), _canon(fv["public"]), "öffentlicher Bestand nachgespielt: " + tag)
			assert_eq(_canon(rp["beliefs"]), _canon(fv["beliefs"]), "Überzeugungen nachgespielt: " + tag)
			assert_eq(G.causality_errors(a), [], "Ursachen früher und bekannt: " + tag)
			assert_eq(a["errors"], [], "Welt kommt zur Ruhe: " + tag)


func test_every_change_after_an_action_traces_back_to_a_choice_or_the_start() -> void:
	var S := G.run_variant(G.load_scenario(DIR + "watergate_1972.json"), "basis")
	for e in S["log"]:
		if str(e["kind"]) == "reaction" or str(e["kind"]) == "tick":
			assert_false((e["causes"] as Array).is_empty() and int(e["tick"]) > 0, "%s %s hat eine Ursache" % [e["id"], e["rule"]])
		if str(e["kind"]) == "action":
			assert_true(e.has("decision"), "Handlung mit Entscheidung: %s" % e["id"])
			assert_gt((e["decision"]["options"] as Array).size(), 1, "Alternativen protokolliert: %s" % e["id"])


func test_withholding_is_a_logged_decision() -> void:
	var S := G.run_variant(G.load_scenario(DIR + "watergate_1972.json"), "basis")
	var found := false
	for e in S["log"]:
		if str(e["kind"]) == "pass" and str(e["actor"]) == "nixon" and int(e["tick"]) == 1:
			var labels := []
			for o in e["decision"]["options"]:
				labels.append(o["label"])
			assert_has(labels, "offenlegen", "Offenlegen stand zur Wahl")
			assert_has(labels, "dementi", "Dementi stand zur Wahl")
			found = true
	assert_true(found, "Zurückhalten in Takt 1 ist als Entscheidung protokolliert")


func test_unpredictable_before_explainable_after() -> void:
	var scn := G.load_scenario(DIR + "watergate_1972.json")
	var guilty := G.run_variant(scn, "basis")
	var innocent := G.run_variant(scn, "nicht_beteiligt")
	# Vorher: Senator C weiß in beiden Welten dasselbe.
	assert_eq(_canon(guilty["initial"]["beliefs"]["senator_c"]), _canon(innocent["initial"]["beliefs"]["senator_c"]), "gleiches Anfangswissen")
	assert_ne(guilty["world"]["nixon.im_amt"], innocent["world"]["nixon.im_amt"], "verschiedener Ausgang")
	# Nachher: Systemsicht vollständig, Sicht des Senators mit Lücken.
	var last: Dictionary = guilty["log"][-1]
	var full := G.explain(guilty, last["id"])
	var own := G.explain(guilty, last["id"], "senator_c")
	assert_eq(full["hidden"], 0, "Systemsicht ohne Lücke")
	assert_gt(own["hidden"], 0, "der vertrauliche Hinweis bleibt dem Senator verborgen")
	assert_gt(full["total"], 3, "Kette reicht zurück bis zum Hinweis")
	var ids := []
	for e in guilty["log"]:
		if str(e["rule"]) == "hinweis":
			ids.append(e["id"])
	assert_false(guilty["seen"]["senator_c"].has(ids[0]), "Hinweis nicht gesehen")
	assert_true(guilty["seen"]["zeitung"].has(ids[0]), "die Zeitung hat ihn gesehen")


func test_same_kernel_different_conditions_different_outcomes() -> void:
	var kuba := G.load_scenario(DIR + "kuba_1962.json")
	var basis := G.run_variant(kuba, "basis")
	var brink := G.run_variant(kuba, "kein_geheimkanal_fehleinschaetzung")
	var none := G.run_variant(kuba, "keine_raketen")
	assert_false(basis["world"]["lage.krieg"], "Einigung, kein Konflikt")
	assert_true(brink["world"]["lage.krieg"], "Konflikt entsteht")
	assert_eq((none["log"] as Array).size(), 0, "Konflikt entsteht gar nicht erst")
