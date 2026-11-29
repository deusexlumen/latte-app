# PURPOSE: Führt ein Szenario der Grammatik aus und druckt Protokoll, Entscheidungen, Erklärungen und die vorab festgelegten Prüfungen.
# ARCHITECTURE: tools
# DEPENDENCIES: Grammatik
# PIPELINE: untersuchung (docs/grammatik-experiment-2026-11.md)
# LAST_VALIDATED: 2026-11-29
extends SceneTree

# Aufruf: godot --headless --path . --script res://tools/grammatik_lauf.gd -- <szenario> [variante] [--protokoll] [--erklaere=<akteur>]
# Ohne Variante: alle Prüfungen des Szenarios und je Variante eine Kurzfassung.

const G := preload("res://grammatik/kern.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Aufruf: -- <szenario> [variante] [--protokoll] [--erklaere=<akteur>]")
		quit(2)
		return
	var path := "res://grammatik/szenarien/%s.json" % args[0]
	var scn := G.load_scenario(path)
	var errs := G.scenario_errors(scn)
	if not errs.is_empty():
		print("SZENARIO_FEHLER ", errs)
		quit(1)
		return
	var name := "basis"
	var full := false
	var observer := ""
	for a in args.slice(1):
		if a == "--protokoll":
			full = true
		elif a.begins_with("--erklaere="):
			observer = a.substr(11)
		else:
			name = a
	print("== %s – %s" % [scn["id"], scn.get("title", "")])
	print("Mechanismus %s: %s" % [scn["mechanism"]["id"], scn["mechanism"]["claim"]])
	var names := ["basis"] + (scn.get("variants", {}) as Dictionary).keys()
	if args.size() > 1 and not args[1].begins_with("--"):
		names = [name]
	for n in names:
		var S := G.run_variant(scn, n)
		print("\n-- Variante %s (%d Ereignisse, Fingerabdruck %s)" % [n, (S["log"] as Array).size(), G.fingerprint(S).substr(0, 12)])
		for e in S["log"]:
			if full or str(e["kind"]) != "pass":
				print("  ", G.describe(e))
			if full and e.has("decision"):
				print("      Optionen: ", e["decision"]["options"])
		if not (S["errors"] as Array).is_empty():
			print("  FEHLER: ", S["errors"])
		if observer != "" and not (S["log"] as Array).is_empty():
			var last: Dictionary = S["log"][-1]
			var full_ex := G.explain(S, last["id"])
			var own := G.explain(S, last["id"], observer)
			print("  Erklärung von %s: vollständig %d Stationen; Sicht %s: %d gesehen, %d verborgen" % [last["id"], full_ex["total"], observer, (own["lines"] as Array).size(), own["hidden"]])
	var ok := true
	print("\n-- Prüfungen")
	for c in G.checks(scn):
		var tag := "OK  " if c["ok"] else "FAIL"
		print("  %s [%s] %s%s" % [tag, c["variant"], c["text"], "  (Vorab-Erwartung widerlegt: %s)" % c["finding"] if c["refuted"] else ""])
		ok = ok and c["ok"]
	print("GRAMMATIK_OK" if ok else "GRAMMATIK_FAIL")
	quit(0 if ok else 1)
