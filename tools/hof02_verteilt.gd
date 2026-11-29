# PURPOSE: Verteilt die Läufe des eingefrorenen Werkzeugs tools/hof02_reihen.gd auf mehrere Prozesse und fügt die Ergebnisse zusammen.
# PURPOSE: Plan, Ausführung, Kennzahlen und Abbruchregel kommen unverändert aus dem eingefrorenen Werkzeug; hier wird nur aufgeteilt.
# ARCHITECTURE: tools
# DEPENDENCIES: tools/hof02_reihen.gd
# PIPELINE: untersuchung
# LAST_VALIDATED: 2026-11-29
extends SceneTree

# Aufruf: -- --teil=k --von=n   (Läufe mit Index i, i % n == k)    oder    -- --zusammenfuehren --von=n

const R := preload("res://tools/hof02_reihen.gd")
const G := preload("res://grammatik/kern.gd")
const DIR := "res://grammatik/vorgaenge/"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var part := -1
	var of := 1
	for a in args:
		if a.begins_with("--teil="):
			part = int(a.substr(7))
		if a.begins_with("--von="):
			of = int(a.substr(6))
	if args.has("--zusammenfuehren"):
		merge(of)
		quit(0)
		return
	var base := G.load_scenario(R.PATH)
	var runs := R.plan(base)
	var out := []
	for i in runs.size():
		if i % of != part:
			continue
		var res := R.execute(runs[i])
		res.erase("_S")
		res["index"] = i
		out.append(res)
		print("%3d %-36s %6d ms  %s" % [i, res["id"], res["ms"], res["klasse"]])
		_write(part, runs.size(), out)
		if int(res["ms"]) > R.MAX_MS:
			print("ABBRUCH bei Index %d" % i)
			break
	_write(part, runs.size(), out)
	quit(0)


func _write(part: int, total: int, out: Array) -> void:
	var f := FileAccess.open(DIR + "_teil_%d.json" % part, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gesamt": total, "laeufe": out}))


## Zusammenführen in Planreihenfolge, im Format des eingefrorenen Werkzeugs. Wie dort endet die Reihe beim ersten Lauf über 120 s.
func merge(of: int) -> void:
	var all := []
	var total := 0
	for k in of:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "_teil_%d.json" % k))
		total = int(d["gesamt"])
		all.append_array(d["laeufe"])
	all.sort_custom(func(a, b): return int(a["index"]) < int(b["index"]))
	var kept := []
	var aborted := ""
	for r in all:
		if aborted != "":
			break
		kept.append(r)
		if int(r["ms"]) > R.MAX_MS:
			aborted = "Lauf %s dauerte %d ms (Abbruchkriterium 120 s)" % [r["id"], r["ms"]]
	var complete := kept.size() == total or aborted != ""
	for r in kept:
		r.erase("index")
	var f := FileAccess.open(R.OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"kern_sha256": FileAccess.get_sha256("res://grammatik/kern.gd"), "szenario_sha256": FileAccess.get_sha256(R.PATH), "abbruch": aborted, "laeufe": kept}, "  ", false))
	print("zusammengeführt: %d von %d Läufen%s%s" % [kept.size(), total, ", ABBRUCH: " + aborted if aborted != "" else "", "" if complete else ", UNVOLLSTÄNDIG"])
