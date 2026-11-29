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
	# Fertige Läufe dieses Teils bleiben stehen (Neustart nach K2).
	var out := []
	var done := {}
	var aborted := {}
	var prev_path := DIR + "_teil_%d.json" % part
	if FileAccess.file_exists(prev_path):
		var prev: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(prev_path))
		for r in prev["laeufe"]:
			out.append(r)
			done[int(r["index"])] = true
			if int(r["ms"]) > R.MAX_MS:
				aborted[str(r["reihe"])] = true
	for i in runs.size():
		if i % of != part or done.has(i):
			continue
		# K2: Abbruch gilt für die Reihe (Plan, Abschnitt 6), nicht für alle Reihen.
		if aborted.has(str(runs[i]["reihe"])):
			continue
		var res := R.execute(runs[i])
		res.erase("_S")
		res["index"] = i
		out.append(res)
		print("%3d %-36s %6d ms  %s" % [i, res["id"], res["ms"], res["klasse"]])
		_write(part, runs.size(), out)
		if int(res["ms"]) > R.MAX_MS:
			print("ABBRUCH der Reihe %s bei Index %d" % [res["reihe"], i])
			aborted[str(res["reihe"])] = true
	_write(part, runs.size(), out)
	quit(0)


func _write(part: int, total: int, out: Array) -> void:
	var f := FileAccess.open(DIR + "_teil_%d.json" % part, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gesamt": total, "laeufe": out}))


## Zusammenführen in Planreihenfolge, im Format des eingefrorenen Werkzeugs, ergänzt um K2:
## Eine Reihe endet beim ersten Lauf über 120 s. Was danach in dieser Reihe parallel schon gelaufen ist, steht getrennt unter "nach_abbruch".
func merge(of: int) -> void:
	var all := []
	var total := 0
	for k in of:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "_teil_%d.json" % k))
		total = int(d["gesamt"])
		all.append_array(d["laeufe"])
	all.sort_custom(func(a, b): return int(a["index"]) < int(b["index"]))
	var kept := []
	var after := []
	var aborted := {}
	for r in all:
		var series := str(r["reihe"])
		if aborted.has(series):
			after.append(r)
			continue
		kept.append(r)
		if int(r["ms"]) > R.MAX_MS:
			aborted[series] = "Lauf %s dauerte %d ms (Abbruchkriterium 120 s)" % [r["id"], r["ms"]]
	var text := []
	for s in aborted:
		text.append("%s: %s" % [s, aborted[s]])
	var f := FileAccess.open(R.OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"kern_sha256": FileAccess.get_sha256("res://grammatik/kern.gd"), "szenario_sha256": FileAccess.get_sha256(R.PATH),
		"abbruch": "; ".join(text), "abbrueche": aborted, "geplant": total, "laeufe": kept, "nach_abbruch": after}, "  ", false))
	print("zusammengeführt: %d Läufe im Plan, %d nach Abbruch, %d geplant; Abbrüche: %s" % [kept.size(), after.size(), total, text])
