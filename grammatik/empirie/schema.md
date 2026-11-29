# Schema der Fallrekonstruktionen (`grammatik/empirie/faelle/*.json`)

Die Rekonstruktion ist **unabhängig von der Modellgrammatik**. Sie benutzt keine Begriffe des Kerns (Schicht, Regel im Sinn von `grammatik/kern.gd`, Gewicht). Sie wurde eingefroren, bevor der Modellabgleich begann (siehe `docs/empirie/bericht-2026-11.md`, Abschnitt Integrität).

```
{ "fall", "auswahl" (warum diese Episoden, was ausgeschlossen ist),
  "episoden": [ { "id", "titel", "aussagen": [ Aussage, … ] } ] }
```

**Aussage**

| Feld | Pflicht | Inhalt |
|---|---|---|
| `id` | ja | eindeutig im Fall |
| `art` | ja | `zustand`, `akteur`, `beziehung`, `information`, `ueberzeugung`, `regel`, `ressource`, `option`, `entscheidung`, `folge`, `widerspruch`, `unbekannt`, `ableitung` |
| `aussage` | ja | Wortlaut der Rekonstruktion; Zitate in Anführungszeichen |
| `klasse` | ja | `dokumentiert` (Tatsache in Akte, Gesetz, Protokoll oder Feststellung), `akteursaussage` (Zeugenaussage, Selbstdarstellung, Presseaussage einer Person), `ableitung` (Schluss der Rekonstruktion oder einer bewertenden Stelle; `akteur` nennt, wessen Schluss), `widerspruechlich` (gegensätzliche Belege), `unbekannt` (benannte Lücke) |
| `akteur` | bei Überzeugungen und Ableitungen | wessen Überzeugung, wessen Schluss |
| `ereigniszeit` | wenn bekannt | wann es geschah |
| `verfuegbar_ab` | bei Informationen, wenn bekannt | `{fuer, zeit}`: ab wann für wen verfügbar. Verfügbar heißt nicht empfangen und nicht verarbeitet; wo Empfang oder Verarbeitung belegt sind, steht es in der Aussage. |
| `quellenzeit` | ja, außer bei `unbekannt` | wann die Quelle entstand (Rückschau ≠ Gleichzeitigkeit) |
| `belege` | ja | `[{quelle, stelle}]`, `quelle` aus `quellenregister.json` (nur `abruf: ok`), `stelle` nach der Seitenkonvention des Registers |
| `hinweis` | nein | Einschränkungen der Belegkraft |

Nichts Fehlendes wird ergänzt. Was die Quellen nicht hergeben, steht als `unbekannt`. Keine rückwirkende Allwissenheit: Überzeugungen und Optionen werden mit dem Wissensstand ihrer Zeit beschrieben, spätere Erkenntnisse nur als `folge` oder `ableitung` mit Quellenzeit.
