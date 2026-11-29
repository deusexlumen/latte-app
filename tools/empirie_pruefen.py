# PURPOSE: Prüft die Fallrekonstruktionen gegen Schema und Quellenregister (grammatik/empirie/schema.md). Kein Modellbezug.
# Aufruf: python3 tools/empirie_pruefen.py   -> EMPIRIE_OK oder Fehlerliste
import json, glob, sys, os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
reg = json.load(open(os.path.join(root, "grammatik/empirie/quellenregister.json")))
ok_ids = {q["id"] for q in reg["quellen"] if q.get("abruf") == "ok"}
gesperrt = ["BER", "Flughafen", "Atom", "Fukushima", "Irak", "Iraq", "Chilcot", "Horizon", "Fujitsu", "Flint"]
ARTEN = {"zustand","akteur","beziehung","information","ueberzeugung","regel","ressource","option","entscheidung","folge","widerspruch","unbekannt","ableitung"}
KLASSEN = {"dokumentiert","akteursaussage","ableitung","widerspruechlich","unbekannt"}
err, n = [], 0
for f in sorted(glob.glob(os.path.join(root, "grammatik/empirie/faelle/*.json"))):
    d = json.load(open(f)); seen = set()
    text = json.dumps(d, ensure_ascii=False)
    for g in gesperrt:
        if g in text: err.append(f"{d['fall']}: erwähnt gesperrten Prüffall ({g})")
    for ep in d["episoden"]:
        for a in ep["aussagen"]:
            n += 1; i = a.get("id")
            if i in seen: err.append(f"{i}: doppelt")
            seen.add(i)
            if a.get("art") not in ARTEN: err.append(f"{i}: art {a.get('art')}")
            if a.get("klasse") not in KLASSEN: err.append(f"{i}: klasse {a.get('klasse')}")
            if a.get("klasse") != "unbekannt" and not a.get("quellenzeit"): err.append(f"{i}: quellenzeit fehlt")
            if a.get("art") in ("ueberzeugung",) and not a.get("akteur"): err.append(f"{i}: akteur fehlt")
            if not a.get("belege"): err.append(f"{i}: keine Belege")
            for b in a.get("belege", []):
                if b.get("quelle") not in ok_ids: err.append(f"{i}: Quelle {b.get('quelle')} nicht im Register oder nicht abgerufen")
                if not b.get("stelle"): err.append(f"{i}: Stelle fehlt")
print("\n".join(err) if err else f"EMPIRIE_OK {n} Aussagen")
sys.exit(1 if err else 0)
