# PURPOSE: Experimenteller Kern einer Grammatik politischer Wechselwirkungen (docs/grammatik-experiment-2026-11.md).
# PURPOSE: Zustand = drei Schichten über demselben Schlüsselraum (Welt, Überzeugungen je Akteur, öffentlicher Bestand).
# PURPOSE: Regeln r = (Muster, Bedingung, Änderung); einzige Grundoperation ist die Zuweisung eines Schlüssels in einer Schicht.
# PURPOSE: Akteure wählen nach U = Σ w·E[Δx | a] − C, gerechnet in ihrem eigenen Weltbild (Vorausschau, Informationswert).
# ARCHITECTURE: grammatik (reine Regeln, kein Knoten, keine Datei außer dem Laden eines Szenarios, kein Zufall, kein Sprachmodell)
# DEPENDENCIES: none
# PIPELINE: test, untersuchung
# LAST_VALIDATED: 2026-11-29
class_name Grammatik
extends RefCounted

## Höchstzahl der Durchgänge, bis Reaktionsregeln zur Ruhe kommen müssen. Danach gilt der Lauf als unruhig (Fehler im Protokoll).
const MAX_PASSES := 25
## Höchstzahl gleichzeitig offener Unsicherheiten in einer Erwartung. Darüber wird mit dem wahrscheinlichsten Wert gerechnet.
const MAX_BRANCH := 8
## Vorsprung, den eine Handlung vor dem Abwarten braucht. Gleichstand heißt: nichts tun.
const EPS := 0.000001
const PASS := "abwarten"


# ============================================================================
# Szenario
# ============================================================================

