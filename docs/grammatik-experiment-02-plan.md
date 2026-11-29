# Versuch 02: Generative Tragfähigkeit der Weltgrammatik – Versuchsplan

**Vorab festgelegt am 29. November 2026, vor dem ersten Simulationslauf.** Die Auswertung steht getrennt in `docs/grammatik-experiment-02-auswertung.md`. Dieser Plan wird nach dem Einfrieren nicht mehr geändert. Korrekturen kommen als eigene, gekennzeichnete Reihe in die Auswertung.

**Bezug:** `docs/grammatik-experiment-2026-11.md` (Versuch 01) · Kern `grammatik/kern.gd` (unverändert seit PR #30)

## 0. Eingefroren

| Datei | sha256 |
|---|---|
| `grammatik/kern.gd` (Kern, unverändert seit Versuch 01) | `0d98a981d6fcb6da065d06d3e61e229a3a38b9e82a033258355f3468ccb2f168` |
| `grammatik/vorgang.gd` (Treiber für den Spieler, neu) | `7a4ff0a6fb0ca69e2fee9d74268d2d4e4c103c5c964fa0be59b6b9ee0b2c6e4f` |
| `grammatik/vorgaenge/hof02_linde.json` (Ausgangskonfiguration und Ergebnisgrößen) | `6c215ae59d8f6abf070a43be3ac23af6fb3ec3e776640890e49f8e7c6a71bc10` |
| `tools/hof02_reihen.gd` (Versuchsreihen und Kennzahlen) | `65df3b735090fad170e593d37d7e1049f08cfba41a53fc76e057009b24b45123` |

Vor dem Einfrieren lief nur die Formprüfung (`--pruefen`: Form des Szenarios, jeder gelesene Schlüssel existiert). Sie simuliert nichts. Ergebnis: `FORM_OK`.

## 1. Forschungsfrage

Welche kohärenten, nicht vorbestimmten und spielerisch relevanten Entwicklungen entstehen aus einer minimalen Beschreibung von Akteuren, Interessen, Überzeugungen, Ressourcen und Handlungen? Und welche Voraussetzungen müssen dafür tatsächlich modelliert werden?

## 2. Der Vorgang HOF-02 „Die Linde“ (fiktiv)

Im Innenhof steht eine alte Linde über der Bank, auf der mittags gesessen wird. Ob sie morsch ist, weiß niemand.

| Figur | Rolle | Kennung |
|---|---|---|
| Sie | Sachbearbeiterin im Büro darüber (Spieler) | `spieler` |
| Brehm | Hausdienst, arbeitet im Hof | `brehm` |
| Albers | Fachkraft für Arbeitssicherheit, darf sperren | `albers` |
| Dr. Hanke | Amtsleitung, Budget 6, darf Gutachten bewilligen und fällen lassen | `hanke` |
| Okafor | Personalrat, darf ein Gutachten anfordern | `okafor` |

Es ist kein Verlauf und kein Ausgang hinterlegt. Es gibt keine geplanten Ereignisse, keinen Zufall, keine Sonderregel für einzelne Figuren. Die Akteure unterscheiden sich nur durch Beziehungen (Zuständigkeit, Dienstweg, Anwesenheit), Wissen und Interessen.

### 2.1 Die fünf Ebenen getrennt

**1. Allgemeine Weltregeln** (Feld `schicht: "welt"`, 4 Regeln)

| Regel | Wirkung |
|---|---|
| `verfall` (Taktregel) | Eine morsche Linde verliert je Takt 1 Standfestigkeit. Sehen kann das, wer im Hof ist. |
| `risse` | Bei Standfestigkeit ≤ 1 zeigen sich frische Risse (`linde.akut`). Sehen kann das, wer im Hof ist. |
| `ast_bricht` (Taktregel) | Zeigt die Linde Risse, bricht am Ende des nächsten Takts ein Ast. Ein Verletzter, wenn der Hof weder gesperrt noch abgesperrt ist. Dabei wird öffentlich, dass Gefahr bestand. |
| `stumpf` | Nach dem Fällen wird öffentlich, ob der Baum morsch war. |

Dazu die Regeln des Kerns: Beobachtung, Mitteilung nach Vertrauen, öffentliche Behauptung, Erkundung. Sie gelten unverändert für alle.

**2. Institutionelle und situative Regeln** (`schicht: "institution"`, 4 Regeln, dazu Zuständigkeiten als Beziehungen)

| Regel | Wirkung |
|---|---|
| `aktenkundig` | Steht die Gefahr im öffentlichen Bestand (vor dem Astbruch), gilt sie als aktenkundig. |
| `haftung` | Verletzung bei aktenkundiger Gefahr: Die für die Sperrung zuständige Stelle haftet. |
| `gutachten_ergebnis` (Taktregel) | Ein bewilligtes Gutachten stellt am Ende des Takts öffentlich fest, ob die Linde morsch ist und ob Risse da sind. |
| `glaubwuerdigkeit` | Wer öffentlich etwas behauptet hat, das widerlegt ist, verliert Ansehen (−3). |

Situativ, als Daten:
- Zuständigkeiten: `darf_sperren`, `darf_anfordern`, `darf_bewilligen`, `darf_faellen`, `hausdienst`;
- Dienstwege: `kontakt`;
- Anwesenheit: `im_hof`;
- Baumschutz in der Regel `faellen`: Fällen nur nach Astbruch oder mit bewilligtem Gutachten, das „morsch“ findet;
- Kosten: Gutachten 2 aus dem Budget; Sperren, Fällen und Absperrband machen Arbeit.

**3. Individuelle Interessen und Überzeugungen**

| Akteur | Gewichte (Annahme, Begründung aus der Rolle) |
|---|---|
| Brehm | Verletzte −4; eigene Arbeit −1; Ansehen +1 |
| Albers | Haftung −10 (Rolle: persönliche Verantwortung); Verletzte −2; Hof gesperrt −1 (Beschwerden); Ansehen +1 |
| Hanke | Budget +0,5 je Einheit; Stellplätze +0,5 je Platz (ein gefällter Baum gibt 4 Plätze); Verletzte −3; Ansehen +1 |
| Okafor | Hof gesperrt −2; Linde gefällt −3 (Schatten, Pause); Verletzte −5; Ansehen +1 |
| Spieler | keine Interessen. Der Spieler wählt selbst; die anderen sehen in ihm daher jemanden, der nichts tut (Kernverhalten, siehe Grenzen). Nur in P7 bekommt er Interessen. |

Überzeugungen:
- Allgemeinbekannt: Zustand von Hof, Gutachten und Budget, Zuständigkeiten und Dienstwege.
- Niemandem bekannt: ob die Linde morsch ist (Vorannahme 20 %), ob sie Risse hat (5 %), ihre Standfestigkeit (Vorannahme 3).
- Brehm weiß, dass die Standfestigkeit 3 ist und keine Risse da sind. Er sieht den Verfall, weil er im Hof arbeitet.
- Vertrauen in Mitteilungen 0,6 für alle.

**4. Entscheidungen der Akteure:** Jeder wählt je Takt eine Handlung oder Abwarten, nach dem Kern (U im eigenen Weltbild, Tiefe 1, Informationswert). Allgemeine Handlungen hat jede Person gleich:
- in den Hof gehen;
- sich die Linde ansehen (im Hof);
- jemandem auf dem Dienstweg sagen, die Linde sei gefährlich oder nicht (wahr oder falsch);
- es in der Akte vermerken (öffentlich);
- Absperrband spannen oder abnehmen (im Hof).

Handlungen nach Zuständigkeit: sperren und freigeben, Gutachten anfordern, bewilligen (die Leitung erfährt das Ergebnis vorab), fällen lassen.

**5. Entwicklungen:** Das, was daraus entsteht. Gemessen über die Ergebnisgrößen in `outcome`:
- Zustand des Baums;
- Verletzte;
- Sperre jemals und am Ende;
- Band am Ende;
- Gutachten;
- Haftung;
- aktenkundig;
- widerlegte Behauptung.

### 2.2 Begründung der Ausgangsbedingungen

- **Klein genug** für vollständige Protokolle und eine Suche über Spielerhandlungen (5 Akteure, 19 Regeln). **Groß genug** für einen Interessenkonflikt (Stellplätze gegen Schatten), eine Informationsasymmetrie (nur wer im Hof ist, sieht den Verfall) und eine institutionelle Anreizstruktur (Haftung entsteht durch Aktenkundigkeit, nicht durch Wissen).
- **Eine verborgene Tatsache** (morsch) und eine **natürliche Frist** (drei Takte Verfall, dann ein Takt mit Rissen, dann Bruch). Beides sind Weltgesetze, keine Wendung: Ist der Baum gesund, geschieht nichts davon.
- **Drei Ebenen**, auf denen der Spieler eingreifen kann: Beobachtung (Hof, ansehen), Kommunikation (sagen, vermerken; auch falsch) und Handlung (Band).
- **Bezug zur Welt:** BANK-01 handelt von einer gesperrten Bank; hier ist es eine ungesperrte. Kein gemeinsamer Zustand, keine Figur aus BANK-01 oder der Karriere.

### 2.3 Modellierungsentscheidungen, die schon vorab Schwächen des Kerns umgehen

| Entscheidung | Grund (Befund aus Versuch 01) |
|---|---|
| Gefahr als eigene beobachtbare Größe `linde.akut`; der Bruch hängt an ihr, nicht an Morschheit und Standfestigkeit | Der Kern kann aus Beobachtungen nicht auf Ursachen schließen. Wer nur „morsch“ hört, erwartet keinen Bruch in diesem Takt. |
| Mitteilungen und Vermerke tragen einen gewählten Wert (`?v`), nicht „was ich glaube“ | Ausdrücke in Änderungen werden in der wirklichen Welt ausgewertet. „Sagen, was man glaubt“ würde die Wahrheit übertragen. |
| Bewilligen lässt die Leitung das Ergebnis vorab erfahren | Der Informationswert setzt voraus, dass Erkunden sofort Wissen bringt. |
| Vorannahme Standfestigkeit 3 für alle | Ohne sie läse ein Weltbild 0 und erwartete den Bruch sofort. |

## 3. Bewertungskriterien

Jede Kennzahl wird von `tools/hof02_reihen.gd` berechnet und mit dem Lauf gespeichert.
- **Beobachtbar** heißt: aus dem Protokoll berechnet.
- **Bewertung** heißt: mein Urteil, als solches gekennzeichnet.
- **Schluss** heißt: theoretische Folgerung.

| Kriterium | Messung |
|---|---|
| Emergenz | Zahl der qualitativen Klassen (Baum, verletzt, Sperre, Sperre bleibt, Band bleibt, Gutachten, Haftung, Widerlegung; ohne Zeitpunkte). Für jede Klasse: wie viele Handlungen wie vieler Akteure dazu führten, und ob ein einzelnes Regelfeuer die Klasse festlegt. |
| Kausalität | Kausalfehler 0, Nachspielen gleich, keine Kernfehler; in jedem Lauf |
| Varianz | qualitative Klassen gegen nur zeitlich verschiedene Läufe gleicher Klasse |
| Robustheit | R6: Anteil der Gewichtsänderungen (einzeln ×0, ×2), die die Klasse von R1 erhalten; welche sie ändern |
| Agency | R3 und R7: Läufe mit anderer Klasse als die Vergleichswelt ohne Eingriff, und ob eine Spielerhandlung unter den Ursachen eines ausgangsbestimmenden Ereignisses liegt (`agency.spieler_in_kette`) |
| Epistemische Dynamik | R5, R3 (P1 gegen P0): Ändern sich Entscheidungen von Akteuren (Liste der Handlungen), und ändert sich die Klasse? |
| Spielerische Qualität | Zahl der Möglichkeiten des Spielers in Takt 1; ob dieselbe Strategie in „basis“ und „gesund“ zu verschiedenen Klassen führt (Unsicherheit aus Verborgenem); Anteil der R7-Läufe mit unveränderter Klasse; Anteil der Ausgangskette, den der Spieler gesehen hat; Gleichstandsentscheidungen. Dazu ein gekennzeichnetes Urteil aus eigenem Spielen über die Oberfläche. |
| Modellierungsökonomie | Regeln je Ebene, Entitäten, Beziehungen, Gewichte, Vorannahmen, Zeilen; qualitativer Vergleich mit BANK-01 (Produktionsweise, nicht Überlegenheit) |
| Generalisierbarkeit | Einordnung jeder Regel: allgemein (wortgleich in einem anderen Vorgang verwendbar) oder situativ |

## 4. Versuchsreihen

Gegenüber R1 ändert jeder Lauf genau eine Größe. Ausnahmen: R7 ist eine Suche, R8 vergleicht die Entscheidungslogik.

| Reihe | Läufe |
|---|---|
| R1 | Grundwelt (morsch), Spieler wartet immer (P0) |
| R2 | R1 dreimal wiederholt |
| R3 | Spielerstrategien P1 bis P7, je in der Grundwelt und in „gesund“ |
| R4 | einzelne Ausgangsbedingungen: `gesund`, `kurz_vor_bruch` (Standfestigkeit 1), `kein_budget`, `keine_haftung`, `ohne_baumschutz`; je mit P0 und P4 |
| R5 | entfernte Information: `brehm_nicht_im_hof`, `kein_dienstweg_brehm_albers`, `kein_vermerk`; je mit P0 und P4 |
| R6 | jedes Gewicht jedes Akteurs einzeln ×0 und ×2, mit P0 (15 Gewichte, 30 Läufe) |
| R7 | Gegenbeispielsuche. Grundwelt: jede einzelne Spielerhandlung in Takt 1, 2 oder 3; außerdem nach „in den Hof gehen“ in Takt 1 jede einzelne Handlung in Takt 2 oder 3. „gesund“: jede einzelne Handlung in Takt 1. Gesucht wird nach Stillstand (keine Handlung anderer), Dauersperre, Fehlern, Gleichständen, Klassen, die nur ein Eingriff erreicht. |
| R8 | Tiefe 0 für alle (keine Vorausschau auf andere), mit P0 und P4 |

Die Strategien:

| Strategie | Takt: Handlung |
|---|---|
| P0 | – (wartet) |
| P1 Hinsehen | 1: in den Hof |
| P2 Warnen ohne Wissen | 1: Vermerk „gefährlich“ |
| P3 Hinsehen und melden | 1: Hof; 3: Albers sagen „gefährlich“ |
| P4 Hinsehen und vermerken | 1: Hof; 3: Vermerk „gefährlich“ |
| P5 Band | 1: Hof; 3: Absperrband |
| P6 Entwarnen | 1: Vermerk „nicht gefährlich“ |
| P7 Spieler als Akteur | Der Kern wählt für den Spieler mit Interessen: Verletzte −5, Ansehen +1 |

Die Strategien sind fest. Sie hängen nicht davon ab, was der Spieler sieht. Damit sind sie in beiden Welten gleich und kausal vergleichbar. Ein Mensch würde nach dem Gesehenen handeln; dafür gibt es die spielbare Oberfläche.

## 5. Erwartbare Grenzen (vorab)

Diese Erwartungen stammen aus Versuch 01. Sie betreffen die Grenzen des Kerns, keinen gewünschten Verlauf.

1. **Kurzsichtigkeit:** Vorsorge, die erst nach dem laufenden Takt wirkt, sieht niemand voraus. Erwartung: Gutachten werden selten oder nie angefordert. Gesperrt wird erst, wenn der Bruch im selben Takt erwartet wird.
2. **Kein Schluss vom Zeichen auf die Ursache:** Wer Risse sieht oder von ihnen hört, folgert nicht, dass die Linde morsch ist.
3. **Den Spieler sehen die anderen als untätig.** Ihre Vorausschau rechnet nicht mit ihm.
4. **Gleichstände** entscheidet die Regelreihenfolge (Abwarten zuerst). Das kann Entwicklungen tragen.
5. **Laufzeit:** Tiefe 1 mit fünf Akteuren und bis zu 13 Möglichkeiten kann langsam sein.
6. **Kein Widerruf, keine Wiederholung derselben Mitteilung mit Wirkung:** Die Mischung nach Vertrauen nähert sich mit jeder gleichen Mitteilung der Sicherheit. Das kann wiederholtes Sagen belohnen.

## 6. Erfolg, Scheitern, Abbruch

**Erfolg** (positiver Befund zur Forschungsfrage). Alle folgenden gelten:
- **E1:** Über R1, R3, R4, R5 entstehen mindestens drei qualitative Klassen. Mindestens eine davon folgt aus mindestens drei Handlungen von mindestens zwei Akteuren.
- **E2:** In der Grundwelt führen mindestens zwei Spielerstrategien (R3 oder R7) zu einer anderen Klasse als R1. In diesen Läufen liegt eine Spielerhandlung in der Ursachenkette des Ausgangs.
- **E3:** Kausalität in jedem Lauf vollständig, kein Kernfehler.
- **E4:** R2 hat denselben Fingerabdruck wie R1.
- **E5:** Mindestens eine Strategie führt in „basis“ und „gesund“ zu verschiedenen Klassen.

**Scheitern** (negativer Befund), wenn E1 oder E2 nicht gilt. Ebenso, wenn R1 und alle R3-Läufe in der Grundwelt Stillstand zeigen (keine Handlung anderer), oder wenn Unterschiede nur Zeitpunkte betreffen.

**Teilbefund:** wenn E1 bis E5 gelten, aber die Robustheit (R6) gering ist: Mehr als die Hälfte der einzelnen Gewichtsänderungen ändert die Klasse von R1, oder alle erhalten sie (dann tragen die Gewichte nichts).

**Abbruch** einer Reihe, wenn:
- ein Lauf länger als 120 s dauert;
- ein Kernfehler auftritt („keine Ruhe“);
- sich zeigt, dass der Vorgang ohne Kernänderung nicht ausführbar ist.

Ein Abbruch wird dokumentiert, die Reihe nicht stillschweigend verkleinert.

## 7. Integration

- Die Oberfläche `grammatik/vorgang_ansicht.tscn` spielt HOF-02 mit dem Treiber.
- Erreichbar ist sie nur, wenn der Versuch eingeschaltet ist. Dafür reicht eins von beiden: das Startargument `--versuch-hof02` oder die Datei `user://versuche.cfg` mit `hof02=true`. Dann zeigt der Flur einen zusätzlichen Knopf.
- Ohne Einschaltung ist der Flur unverändert. BANK-01, `world_core/`, `karriere_kern/` und der Grammatik-Kern bleiben unberührt. Es wird nichts gespeichert.
