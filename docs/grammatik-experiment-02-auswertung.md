# Versuch 02: Generative Tragfähigkeit – Auswertung

**Stand:** 29. November 2026 · **Plan:** `docs/grammatik-experiment-02-plan.md` (eingefroren in `d023882`) · **Ergebnisse:** `grammatik/vorgaenge/hof02_ergebnisse.json` · **Werkzeuge:** `tools/hof02_reihen.gd` (eingefroren, Korrektur K1), `tools/hof02_verteilt.gd`

Kennzeichnung: **[beobachtet]** aus Protokoll oder Kennzahl, **[Bewertung]** mein Urteil, **[Schluss]** theoretische Folgerung.

## Ergebnis in fünf Sätzen

1. **Teilbefund nach Plan.** E1, E3, E4 und E5 sind erfüllt. **E2 (Agency) ist nicht erfüllt**: In der Grundwelt ändert nur eine Spielerstrategie die Klasse des Ausgangs (das Absperrband, P5), verlangt waren zwei. Nach Abschnitt 6 des Plans ist das ein **negativer Befund zur Agency**. [beobachtet]
2. Es entstehen **sechs qualitativ verschiedene Ausgänge**, keiner ist als Verlauf hinterlegt. Der häufigste ist eine **Verantwortungsdiffusion**: Ein Akteur vermerkt die Gefahr, ohne sie zu glauben, der andere erwartet daraufhin, dass dieser sperrt. Es kommt zu einem Verletzten, und gehaftet wird, weil der eigene Vermerk die Gefahr aktenkundig gemacht hat. [beobachtet]
3. Die Diffusion entsteht aus der **Vorausschau** (Tiefe 1) und ihrer festen Unterstellung, andere glaubten den öffentlichen Bestand. Ohne Vorausschau (R8, Tiefe 0) spannt der Hausdienst selbst das Band, und niemand wird verletzt. [beobachtet]
4. **Ohne Information wird es besser**: Arbeitet der Hausdienst nicht im Hof oder gibt es keine Vermerke, wird gesperrt und niemand verletzt. Ursache ist wiederholtes, unbegründetes Warnen der Leitung, das sich durch die Mischregel des Kerns zu fast sicherer Überzeugung aufsummiert. [beobachtet] Ein Fehler der Mischregel, kein plausibles Verhalten. [Bewertung]
5. **Spielbar nur eingeschränkt:** Ein Takt mit Tiefe 1 und fünf Akteuren dauert bis zu 36 s. Das Abbruchkriterium (120 s je Lauf) beendete die Reihen R3, R6 und R7 vorzeitig. [beobachtet]

## 1. Integrität

| Schritt | Commit | Inhalt |
|---|---|---|
| Einfrieren | `d023882` | Plan, Szenario, Treiber, Werkzeug mit sha256; vorher nur Formprüfung |
| K1 | `1b59d16`, `5d9b7a8` | Laufzeitfehler im Werkzeug, vor jedem Ergebnis: Gleichstandszählung las beim Abwarten des Spielers ein fehlendes Feld. Ausschluss jetzt über die Kennung des Spielers. Mein erster Korrekturversuch ersetzte auch eine zweite, gleichlautende Zeile (Parse-Fehler, kein Lauf), danach wiederhergestellt. Unterschied zum eingefrorenen Stand: genau eine Bedingung. |
| K2 | `ebf5e57` | Plan sagt „Abbruch **einer Reihe**“, das Werkzeug brach **alle** Reihen ab. Umgesetzt nach dem Plan: Die betroffene Reihe endet, die übrigen laufen weiter. Läufe einer abgebrochenen Reihe, die parallel schon fertig waren, stehen getrennt unter `nach_abbruch` und zählen für keine Kriterien. |
| Kern, Szenario | – | unverändert (`0d98a981…`, `6c215ae5…`), Test `test_frozen_files_are_unchanged` |

Gewichte und Regeln wurden nach dem ersten Lauf nicht geändert. Neustarts nach einem Neustart des Arbeitsprozesses setzten die gespeicherten Teilergebnisse fort.

## 2. Kennzahlen [beobachtet]

130 Läufe geplant, 95 ausgeführt: 34 im Plan, 61 nach einem Abbruchpunkt. 35 Läufe entfielen, weil ihre Reihe abgebrochen war.