static func load_scenario(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Szenario fehlt: %s" % path)
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data if data is Dictionary else {}


## Wendet eine Variante an: andere Ausgangswerte, Überzeugungen, Interessen, Regeln oder Optionen. Der Kern bleibt derselbe.
static func variant(scn: Dictionary, name: String) -> Dictionary:
	var out := scn.duplicate(true)
	if name == "" or name == "basis":
		return out
	var v: Dictionary = (scn.get("variants", {}) as Dictionary).get(name, {})
	if v.is_empty():
		push_error("Variante fehlt: %s" % name)
		return out
	if v.has("set"):
		var s: Dictionary = out.get("set", {})
		for k in v["set"]:
			s[k] = v["set"][k]
		out["set"] = s
	for kind in ["beliefs", "interests"]:
		if not v.has(kind):
			continue
		for actor in v[kind]:
			if kind == "beliefs":
				var b: Dictionary = (out.get("beliefs", {}) as Dictionary).get(actor, {})
				for k in v[kind][actor]:
					b[k] = v[kind][actor][k]
				if not out.has("beliefs"):
					out["beliefs"] = {}
				out["beliefs"][actor] = b
			else:
				var ints: Dictionary = out["actors"][actor].get("interests", {})
				for k in v[kind][actor]:
					ints[k] = v[kind][actor][k]
				out["actors"][actor]["interests"] = ints
	if v.has("rules_off"):
		var kept := []
		for r in out["rules"]:
			if not (v["rules_off"] as Array).has(r["id"]):
				kept.append(r)
		out["rules"] = kept
	if v.has("rules_add"):
		for r in v["rules_add"]:
			(out["rules"] as Array).append(r)
	if v.has("options"):
		var o: Dictionary = out.get("options", {})
		for k in v["options"]:
			o[k] = v["options"][k]
		out["options"] = o
	for k in ["order", "ticks"]:
		if v.has(k):
			out[k] = v[k]
	return out


## Formfehler eines Szenarios. Leer heißt: ausführbar.
static func scenario_errors(scn: Dictionary) -> Array:
	var out := []
	for k in ["id", "entities", "actors", "rules"]:
		if not scn.has(k):
			out.append("Feld fehlt: %s" % k)
	if not out.is_empty():
		return out
	for id in scn["entities"]:
		if str(id).contains(".") or str(id).contains("(") or str(id).contains(","):
			out.append("Unzulässige Kennung: %s" % id)
	for a in scn["actors"]:
		if not (scn["entities"] as Dictionary).has(a):
			out.append("Akteur ohne Entität: %s" % a)
	var seen := {}
	for r in scn["rules"]:
		if not r.has("id"):
			out.append("Regel ohne Kennung")
			continue
		if seen.has(r["id"]):
			out.append("Regel doppelt: %s" % r["id"])
		seen[r["id"]] = true
		for e in r.get("do", []):
			if _effect_kind(e) == "":
				out.append("%s: unbekannte Änderung %s" % [r["id"], JSON.stringify(e)])
	return out


# ============================================================================
# Schlüsselraum: ein Schlüssel, drei Schichten
# ============================================================================

static func akey(ent: String, attr: String) -> String:
	return "%s.%s" % [ent, attr]


static func rkey(type: String, a: String, b: String) -> String:
	return "%s(%s,%s)" % [type, a, b]


static func ekey(ent: String) -> String:
	return "@" + ent


static func point(v: Variant) -> Array:
	return [[v, 1.0]]


static func _actors(scn: Dictionary) -> Array:
	return scn.get("order", (scn["actors"] as Dictionary).keys())


## Anfangszustand. Wer was weiß: Allgemeinbekanntes, die eigenen Eigenschaften, eigene Beziehungen,
## ausdrückliche Überzeugungen; sonst die Vorannahme (prior) oder nichts. Niemand sieht die Welt direkt.
static func new_state(scn: Dictionary) -> Dictionary:
	var S := {
		"world": {}, "src": {}, "beliefs": {}, "public": {}, "edges": {}, "refuted": {},
		"tick": 0, "seq": 0, "log": [], "seen": {}, "sim": false, "errors": [],
	}
	for id in scn["entities"]:
		var e: Dictionary = scn["entities"][id]
		S["world"][ekey(id)] = str(e.get("type", "thing"))
		var attrs: Dictionary = e.get("attrs", {})
		for a in attrs:
			S["world"][akey(id, a)] = attrs[a]
	for r in scn.get("relations", []):
		S["world"][rkey(r[0], r[1], r[2])] = r[3] if (r as Array).size() > 3 else true
	var overrides: Dictionary = scn.get("set", {})
	for k in overrides:
		S["world"][k] = overrides[k]
	var common := _common_keys(scn, S["world"])
	var priors: Dictionary = scn.get("priors", {})
	for i in _actors(scn):
		var bel := {}
		for k in S["world"]:
			var own: bool = str(k).begins_with(i + ".") or str(k).contains("(" + i + ",") or str(k).ends_with("," + i + ")")
			if common.has(k) or own:
				bel[k] = {"d": point(S["world"][k]), "ev": "init"}
			else:
				var p: Variant = _prior(priors, k)
				if p != null:
					bel[k] = {"d": _dist(p), "ev": "init"}
		var explicit: Dictionary = (scn.get("beliefs", {}) as Dictionary).get(i, {})
		for k in explicit:
			bel[k] = {"d": _dist(explicit[k]), "ev": "init"}
		S["beliefs"][i] = bel
		S["seen"][i] = []
	return S


static func _common_keys(scn: Dictionary, world: Dictionary) -> Dictionary:
	var out := {}
	for pat in scn.get("common", []):
		var p := str(pat)
		for k in world:
			if k == p or (p.begins_with("*.") and str(k).ends_with(p.substr(1))) or (p.ends_with("(*)") and str(k).begins_with(p.trim_suffix("*)"))) or (p.begins_with("@") and p == "@*" and str(k).begins_with("@")):
				out[k] = true
	return out


static func _prior(priors: Dictionary, k: String) -> Variant:
	if priors.has(k):
		return priors[k]
	var dot := k.rfind(".")
	if dot > 0 and priors.has("*" + k.substr(dot)):
		return priors["*" + k.substr(dot)]
	return null


## Eine Überzeugung als Verteilung [[Wert, Wahrscheinlichkeit], ...]. Ein einzelner Wert ist sicher.
static func _dist(v: Variant) -> Array:
	if v is Array and not (v as Array).is_empty() and v[0] is Array:
		return (v as Array).duplicate(true)
	return point(v)


# ============================================================================
# Ausdrücke
# ============================================================================

static func _num(v: Variant) -> float:
	if v == null:
		return 0.0
	if v is bool:
		return 1.0 if v else 0.0
	if v is int or v is float:
		return float(v)
	return 0.0


static func _truth(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return absf(float(v)) > EPS
	if v is String:
		return not (v as String).is_empty()
	return true


static func _eq(a: Variant, b: Variant) -> bool:
	var an: bool = a is int or a is float
	var bn: bool = b is int or b is float
	if an and bn:
		return absf(float(a) - float(b)) < EPS
	if typeof(a) != typeof(b):
		return false
	return a == b


static func _sub(x: Variant, b: Dictionary) -> Variant:
	if x is String and (x as String).begins_with("?") and not (x as String).contains(" "):
		return b.get(x, null)
	if x is String and (x as String).contains("?"):
		var s := str(x)
		for k in b:
			s = s.replace(str(k), str(b[k]))
		return s
	return x


## Liest einen Weltschlüssel. Im Weltbild eines Akteurs kann der Wert eine offene Verteilung sein ({"?": dist}):
## Dann merkt sich ctx den ersten offenen Schlüssel, und die Erwartung verzweigt (siehe _expect).
static func _read(S: Dictionary, k: String, ctx: Dictionary) -> Variant:
	var v: Variant = S["world"].get(k, null)
	if v is Dictionary and (v as Dictionary).has("?"):
		if str(ctx.get("missing", "")) == "":
			ctx["missing"] = k
		return null
	if not ctx.has("reads"):
		ctx["reads"] = {}
	if not ctx["reads"].has(k):
		ctx["reads"][k] = v
	return v


static func ev(scn: Dictionary, S: Dictionary, e: Variant, b: Dictionary, ctx: Dictionary) -> Variant:
	if not (e is Array):
		return _sub(e, b)
	var a: Array = e
	if a.is_empty():
		return null
	var op := str(a[0])
	match op:
		"get":
			return _read(S, akey(str(_sub(a[1], b)), str(a[2])), ctx)
		"rel":
			return _read(S, rkey(str(a[1]), str(_sub(a[2], b)), str(_sub(a[3], b))), ctx)
		"exists":
			return _read(S, ekey(str(_sub(a[1], b))), ctx) != null
		"pub":
			var k := akey(str(_sub(a[1], b)), str(a[2]))
			var entry: Variant = S["public"].get(k, null)
			ctx.get_or_add("reads", {})["pub:" + k] = entry["v"] if entry != null else null
			return entry["v"] if entry != null else null
		"claimant":
			var entry2: Variant = S["public"].get(akey(str(_sub(a[1], b)), str(a[2])), null)
			return entry2["by"] if entry2 != null else null
		"bel":
			var who := str(_sub(a[1], b))
			var bk := akey(str(_sub(a[2], b)), str(a[3]))
			var be: Variant = (S["beliefs"].get(who, {}) as Dictionary).get(bk, null)
			if be == null:
				return null
			var m := 0.0
			for pair in be["d"]:
				m += _num(pair[0]) * float(pair[1])
			return m
		"tick":
			return S["tick"]
		"refuted":
			return int(S["refuted"].get(str(_sub(a[1], b)), 0))
		"count", "sum":
			var total := 0.0
			for bb in _match(scn, S, a[1], b, ctx):
				if op == "count":
					total += 1.0 if (a.size() < 3 or _truth(ev(scn, S, a[2], bb, ctx))) else 0.0
				else:
					total += _num(ev(scn, S, a[2], bb, ctx))
			return total
		"happened":
			return _happened(S, str(a[1]), str(_sub(a[2], b)) if a.size() > 2 else "")
		"first":
			return _first(S, str(a[1]))
		"not":
			return not _truth(ev(scn, S, a[1], b, ctx))
		"and":
			for x in a.slice(1):
				if not _truth(ev(scn, S, x, b, ctx)):
					return false
			return true
		"or":
			for x in a.slice(1):
				if _truth(ev(scn, S, x, b, ctx)):
					return true
			return false
		"if":
			return ev(scn, S, a[2], b, ctx) if _truth(ev(scn, S, a[1], b, ctx)) else ev(scn, S, a[3], b, ctx)
		"==", "!=":
			var same := _eq(ev(scn, S, a[1], b, ctx), ev(scn, S, a[2], b, ctx))
			return same if op == "==" else not same
		"<", "<=", ">", ">=":
			var x := _num(ev(scn, S, a[1], b, ctx))
			var y := _num(ev(scn, S, a[2], b, ctx))
			match op:
				"<": return x < y - EPS
				"<=": return x <= y + EPS
				">": return x > y + EPS
				_: return x >= y - EPS
		"+", "*", "min", "max":
			var acc := _num(ev(scn, S, a[1], b, ctx))
			for x in a.slice(2):
				var n := _num(ev(scn, S, x, b, ctx))
				match op:
					"+": acc += n
					"*": acc *= n
					"min": acc = minf(acc, n)
					"max": acc = maxf(acc, n)
			return acc
		"-":
			if a.size() == 2:
				return -_num(ev(scn, S, a[1], b, ctx))
			return _num(ev(scn, S, a[1], b, ctx)) - _num(ev(scn, S, a[2], b, ctx))
		"/":
			var d := _num(ev(scn, S, a[2], b, ctx))
			return _num(ev(scn, S, a[1], b, ctx)) / d if absf(d) > EPS else 0.0
	push_error("Unbekannter Ausdruck: %s" % op)
	return null


static func _happened(S: Dictionary, rule: String, actor: String) -> int:
	var n := 0
	for e in S["log"]:
		if str(e["rule"]) == rule and str(e["kind"]) != "failed" and (actor == "" or str(e["actor"]) == actor):
			n += 1
	return n


static func _first(S: Dictionary, rule: String) -> int:
	for e in S["log"]:
		if str(e["rule"]) == rule and str(e["kind"]) != "failed":
			return int(e["tick"])
	return -1


# ============================================================================
# Muster M: Bindungen über Entitäten und Beziehungen
# ============================================================================

## Atome: ["is", ?x, Typ], ["rel", Typ, ?a, ?b], ["actor", ?x], ["ne", ?x, ?y], ["in", ?x, [Werte]].
## Beziehungen mit offenem Wert gelten im Muster als möglich; ob sie bestehen, entscheidet die Bedingung.
static func _match(scn: Dictionary, S: Dictionary, atoms: Array, b: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = [b]
	for atom in atoms:
		var next: Array = []
		for bb in out:
			next.append_array(_match_atom(scn, S, atom, bb, ctx))
		out = next
		if out.is_empty():
			break
	return out


static func _match_atom(scn: Dictionary, S: Dictionary, atom: Array, b: Dictionary, ctx: Dictionary) -> Array:
	var out := []
	match str(atom[0]):
		"is":
			var v: Variant = _sub(atom[1], b)
			if v != null:
				if str(S["world"].get(ekey(str(v)), "")) == str(atom[2]):
					out.append(b)
				return out
			var ids := []
			for k in S["world"]:
				if str(k).begins_with("@") and str(S["world"][k]) == str(atom[2]):
					ids.append(str(k).substr(1))
			ids.sort()
			for id in ids:
				var nb := b.duplicate()
				nb[atom[1]] = id
				out.append(nb)
		"actor":
			var v2: Variant = _sub(atom[1], b)
			for id in _actors(scn):
				if v2 != null and str(v2) != id:
					continue
				var nb2 := b.duplicate()
				nb2[atom[1]] = id
				out.append(nb2)
		"rel":
			var prefix := str(atom[1]) + "("
			var keys := []
			for k in S["world"]:
				if str(k).begins_with(prefix):
					keys.append(k)
			keys.sort()
			# Auch entfernte Beziehungen sind gelesen: Ihr Fehlen hat eine Ursache (wer sie entfernt hat).
			var reads: Dictionary = ctx.get_or_add("reads", {})
			for k in S["src"]:
				if str(k).begins_with(prefix) and not reads.has(k):
					reads[k] = S["world"].get(k, null)
			for k in keys:
				var val: Variant = S["world"][k]
				if not (val is Dictionary) and not _truth(val):
					continue
				var inner := str(k).substr(prefix.length(), str(k).length() - prefix.length() - 1).split(",")
				var nb3 := b.duplicate()
				var ok := true
				for idx in 2:
					var t: Variant = atom[2 + idx]
					var bound: Variant = _sub(t, nb3)
					if bound == null and str(t).begins_with("?"):
						nb3[t] = inner[idx]
					elif str(bound) != inner[idx]:
						ok = false
				if ok:
					out.append(nb3)
		"ne":
			if str(_sub(atom[1], b)) != str(_sub(atom[2], b)):
				out.append(b)
		"in":
			var v3: Variant = _sub(atom[1], b)
			for val in atom[2]:
				if v3 == null:
					var nb4 := b.duplicate()
					nb4[atom[1]] = val
					out.append(nb4)
				elif _eq(v3, val):
					out.append(b)
		_:
			push_error("Unbekanntes Musteratom: %s" % str(atom[0]))
	return out


# ============================================================================
# Änderung Δ: eine Grundoperation (assign), alles andere sind Abkürzungen
# ============================================================================

static func _effect_kind(e: Dictionary) -> String:
	for k in ["set", "add", "move", "link", "unlink", "spawn", "remove", "tell", "publish", "learn"]:
		if e.has(k):
			return k
	return ""


## Die einzige Operation, die einen Zustand ändert: Schlüssel k in Schicht layer bekommt den Wert v (null = entfernt).
## layer: "world", "pub", "bel:<akteur>". Jede Zuweisung wird mit altem und neuem Wert ins Ereignis geschrieben.
static func assign(S: Dictionary, layer: String, k: String, v: Variant, ev_id: String, changes: Array, by: String = "") -> void:
	var old: Variant
	if layer == "world":
		old = S["world"].get(k, null)
		if v == null:
			S["world"].erase(k)
		else:
			S["world"][k] = v
		S["src"][k] = ev_id
	elif layer == "pub":
		var prev: Variant = S["public"].get(k, null)
		old = prev["v"] if prev != null else null
		# Widerlegt ist, wer öffentlich etwas behauptet hat, das eine spätere Feststellung mit dem tatsächlichen Wert ersetzt.
		if prev != null and not _eq(prev["v"], v) and str(prev["by"]) != by and _eq(v, S["world"].get(k, null)):
			S["refuted"][prev["by"]] = int(S["refuted"].get(prev["by"], 0)) + 1
		S["public"][k] = {"v": v, "by": by, "ev": ev_id}
	else:
		var who := layer.substr(4)
		var prevb: Variant = (S["beliefs"].get(who, {}) as Dictionary).get(k, null)
		old = prevb["d"] if prevb != null else null
		S["beliefs"].get_or_add(who, {})[k] = {"d": v, "ev": ev_id}
	if not bool(S["sim"]):
		changes.append({"layer": layer, "key": k, "old": old, "new": v})


## Glaube nach einer Mitteilung: Mit Vertrauen τ wird der mitgeteilte Wert übernommen, sonst bleibt die alte Verteilung.
static func _mix(old: Variant, v: Variant, tau: float) -> Array:
	var out := [[v, tau]]
	var rest: Array = old if old is Array else [[null, 1.0]]
	for pair in rest:
		var merged := false
		for o in out:
			if _eq(o[0], pair[0]):
				o[1] = float(o[1]) + (1.0 - tau) * float(pair[1])
				merged = true
		if not merged:
			out.append([pair[0], (1.0 - tau) * float(pair[1])])
	var clean := []
	for o in out:
		if float(o[1]) > EPS:
			clean.append(o)
	return clean


## Vertrauen τ des Hörers in den Sprecher: Beziehung trust(Hörer,Sprecher), sonst die Glaubwürdigkeit der Regel, sonst default_trust.
static func _trust(scn: Dictionary, S: Dictionary, listener: String, speaker: String, rule: Dictionary = {}) -> float:
	var t: Variant = S["world"].get(rkey("trust", listener, speaker), null)
	if t is Dictionary:
		t = null
	if t != null:
		return float(t)
	if rule.has("credibility"):
		return float(rule["credibility"])
	return float(scn.get("options", {}).get("default_trust", 0.5))


## Wendet die Änderungen einer Regel an. actor ist der Handelnde ("" bei Reaktionen der Welt).
static func _apply(scn: Dictionary, S: Dictionary, rule: Dictionary, b: Dictionary, actor: String, ev_id: String, ctx: Dictionary) -> Array:
	var ch := []
	var who := actor if actor != "" else str(rule["id"])
	for e in rule.get("do", []):
		match _effect_kind(e):
			"set":
				assign(S, "world", akey(str(_sub(e["set"][0], b)), str(e["set"][1])), ev(scn, S, e["to"], b, ctx), ev_id, ch)
			"add":
				var k := akey(str(_sub(e["add"][0], b)), str(e["add"][1]))
				var nv := _num(_read(S, k, ctx)) + _num(ev(scn, S, e["by"], b, ctx))
				if e.has("min"):
					nv = maxf(nv, float(e["min"]))
				if e.has("max"):
					nv = minf(nv, float(e["max"]))
				assign(S, "world", k, nv, ev_id, ch)
			"move":
				# Übertragung = zwei Zuweisungen mit Erhaltung: Was die Quelle verliert, gewinnt das Ziel.
				var src := akey(str(_sub(e["move"][0], b)), str(e["move"][2]))
				var dst := akey(str(_sub(e["move"][1], b)), str(e["move"][2]))
				var have := _num(_read(S, src, ctx))
				var amt := clampf(_num(ev(scn, S, e["amount"], b, ctx)), 0.0, maxf(have, 0.0))
				assign(S, "world", src, have - amt, ev_id, ch)
				assign(S, "world", dst, _num(_read(S, dst, ctx)) + amt, ev_id, ch)
			"link":
				var l: Array = e["link"]
				assign(S, "world", rkey(str(l[0]), str(_sub(l[1], b)), str(_sub(l[2], b))), ev(scn, S, e.get("value", true), b, ctx), ev_id, ch)
			"unlink":
				var u: Array = e["unlink"]
				assign(S, "world", rkey(str(u[0]), str(_sub(u[1], b)), str(_sub(u[2], b))), null, ev_id, ch)
			"spawn":
				var id := str(_sub(e["spawn"], b))
				assign(S, "world", ekey(id), str(e.get("type", "thing")), ev_id, ch)
				var attrs: Dictionary = e.get("attrs", {})
				for a in attrs:
					assign(S, "world", akey(id, a), ev(scn, S, attrs[a], b, ctx), ev_id, ch)
			"remove":
				var rid := str(_sub(e["remove"], b))
				for k2 in (S["world"] as Dictionary).keys():
					if k2 == ekey(rid) or str(k2).begins_with(rid + "."):
						assign(S, "world", k2, null, ev_id, ch)
			"tell":
				# Mitteilung: Der Hörer glaubt, was gesagt wird, nach Vertrauen. Gesagt werden kann auch Falsches.
				var tk := akey(str(_sub(e["tell"][0], b)), str(e["tell"][1]))
				var listener := str(_sub(e["to"], b))
				var said: Variant = ev(scn, S, e["value"], b, ctx)
				var oldb: Variant = (S["beliefs"].get(listener, {}) as Dictionary).get(tk, null)
				assign(S, "bel:" + listener, tk, _mix(oldb["d"] if oldb != null else null, said, _trust(scn, S, listener, who, rule)), ev_id, ch)
			"publish":
				# Öffentliche Behauptung: geht in den öffentlichen Bestand; alle anderen glauben sie nach Vertrauen.
				var pk := akey(str(_sub(e["publish"][0], b)), str(e["publish"][1]))
				var claim: Variant = ev(scn, S, e["value"], b, ctx)
				assign(S, "pub", pk, claim, ev_id, ch, who)
				for j in _actors(scn):
					if j == actor:
						continue
					var ob: Variant = (S["beliefs"].get(j, {}) as Dictionary).get(pk, null)
					assign(S, "bel:" + j, pk, _mix(ob["d"] if ob != null else null, claim, _trust(scn, S, j, who, rule)), ev_id, ch)
			"learn":
				# Erkundung: Der Handelnde erfährt den tatsächlichen Wert.
				var lk := akey(str(_sub(e["learn"][0], b)), str(e["learn"][1]))
				if actor != "":
					assign(S, "bel:" + actor, lk, point(_read(S, lk, ctx)), ev_id, ch)
	return ch


## Wer eine Änderung sieht. Öffentliches sieht jeder. Sonst: "visible" der Regel, ersatzweise die gebundenen Akteure.
static func _observers(scn: Dictionary, S: Dictionary, rule: Dictionary, b: Dictionary, actor: String, ctx: Dictionary) -> Array:
	var out := []
	var actors := _actors(scn)
	var spec: Array = rule.get("visible", [])
	if spec.has("all"):
		return actors.duplicate()
	if actor != "":
		out.append(actor)
	if spec.is_empty():
		for k in b:
			if actors.has(b[k]) and not out.has(b[k]):
				out.append(b[k])
	for s in spec:
		if s is Dictionary:
			var target := str(_sub(s.get("to", s.get("from", "")), b))
			for j in actors:
				var k := rkey(str(s["rel"]), j, target) if s.has("to") else rkey(str(s["rel"]), target, j)
				if _truth(_read(S, k, ctx)) and not out.has(j):
					out.append(j)
		else:
			var v := str(_sub(s, b))
			if actors.has(v) and not out.has(v):
				out.append(v)
	return out


# ============================================================================
# Ereignisse: Ausführung, Reaktion, Takt
# ============================================================================

static func _event_id(S: Dictionary) -> String:
	S["seq"] = int(S["seq"]) + 1
	return "e%04d" % int(S["seq"])


## Ursachen = die Ereignisse, die die gelesenen Werte zuletzt geschrieben haben. Daraus entsteht der Kausalgraph von selbst.
## S: Herkunft vor dem Ereignis ({"src", "public"}).
static func _causes(S: Dictionary, reads: Dictionary, extra: Array) -> Array:
	var out := []
	for k in reads:
		var src: Variant
		if str(k).begins_with("pub:"):
			var entry: Variant = S["public"].get(str(k).substr(4), null)
			src = entry["ev"] if entry != null else null
		else:
			src = S["src"].get(k, null)
		if src != null and not out.has(src):
			out.append(src)
	for x in extra:
		if x != null and x != "init" and not out.has(x):
			out.append(x)
	out.sort()
	return out


## Feuert eine Regel mit Bindung b. Gibt false zurück, wenn die Bedingung in dieser Welt nicht gilt (Versuch gescheitert).
static func fire(scn: Dictionary, S: Dictionary, rule: Dictionary, b: Dictionary, actor: String, kind: String, ctx: Dictionary, decision: Dictionary = {}) -> bool:
	var local := {"reads": {}, "missing": ""}
	var ok := _truth(ev(scn, S, rule.get("when", true), b, local)) if rule.has("when") else true
	if local["missing"] != "":
		ctx["missing"] = local["missing"]
		return false
	var ev_id := _event_id(S)
	var changes := []
	# Herkunft vor dem Schreiben festhalten: Ursache ist, wer die gelesenen Werte vorher geschrieben hat.
	var src_before: Dictionary = {} if bool(S["sim"]) else {"src": (S["src"] as Dictionary).duplicate(), "public": (S["public"] as Dictionary).duplicate(true)}
	if ok:
		changes = _apply(scn, S, rule, b, actor, ev_id, local)
		if local["missing"] != "":
			ctx["missing"] = local["missing"]
			return false
	var obs := _observers(scn, S, rule, b, actor, local)
	# Beobachter erfahren die tatsächlichen neuen Weltwerte.
	if ok:
		var seen_changes: Array = changes.duplicate() if not bool(S["sim"]) else _world_changes(rule, b, S)
		for c in seen_changes:
			if str(c["layer"]) != "world":
				continue
			for j in obs:
				assign(S, "bel:" + j, str(c["key"]), point(c["new"]), ev_id, changes)
	if bool(S["sim"]):
		_merge(ctx, local)
		return ok
	var e := {
		"id": ev_id, "tick": int(S["tick"]), "kind": kind if ok else "failed", "rule": str(rule["id"]), "actor": actor,
		"bind": b.duplicate(), "inputs": (local["reads"] as Dictionary).duplicate(true), "changes": changes,
		"causes": _causes(src_before, local["reads"], decision.get("grounds_ev", [])), "visible": obs,
		"text": str(_sub(rule.get("text", ""), b)),
	}
	if not decision.is_empty():
		e["decision"] = decision
	(S["log"] as Array).append(e)
	var pub_change := false
	for c in changes:
		if str(c["layer"]) == "pub":
			pub_change = true
	for j in (_actors(scn) if pub_change else obs):
		(S["seen"].get_or_add(j, []) as Array).append(ev_id)
	_merge(ctx, local)
	return ok


## In Weltbildern wird kein Änderungsprotokoll geführt; die Beobachtung braucht trotzdem die geänderten Weltschlüssel.
static func _world_changes(rule: Dictionary, b: Dictionary, S: Dictionary) -> Array:
	var out := []
	for e in rule.get("do", []):
		var kind := _effect_kind(e)
		var keys := []
		match kind:
			"set", "add":
				keys.append(akey(str(_sub(e[kind][0], b)), str(e[kind][1])))
			"move":
				keys.append(akey(str(_sub(e["move"][0], b)), str(e["move"][2])))
				keys.append(akey(str(_sub(e["move"][1], b)), str(e["move"][2])))
			"link", "unlink":
				keys.append(rkey(str(e[kind][0]), str(_sub(e[kind][1], b)), str(_sub(e[kind][2], b))))
		for k in keys:
			out.append({"layer": "world", "key": k, "new": S["world"].get(k, null)})
	return out


static func _merge(ctx: Dictionary, local: Dictionary) -> void:
	var r: Dictionary = ctx.get_or_add("reads", {})
	for k in local.get("reads", {}):
		if not r.has(k):
			r[k] = local["reads"][k]


static func _is_action(rule: Dictionary) -> bool:
	return rule.has("by")


static func _is_tick_rule(rule: Dictionary) -> bool:
	return str(rule.get("every", "")) == "tick"


static func _sig(rule: Dictionary, b: Dictionary) -> String:
	var keys := b.keys()
	keys.sort()
	var parts := [str(rule["id"])]
	for k in keys:
		parts.append("%s=%s" % [k, b[k]])
	return "|".join(parts)


## Reaktionen der Welt: Eine Regel ohne Handelnden feuert, wenn ihre Bedingung wahr wird (steigende Flanke).
## Wiederholt bis zur Ruhe. Kommt die Welt nicht zur Ruhe, ist das ein Befund und steht im Protokoll.
static func settle(scn: Dictionary, S: Dictionary, ctx: Dictionary) -> void:
	for _pass in MAX_PASSES:
		var fired := false
		for rule in scn["rules"]:
			if _is_action(rule) or _is_tick_rule(rule):
				continue
			for b in _match(scn, S, rule.get("match", []), {}, ctx):
				var local := {"reads": {}, "missing": ""}
				var c := _truth(ev(scn, S, rule.get("when", true), b, local))
				if local["missing"] != "":
					ctx["missing"] = local["missing"]
					return
				var sig := _sig(rule, b)
				var prev := bool(S["edges"].get(sig, false))
				S["edges"][sig] = c
				if c and not prev:
					fire(scn, S, rule, b, "", "reaction", ctx)
					if str(ctx.get("missing", "")) != "":
						return
					fired = true
		if not fired:
			return
	(S["errors"] as Array).append("Takt %d: keine Ruhe nach %d Durchgängen" % [int(S["tick"]), MAX_PASSES])


## Taktregeln: wirken einmal am Ende jedes Takts, solange ihre Bedingung gilt (laufende Lasten, Fristen).
static func tick_end(scn: Dictionary, S: Dictionary, ctx: Dictionary) -> void:
	for rule in scn["rules"]:
		if not _is_tick_rule(rule):
			continue
		for b in _match(scn, S, rule.get("match", []), {}, ctx):
			var local := {"reads": {}, "missing": ""}
			var c := _truth(ev(scn, S, rule.get("when", true), b, local))
			if local["missing"] != "":
				ctx["missing"] = local["missing"]
				return
			if c:
				fire(scn, S, rule, b, "", "tick", ctx)
				if str(ctx.get("missing", "")) != "":
					return
	settle(scn, S, ctx)


# ============================================================================
# Akteure: Weltbild, Erwartung, Wahl
# ============================================================================

## Das Weltbild von i: dieselbe Zustandsform, aber die Welt besteht aus i's Überzeugungen.
## Anderen unterstellt i das Öffentliche, das Allgemeinbekannte und deren eigene Eigenschaften (so, wie i sie glaubt).
static func model(scn: Dictionary, S: Dictionary, i: String) -> Dictionary:
	var M := {
		"world": {}, "src": {}, "beliefs": {}, "public": (S["public"] as Dictionary).duplicate(true),
		"edges": (S["edges"] as Dictionary).duplicate(), "refuted": (S["refuted"] as Dictionary).duplicate(),
		"tick": S["tick"], "seq": S["seq"], "log": S["log"] if not bool(S["sim"]) else [], "seen": {}, "sim": true, "errors": [],
	}
	var mine: Dictionary = S["beliefs"].get(i, {})
	for k in mine:
		var d: Array = mine[k]["d"]
		M["world"][k] = d[0][0] if d.size() == 1 else {"?": d}
	# Struktur, die i nicht kennt, fehlt in seinem Weltbild. Entitäten sind bekannt (wer existiert, ist allgemein bekannt).
	for k in S["world"]:
		if str(k).begins_with("@") and not M["world"].has(k):
			M["world"][k] = S["world"][k]
	var common := _common_keys(scn, M["world"])
	var priors: Dictionary = scn.get("priors", {})
	for j in _actors(scn):
		var bj := {}
		if j == i:
			bj = mine.duplicate(true)
		else:
			for k in M["world"]:
				var pub: Variant = M["public"].get(k, null)
				if str(k).begins_with(j + ".") or str(k).contains("(" + j + ",") or common.has(k) or str(k).begins_with("@"):
					var v: Variant = M["world"][k]
					bj[k] = {"d": v["?"] if v is Dictionary else point(v), "ev": "init"}
				elif pub != null:
					bj[k] = {"d": point(pub["v"]), "ev": "init"}
				else:
					var p: Variant = _prior(priors, k)
					if p != null:
						bj[k] = {"d": _dist(p), "ev": "init"}
		M["beliefs"][j] = bj
	return M


static func _clone(S: Dictionary) -> Dictionary:
	var log: Variant = S["log"]
	S["log"] = []
	var c := S.duplicate(true)
	S["log"] = log
	c["log"] = log
	return c


static func interest(scn: Dictionary, S: Dictionary, i: String, ctx: Dictionary) -> float:
	var total := 0.0
	var ints: Dictionary = scn["actors"][i].get("interests", {})
	for k in ints:
		var v: Variant
		if str(k).begins_with("pub:"):
			var entry: Variant = S["public"].get(str(k).substr(4), null)
			v = entry["v"] if entry != null else null
		else:
			v = _read(S, str(k), ctx)
		total += float(ints[k]) * _num(v)
	return total


## Gegenbeweis-Schalter "horizon": "direct": nur die unmittelbare Wirkung der eigenen Handlung zählt (die wörtliche Ausgangsformel).
static func _direct(scn: Dictionary) -> bool:
	return str(scn.get("options", {}).get("horizon", "round")) == "direct"


static func _depth(scn: Dictionary, i: String) -> int:
	return int(scn["actors"][i].get("depth", scn.get("options", {}).get("depth", 0)))


## Handlungsmöglichkeiten von i im Weltbild M: Muster passt, Bedingung ist nicht sicher falsch.
static func candidates(scn: Dictionary, M: Dictionary, i: String) -> Array:
	var out := []
	for rule in scn["rules"]:
		if not _is_action(rule):
			continue
		var pre := {rule["by"]: i}
		for b in _match(scn, M, rule.get("match", []), pre, {}):
			var ctx := {"reads": {}, "missing": ""}
			var ok := _truth(ev(scn, M, rule.get("when", true), b, ctx))
			if ok or ctx["missing"] != "":
				out.append({"rule": rule, "bind": b, "label": _label(rule, b)})
	return out


static func _label(rule: Dictionary, b: Dictionary) -> String:
	var parts := []
	var keys := b.keys()
	keys.sort()
	for k in keys:
		if str(k) != str(rule["by"]):
			parts.append(str(b[k]))
	return str(rule["id"]) + ("(" + ",".join(parts) + ")" if not parts.is_empty() else "")


## Erwartungswert über die offenen Überzeugungen: Liest eine Rechnung einen unsicheren Schlüssel, wird über seine Werte verzweigt.
static func _expect(scn: Dictionary, M: Dictionary, task: Dictionary, coll: Dictionary, open := 0) -> float:
	var ctx := {"reads": {}, "missing": ""}
	var v := _run_task(scn, M, task, ctx)
	_merge(coll, ctx)
	if str(ctx["missing"]) == "":
		return v
	var key := str(ctx["missing"])
	var dist: Array = M["world"][key]["?"]
	if open >= MAX_BRANCH:
		var best: Array = dist[0]
		for pair in dist:
			if float(pair[1]) > float(best[1]):
				best = pair
		dist = [[best[0], 1.0]]
	var total := 0.0
	for pair in dist:
		var M2 := _clone(M)
		M2["world"][key] = pair[0]
		coll.get_or_add("reads", {})[key] = "offen"
		total += float(pair[1]) * _expect(scn, M2, task, coll, open + 1)
	return total


## Eine Rechnung im Weltbild: Handlung ausführen, Reaktionen abwarten, bei Vorausschau die Antworten der anderen,
## dann das Ende des Takts. Ergebnis: Σ w·Δx − C.
static func _run_task(scn: Dictionary, M: Dictionary, task: Dictionary, ctx: Dictionary) -> float:
	var i := str(task["actor"])
	var S1 := _clone(M)
	var x0 := interest(scn, S1, i, ctx)
	var cost := 0.0
	if task.has("rule"):
		var rule: Dictionary = task["rule"]
		cost = _num(ev(scn, S1, rule.get("cost", 0), task["bind"], ctx))
		fire(scn, S1, rule, task["bind"], i, "action", ctx)
		if str(ctx["missing"]) != "":
			return 0.0
		if _direct(scn):
			return interest(scn, S1, i, ctx) - x0 - cost
		settle(scn, S1, ctx)
	elif _direct(scn):
		return 0.0
	if int(task["depth"]) > 0:
		for j in _actors(scn):
			if j == i or str(ctx["missing"]) != "":
				continue
			var c := choose(scn, S1, j, int(task["depth"]) - 1)
			if c.has("rule"):
				fire(scn, S1, c["rule"], c["bind"], j, "action", ctx)
				settle(scn, S1, ctx)
	if str(ctx["missing"]) != "":
		return 0.0
	tick_end(scn, S1, ctx)
	if str(ctx["missing"]) != "":
		return 0.0
	return interest(scn, S1, i, ctx) - x0 - cost


## Schlüssel, die eine Handlung den Handelnden erfahren lässt und über die er unsicher ist.
static func _learn_keys(cand: Dictionary, M: Dictionary) -> Array:
	var out := []
	for e in cand["rule"].get("do", []):
		if e.has("learn"):
			var k := akey(str(_sub(e["learn"][0], cand["bind"])), str(e["learn"][1]))
			if M["world"].get(k) is Dictionary:
				out.append(k)
	return out


## Bester erreichbarer Wert ohne weitere Erkundung (Abwarten eingeschlossen).
static func _best_value(scn: Dictionary, M: Dictionary, i: String, depth: int, coll: Dictionary) -> float:
	var best := _expect(scn, M, {"actor": i, "depth": depth}, coll)
	for c in candidates(scn, M, i):
		if not _learn_keys(c, M).is_empty():
			continue
		best = maxf(best, _expect(scn, M, {"actor": i, "depth": depth, "rule": c["rule"], "bind": c["bind"]}, coll))
	return best


## Wahl von i in Zustand S: argmax U über die Möglichkeiten, Abwarten zählt mit und gewinnt bei Gleichstand.
## Mit "voi": Erkundung ist so viel wert, wie sie die anschließende Entscheidung im Mittel verbessert.
static func choose(scn: Dictionary, S: Dictionary, i: String, depth: int = -1) -> Dictionary:
	if depth < 0:
		depth = _depth(scn, i)
	var voi := bool(scn.get("options", {}).get("voi", true))
	var M := model(scn, S, i)
	var coll := {"reads": {}}
	var base := _expect(scn, M, {"actor": i, "depth": depth}, coll)
	var options := [{"label": PASS, "u": snappedf(base, 0.0001)}]
	var best := {"label": PASS, "u": base}
	for c in candidates(scn, M, i):
		var u := _expect(scn, M, {"actor": i, "depth": depth, "rule": c["rule"], "bind": c["bind"]}, coll)
		var lk := _learn_keys(c, M)
		var gain := 0.0
		if voi and not lk.is_empty():
			# Informationswert: Verbesserung der Folgeentscheidung, gemittelt über das, was man erfahren könnte.
			var k: String = lk[0]
			var now := _best_value(scn, M, i, depth, coll)
			var later := 0.0
			for pair in M["world"][k]["?"]:
				var M2 := _clone(M)
				M2["world"][k] = pair[0]
				M2["beliefs"][i][k] = {"d": point(pair[0]), "ev": "init"}
				later += float(pair[1]) * _best_value(scn, M2, i, depth, coll)
			gain = later - now
		var entry := {"label": c["label"], "u": snappedf(u + gain, 0.0001)}
		if absf(gain) > EPS:
			entry["voi"] = snappedf(gain, 0.0001)
		options.append(entry)
		if u + gain > float(best["u"]) + EPS:
			best = {"label": c["label"], "u": u + gain, "rule": c["rule"], "bind": c["bind"]}
	best["options"] = options
	# Gründe der Entscheidung: welche Überzeugungen gelesen wurden und woher sie stammen.
	var grounds := {}
	var grounds_ev := []
	var mine: Dictionary = S["beliefs"].get(i, {})
	for k in coll["reads"]:
		if mine.has(k):
			grounds[k] = mine[k]["d"]
			if not grounds_ev.has(mine[k]["ev"]):
				grounds_ev.append(mine[k]["ev"])
	best["grounds"] = grounds
	best["grounds_ev"] = grounds_ev
	return best


# ============================================================================
# Lauf
# ============================================================================

## Ein vollständiger Lauf: Anfang, Reaktionen, dann je Takt jeder Akteur einmal in fester Reihenfolge, dann das Ende des Takts.
static func run(scn: Dictionary) -> Dictionary:
	var S := new_state(scn)
	var initial := {"world": (S["world"] as Dictionary).duplicate(true), "beliefs": (S["beliefs"] as Dictionary).duplicate(true)}
	var ctx := {"reads": {}, "missing": ""}
	settle(scn, S, ctx)
	var ticks := int(scn.get("ticks", 5))
	var quiet_stop := bool(scn.get("options", {}).get("stop_when_quiet", true))
	for t in range(1, ticks + 1):
		S["tick"] = t
		var before := (S["log"] as Array).size()
		for i in _actors(scn):
			if not (S["world"] as Dictionary).has(ekey(i)):
				continue
			var c := choose(scn, S, i)
			if c.has("rule"):
				var decision := {"chosen": c["label"], "u": snappedf(float(c["u"]), 0.0001), "options": c["options"], "grounds": c["grounds"], "grounds_ev": c["grounds_ev"]}
				fire(scn, S, c["rule"], c["bind"], i, "action", ctx, decision)
				settle(scn, S, ctx)
			elif (c["options"] as Array).size() > 1:
				_log_pass(scn, S, i, c)
		tick_end(scn, S, ctx)
		var acted := false
		for e in S["log"].slice(before):
			if str(e["kind"]) != "pass":
				acted = true
		if quiet_stop and not acted:
			break
	S["initial"] = initial
	return S


## Auch Nichtstun ist eine Entscheidung (Zurückhaltung). Sie wird mit ihren Gründen protokolliert, ändert aber nichts.
static func _log_pass(scn: Dictionary, S: Dictionary, i: String, c: Dictionary) -> void:
	var ev_id := _event_id(S)
	(S["log"] as Array).append({
		"id": ev_id, "tick": int(S["tick"]), "kind": "pass", "rule": PASS, "actor": i, "bind": {}, "inputs": {}, "changes": [],
		"causes": _causes({"src": {}, "public": {}}, {}, c["grounds_ev"]), "visible": [i], "text": "",
		"decision": {"chosen": PASS, "u": snappedf(float(c["u"]), 0.0001), "options": c["options"], "grounds": c["grounds"], "grounds_ev": c["grounds_ev"]},
	})
	(S["seen"].get_or_add(i, []) as Array).append(ev_id)


static func run_variant(scn: Dictionary, name: String) -> Dictionary:
	return run(variant(scn, name))


## Vorab festgelegte Prüfungen eines Szenarios: {"variant", "expect", "text"[, "prediction": "widerlegt", "finding"]}.
## Ergebnis je Prüfung: {text, variant, held, ok, refuted, finding}. ok heißt: Der Lauf verhält sich wie dokumentiert.
static func checks(scn: Dictionary) -> Array:
	var out := []
	var runs := {}
	for c in scn.get("checks", []):
		var name := str(c.get("variant", "basis"))
		if not runs.has(name):
			runs[name] = run_variant(scn, name)
		var S: Dictionary = runs[name]
		var held := _truth(ev(variant(scn, name), S, c["expect"], {}, {"reads": {}, "missing": ""})) and (S["errors"] as Array).is_empty()
		# Eine vorab festgelegte Erwartung, die der Lauf widerlegt hat, bleibt stehen und ist als widerlegt markiert.
		var expected := str(c.get("prediction", "")) != "widerlegt"
		out.append({"text": str(c.get("text", "")), "variant": name, "held": held, "ok": held == expected, "refuted": not expected, "finding": str(c.get("finding", ""))})
	return out


# ============================================================================
# Nachvollziehbarkeit
# ============================================================================

## Spielt alle protokollierten Zuweisungen auf dem Anfangszustand nach. Gleich dem Endzustand heißt: Das Protokoll ist vollständig.
static func replay(S: Dictionary) -> Dictionary:
	var world: Dictionary = (S["initial"]["world"] as Dictionary).duplicate(true)
	var beliefs: Dictionary = {}
	for a in S["initial"]["beliefs"]:
		beliefs[a] = {}
		for k in S["initial"]["beliefs"][a]:
			beliefs[a][k] = S["initial"]["beliefs"][a][k]["d"]
	var public := {}
	for e in S["log"]:
		for c in e["changes"]:
			var layer := str(c["layer"])
			if layer == "world":
				if c["new"] == null:
					world.erase(c["key"])
				else:
					world[c["key"]] = c["new"]
			elif layer == "pub":
				public[c["key"]] = c["new"]
			else:
				beliefs.get_or_add(layer.substr(4), {})[c["key"]] = c["new"]
	return {"world": world, "beliefs": beliefs, "public": public}


static func final_view(S: Dictionary) -> Dictionary:
	var beliefs := {}
	for a in S["beliefs"]:
		beliefs[a] = {}
		for k in S["beliefs"][a]:
			beliefs[a][k] = S["beliefs"][a][k]["d"]
	var public := {}
	for k in S["public"]:
		public[k] = S["public"][k]["v"]
	return {"world": S["world"], "beliefs": beliefs, "public": public}


## Kausalfehler: Ursache unbekannt oder später, Ereignis ohne Ursache (außer Anfangsreaktionen und Entscheidungen aus Anfangswissen).
static func causality_errors(S: Dictionary) -> Array:
	var seen := {}
	var out := []
	for e in S["log"]:
		for c in e["causes"]:
			if not seen.has(c):
				out.append("%s: Ursache %s unbekannt oder später" % [e["id"], c])
		seen[e["id"]] = true
	return out


## Erklärt ein Ereignis rückwärts über seine Ursachen. observer = "": vollständig (Systemsicht).
## Sonst nur, was dieser Akteur gesehen hat; Verborgenes wird als Lücke gezählt, nicht gezeigt.
static func explain(S: Dictionary, ev_id: String, observer: String = "") -> Dictionary:
	var by_id := {}
	for e in S["log"]:
		by_id[e["id"]] = e
	var seen: Array = S["seen"].get(observer, []) if observer != "" else []
	var lines := []
	var hidden := 0
	var queue := [ev_id]
	var done := {}
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if done.has(id) or not by_id.has(id):
			continue
		done[id] = true
		var e: Dictionary = by_id[id]
		if observer != "" and not seen.has(id):
			hidden += 1
		else:
			lines.append(describe(e))
		for c in e["causes"]:
			queue.append(c)
	return {"lines": lines, "hidden": hidden, "total": done.size()}


static func describe(e: Dictionary) -> String:
	var parts := []
	for c in e["changes"]:
		if str(c["layer"]) == "world" or str(c["layer"]) == "pub":
			parts.append("%s%s=%s" % ["öffentlich " if str(c["layer"]) == "pub" else "", c["key"], _short(c["new"])])
	var who := str(e["actor"]) if str(e["actor"]) != "" else "Welt"
	var s := "[%s T%d %s] %s: %s" % [e["id"], int(e["tick"]), e["kind"], who, e["rule"]]
	if str(e.get("text", "")) != "":
		s += " – " + str(e["text"])
	if not parts.is_empty():
		s += " → " + ", ".join(parts)
	if e.has("decision"):
		s += " (U=%s)" % str(e["decision"]["u"])
	if not (e["causes"] as Array).is_empty():
		s += " ⟵ " + ", ".join(e["causes"])
	return s


static func _short(v: Variant) -> String:
	if v is float and is_equal_approx(v, roundf(v)):
		return str(int(v))
	return str(v)


## Fingerabdruck eines Laufs: gleiche Eingabe, gleicher Fingerabdruck.
static func fingerprint(S: Dictionary) -> String:
	return JSON.stringify([S["log"], final_view(S)]).sha256_text()
