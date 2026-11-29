# PURPOSE: Empirische Prüfung der Grammatik (docs/empirie/bericht-2026-11.md): minimale Gegenbeispiele laufen auf dem unveränderten Kern
# PURPOSE: und verhalten sich wie dokumentiert; GB7 (Regel als Zustand) ist kein zulässiger Ausdruck; der Kern ist unverändert.
# ARCHITECTURE: test
# DEPENDENCIES: Grammatik
# PIPELINE: test
# LAST_VALIDATED: 2026-11-29
extends GutTest

const G := preload("res://grammatik/kern.gd")
const DIR := "res://grammatik/empirie/gegenbeispiele/"
const KERN_SHA := "0d98a981d6fcb6da065d06d3e61e229a3a38b9e82a033258355f3468ccb2f168"


func test_kernel_is_unchanged() -> void:
	assert_eq(FileAccess.get_sha256("res://grammatik/kern.gd"), KERN_SHA)


func test_counterexamples_behave_as_documented() -> void:
	var names := Array(DirAccess.get_files_at(DIR))
	var seen := 0
	for f in names:
		if not str(f).ends_with(".json"):
			continue
		var scn := G.load_scenario(DIR + f)
		assert_false((scn.get("bezug", []) as Array).is_empty(), "%s: Bezug zur Rekonstruktion" % f)
		for c in G.checks(scn):
			assert_true(c["ok"], "%s [%s] %s" % [scn["id"], c["variant"], c["text"]])
		var a := G.run(scn)
		var b := G.run(scn)
		assert_eq(G.fingerprint(a), G.fingerprint(b), "reproduzierbar: %s" % f)
		assert_eq(G.causality_errors(a), [], "kausal: %s" % f)
		seen += 1
	assert_eq(seen, 6, "sechs Gegenbeispiele")


func test_rules_cannot_be_created_by_actions() -> void:
	var gb7 := {"id": "gb7", "entities": {"p": {"type": "person"}}, "actors": {"p": {"interests": {}}},
		"rules": [{"id": "gesetz_beschliessen", "by": "?a", "match": [["is", "?a", "person"]], "do": [{"add_rule": {"id": "neue_befugnis"}}]}]}
	assert_eq((G.scenario_errors(gb7) as Array).size(), 1, "GB7: keine Operation über die Regelmenge")