| Reihe | Abbruch | im Plan |
|---|---|---|
| R1, R2, R4, R5, R8 | – | vollständig (1, 3, 10, 6, 2) |
| R3 | R3-basis-P7 (Spieler als Akteur): 138 s | 7 von 14 |
| R6 | erster Lauf (Brehm, Gewicht Verletzte ×0): 195 s | 1 von 30 |
| R7 | R7-basis-T1-sagen(brehm,true): 127 s | 4 von etwa 60 |

In allen 95 Läufen:
- keine Kausalfehler, kein Kernfehler „keine Ruhe“;
- jeder Lauf aus dem Protokoll nachgespielt gleich dem Endzustand;
- R2 dreimal mit demselben Fingerabdruck wie R1 (`adee9475…`).

Laufzeit 36–195 s je Lauf mit Tiefe 1, 0,4 s mit Tiefe 0.

**Ausgangsklassen im Plan (R1, R3, R4, R5):**

| Klasse | Läufe | Wie sie entsteht (Protokoll) |
|---|---|---|
| A Ast gebrochen · verletzt · nie gesperrt · Haftung → gefällt | R1, R2, R3 P1–P4, P6, P7, R4 kurz_vor_bruch, kein_budget, R5 kein_dienstweg | T1 Albers vermerkt „gefährlich“ ohne Wissen (U 0 gegen −0,1). T3 Brehm weiß von den Rissen und wartet (alle Möglichkeiten −1: Er erwartet, dass Albers ihrem Vermerk glaubt und sperrt). Albers glaubt 5 % und sperrt nicht. Bruch, Verletzung, Haftung über den eigenen Vermerk; Hanke lässt fällen (Stellplätze) |
| B Ast gebrochen · unverletzt · Band bleibt | R3 P5 | Spieler spannt das Band in T3 |
| C steht · unverletzt | R4 gesund | Albers vermerkt auch hier; nichts bricht |
| D wie A ohne Haftung | R4 keine_haftung | dieselbe Diffusion, nur ohne Haftungsregel |
| E gefällt ohne Astbruch · unverletzt | R4 ohne_baumschutz | Hanke fällt in T1 für Stellplätze |
| F Ast gebrochen · unverletzt · gesperrt | R5 brehm_nicht_im_hof, kein_vermerk; R6 Brehm Verletzte ×0 | Hanke sagt Albers in T1, T2, T3 „gefährlich“, ohne es zu glauben; Albers' Überzeugung steigt 0,05 → 0,62 → …; T2 sperrt sie, T4 gibt sie frei, Hanke fällt |

## 3. Kriterien nach Plan

| | Befund |
|---|---|
| E1 Emergenz | **erfüllt**: sechs Klassen; F entsteht aus sechs bis sieben Handlungen dreier Akteure, A aus dem Zusammenspiel von Albers' Vermerk, Brehms Erwartung und der Haftungsregel |
| E2 Agency | **nicht erfüllt**: In der Grundwelt ändert nur P5 die Klasse. P3 (Albers warnen) und P4 (Vermerk) bleiben in A. P4 war gar nicht ausführbar, weil Albers schon vermerkt hatte (in sechs P4-Läufen „nicht möglich“). Außerhalb des Plans (`nach_abbruch`) ändern nur das Band und eine Entwarnung („Behauptung widerlegt“) die Klasse. |
| E3 Kausalität | erfüllt (alle 95) |
| E4 Wiederholung | erfüllt |
| E5 Unsicherheit | erfüllt: dieselbe Strategie (P0, P4) gibt in „gesund“ C, in der Grundwelt A |
| Robustheit | nicht beurteilbar im Plan (R6 nach dem ersten Lauf abgebrochen). Nach Abbruch liefen 15 weitere: 11 behalten A, 3 wechseln zu F, einer zu D. |

## 4. Bewertung der Forschungsfrage

**Was entsteht** [beobachtet, Schluss]:
- **Verantwortungsdiffusion mit Rückschlag.** Ein vorsorglicher Vermerk soll die Zuständigkeit verschieben. Er erzeugt die Haftung, die er vermeiden sollte. Das Ergebnis ist von keiner Regel vorgegeben; die Haftungsregel kennt nur „aktenkundig und verletzt“.
- **Alarm durch unbegründetes Wiederholen.** Wer wiederholt warnt, ohne zu wissen, erzeugt fast sichere Überzeugung beim Empfänger.
- **Interessenkonflikt, ausgetragen über Regeln.** Ohne Baumschutz fällt die Leitung einen kranken Baum, bevor er bricht. Mit Baumschutz fällt sie ihn, sobald es erlaubt ist.
- **Erwartung schlechter als Unwissen.** Tiefe 1 schadet hier; Tiefe 0 rettet.

**Welche Voraussetzungen tragen** [Schluss]: Getragen werden die Ausgänge von vier Dingen:
1. der Trennung von Welt, Überzeugung und öffentlichem Bestand;
2. der Haftung als Regel über den öffentlichen Bestand;
3. der Anwesenheit als Beziehung, die Beobachtung steuert;
4. der Vorausschau.

Interessen tragen weniger, als zu erwarten war: In R6 behalten elf von fünfzehn Gewichtsänderungen den Ausgang.

**Was es nicht trägt** [Bewertung]:
- **Agency.** Der Spieler kann warnen, so viel er will. Die anderen rechnen ihn als untätig (Kernverhalten), und sein Wort wiegt wie jedes andere. Nur eigenes Handeln am Ort wirkt.
- **Die zwei häufigsten Entwicklungen** hängen an Eigenschaften des Kerns, die als Defizite benannt waren: feste Theorie des Geistes und eine Mischregel, die Wiederholung belohnt. Sie sind plausibel als Satire auf Ämter, aber nicht aus Beobachtung abgeleitet.
- **Gleichstände** entscheiden viel: 16 Entscheidungen mit Gleichstand allein in R1. Abwarten gewinnt sie.
- **Spielerische Qualität:** Die Oberfläche zeigt nur Wissen des Spielers, die Aufklärung am Ende die ganze Kette; das trägt. Die Wartezeit von bis zu 36 s je Takt nicht. [Bewertung]

**Unterscheidung der Defizite**

| Ebene | Befund |
|---|---|
| Weltgrammatik | keine neue Lücke; alles war ausdrückbar |
| Entscheidungslogik | feste Unterstellung des Wissens anderer (A), Mischregel nicht idempotent (F), Gleichstände, Ein-Takt-Horizont (kein Gutachten in 95 Läufen), Spieler als Untätiger modelliert |
| Szenariomodellierung | P4 ausgehebelt durch die Bedingung „anderer Wert als öffentlich“; Mitteilungen ohne Kosten |
| Darstellung | Rechenzeit verhindert flüssiges Spiel; die Ursachen der Entwicklungen sind nur in der Aufklärung sichtbar, im Spiel nicht |

**Vergleich mit BANK-01** [Bewertung, kein Überlegenheitsurteil]:
- BANK-01 sind 1297 Zeilen Fallsteuerung und 263 Zeilen Inhalt, mit acht hinterlegten Übergängen (T-01 bis T-08), die je ein Ziel haben.
- HOF-02 sind 172 Zeilen Daten mit 19 Regeln, ohne Übergang zu einem Ergebnis.
- HOF-02 erzeugt Ausgänge, die niemand geschrieben hat. Dafür fehlt ihm, was BANK-01 trägt: Texte, Dokumente, Figuren mit Stimme, verlässliche Wirkung von Spielerhandlungen.
- Die Ausgangsbedingungen sind zu verschieden für einen belastbaren Vergleich.

**Generalisierbarkeit:**

| Teil | Einordnung |
|---|---|
| Treiber, `sagen`, `vermerk`, `hof_gehen`, `ansehen`, `glaubwuerdigkeit`, `aktenkundig` und `haftung` als Muster | allgemein |
| Baum, Verfall, Risse, Gutachten, Stellplätze | situativ |

## 5. Integration

- Die Oberfläche `grammatik/vorgang_ansicht.tscn` ist spielbar, wenn der Versuch eingeschaltet ist: Startargument `--versuch-hof02` oder `user://versuche.cfg` mit `[versuche] hof02=true`.
- Ohne Einschaltung ist der Flur unverändert (Test).
- BANK-01, `world_core/`, `karriere_kern/` und der Kern sind nicht geändert.
- Nichts wird gespeichert, kein Deployment.
- Über die Oberfläche gespielt habe ich nicht: Ohne Bildschirm gibt es nur den Test, der die Ansicht startet, einen Takt spielt und prüft, dass die Wahrheit nicht in der Akte des Spielers steht.

## 6. Nächste Versuchsreihe (nicht durchgeführt)

Eine gekennzeichnete Reihe B mit jeweils genau einer Änderung wäre sinnvoll:
- Tiefe 0 für alle als Grundlage;
- oder Kosten für Mitteilungen;
- oder eine idempotente Mischregel.

Die letzte Option ändert den Kern; das ist Sache von Versuch 03 (siehe `docs/empirie/bericht-2026-11.md`, Hypothese H3).
