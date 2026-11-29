# Versuch 03: Generative Grenzen – Versuchsplan

**Vorab festgelegt am 29. November 2026, vor jeder Implementierung einer Kernänderung und vor jedem Lauf.** Auswertung getrennt in `docs/grammatik-experiment-03-auswertung.md`. Spätere Änderungen an diesem Plan, an den Prüffällen oder am Werkzeug stehen als Korrektur K… in der Auswertung, mit Commit, und gelten nicht rückwirkend als geplant.

**Basis:** Branch `versuch-03-generative-grenzen` ab `a99345f`. Das ist der Kopf von PR #31 nach dem Merge von `main` (PR #29, Mertens-Probe); der Merge war nötig, um Konflikte in CLAUDE.md und SESSION_NOTES.md zu lösen. PR #31 ist nicht gemergt; der PR von Versuch 03 zielt auf dessen Branch.

**Referenz:** `grammatik/kern.gd` bleibt unverändert (sha256 `0d98a981…`). Versuch 03 arbeitet mit einer Kopie `grammatik/v3/kern3.gd` mit drei Schaltern. Alle Schalter aus ergibt dasselbe Verhalten wie die Referenz.

**Gesperrt bleiben:** BER, Atomausstieg, Irak, Horizon, Flint. Die eingefrorenen Rekonstruktionen (`grammatik/empirie/faelle/`) werden nicht verändert.

## 1. Kritische Prüfung der Ausgangsbefunde

Klassen für jede behauptete Grenze:
- **S** strukturelle Unmöglichkeit;
- **P** unzureichende Parametrisierung;
- **I** fehlende Ausgangsinformation;
- **A** ungeeignete Ausführungssemantik;
- **F** Implementierungsfehler;
- **R** rechnerische Unpraktikabilität.

| Befund | Bisherige Behauptung | Vorab-Einschätzung (zu prüfen in R0) | Widerlegungsversuch mit unverändertem Kern |
|---|---|---|---|
| GB1/K1 Abwarten | S (Entscheidung) | A: Die Grammatik kann alles darstellen, die Bewertung endet aber am Takt | F1-Variante `bedingt`: bedingte Bindung als Handlung plus Weltregel |
| GB4/K8 Schluss aus Handlung | S | A oder S | F2-Variante `offenlegung`: allgemeine Weltregel, die den Beobachtern die Überzeugung der Handelnden mitteilt |
| GB5/K9 Reihenfolge | S | A (Aktualisierungsoperator); Reihenfolge kann legitim sein | F4-Variante `einmal_flag` (Quelle spricht nur einmal); Unterscheidung Reihenfolge, Wiederholung, Revision |
| GB6/K11 Abstimmung | S | P und/oder R: null Ja-Stimmen können aus der Gleichheit aller Gewichte folgen | F5: Tiefe 1 bis 4; Variante `positionen` (Positionswert der eigenen Stimme) |
| GB7/K12 Regeln als Zustand | S | widerlegbar: Befugnisse und Grenzen als Weltwerte und Beziehungen | F6: Beschluss, Stufe, Widerruf ohne neue Regel |
| GB8/K13 Skalierung | R | R | Messung in F5 je Tiefe |

## 2. Hypothesen und konkurrierende Erklärungen

| | Hypothese | Konkurrierende Erklärung |
|---|---|---|
| H-W (gemeinsame Wurzel) | Schluss aus Handlungen (A) und Bewertung über mehrere Takte (B) sind **keine neuen Bestandteile der Grammatik**. Beide sind Verwendungen des vorhandenen Weltbild-Simulators: rückwärts (welche Überzeugung erklärt die beobachtete Wahl?) und vorwärts (k Runden). | A und B brauchen je eigene Grundannahmen oder Operationen (etwa vom Autor gesetzte Likelihoods, Diskontierung) |
| H-C (unabhängig) | Die Evidenzintegration (C) ist ein eigener Operator und folgt weder aus A noch aus B | C ist ein Spezialfall von A: Mitteilungen als Handlungen gedeutet |
| H-D (redundant) | Regeln als Zustand (D) ist **redundant**: Befugnisse sind mit Beziehungen und Weltwerten darstellbar | D ist nötig |
| H-P (Abstimmung) | Null Ja-Stimmen in GB6 sind eine Frage der Parameter (P), keine strukturelle Grenze | Strukturell: auch mit Tiefe und Positionswert entsteht keine Ja-Stimme |
| H-AG (Agency in HOF-02) | Der fehlende Spielereinfluss liegt an der Mischregel (X3 ändert ihn) | liegt an der Schlussbildung (X2) / an keinem der beiden (H-AG0) |

## 3. Die drei Schalter (Semantik vor der Implementierung festgelegt)

Alle stehen in `options`; Standard ist aus.

**X1 `x_horizont: k`** (ganze Zahl ≥ 1, Standard 1)
- Nach der ersten Runde der Rechnung (eigene Handlung, Reaktionen, Antworten der anderen, Ende des Takts) laufen in der Rechnung k − 1 weitere Takte.
- In jedem dieser Takte wählt jeder Akteur, auch der Rechnende selbst, mit `choose` und Resthorizont k − r + 1.
- Bewertet wird die Interessenänderung am Ende der letzten Runde. Es gibt keine Diskontierung und keinen neuen Parameter außer k.
- Information, die in der Rechnung bekannt wird (etwa öffentliche Feststellung), erreicht das Weltbild wie sonst auch; wird über einen unsicheren Wert verzweigt, ist der Wert in jedem Zweig fest.

**X2 `x_inferenz: true`** (Handlungen als stillschweigende Mitteilungen)
- **Auslöser:** eine wirkliche Handlung (`kind = action`, keine Rechnung) von j, deren Regel keine `tell`-, `publish`- oder `learn`-Änderung hat. Ausdrückliche Mitteilungen tragen ihren Inhalt schon.
- **Wer:** jede Beobachterin i ≠ j.
- **Was geprüft wird:** jeder Schlüssel k, über den i unsicher ist (Verteilung mit mehr als einem Wert) und den j's Wahl in i's Weltbild gelesen hat (Gründe von `choose`).
- **Wie:** Für jeden Wert v prüft i, ob j im Zustand **vor** der Handlung bei Überzeugung k = v (in i's Weltbild) dieselbe Handlung gewählt hätte. Ist genau ein Wert verträglich, wirkt das wie eine Mitteilung von j an i, „k = v“, mit dem Vertrauen τ(i, j) und dem gerade geltenden Aktualisierungsoperator.
- **Keine Folgerung**, wenn mehrere oder kein Wert verträglich sind.
- **Protokoll:** Die Folgerung ist ein Ereignis `inference` mit der Handlung als Ursache, sichtbar für i.
- **Grundannahme:** Andere wählen nach U mit den Interessen, die das Szenario angibt. Diese Annahme gilt bei Vorausschau ohnehin. Neue Operation: keine; neue Zustandsgröße: keine.
- **Bekannte Grenze vorab:** Die Rechnung der Akteure sieht Folgerungen anderer nicht voraus; Untätigkeit wird nicht gedeutet.

**X3 `x_integration: true`** (quellenbezogene Zusammenführung)
- **Zustand:** Jede Überzeugung führt eine **Grundlage**, nämlich die Verteilung bei der letzten eigenen Beobachtung, Erkundung oder am Anfang. Dazu kommt ein **Zeugenbuch**: je Quelle die letzte Aussage (Wert, τ).
- **Aktualisierung:** Eine Mitteilung oder öffentliche Behauptung ersetzt den Eintrag ihrer Quelle; eine neue Aussage derselben Quelle ist eine Revision, keine zusätzliche Evidenz. Die Überzeugung ist dann
  P(u) ∝ Grundlage(u) · Π_Quellen [τ, wenn Aussage = u; sonst (1 − τ)/(n − 1)],
  mit n = Zahl der Werte in Träger ∪ Aussagen.
- **Beobachtung und Erkundung** setzen Grundlage und Zeugenbuch zurück (Punktwert).
- **Fehlt eine Grundlage** (keine Vorannahme), gilt die Mischregel der Referenz. Das ist bekannt und protokolliert.
- **Legitime Pfadabhängigkeit bleibt:** Was eine Quelle später sagt, ersetzt, was sie früher sagte; Beobachtungen setzen zurück.
- **Neue Zustandsdimension:** Zeugenbuch und Grundlage je Überzeugung. Neue Operation: keine (ersetzt die Mischregel).

**D (Regeln als Zustand)** wird nicht implementiert, solange F6 auf dem unveränderten Kern gelingt (H-D).

## 4. Prüffälle (`grammatik/v3/faelle/`, abstrakt und fallunabhängig)

| Fall | Zweck | Varianten |
|---|---|---|
| F1 `f1_abwarten` | Abwarten auf angekündigte Information | basis (gilt nicht), `gilt`, `bedingt` (R0-Umweg) |
| F2 `f2_signal` | Schluss aus einer Handlung | basis (Handelnde glaubt x falsch, x ist wahr), `uninformativ` (Kontrolle), `offenlegung` (R0-Umweg) |
| F3 `f3_herkunft` | Kontrolle: Herkunftsverlust über Mittler | basis, `neutral` |
| F4 `f4_evidenz` | Reihenfolge, Wiederholung, Revision, unabhängige Quellen | basis (P wahr τ 0,6, dann Q falsch τ 0,9), `umgekehrt`, `einzeln`, `einzeln_falsch`, `wiederholung` (P dreimal), `revision` (P sagt wahr, dann falsch), `unabhaengig` (P und R je wahr τ 0,6), `einmal_flag` (R0-Umweg) |
| F5 `f5_abstimmung` | Mehrheitsbildung | basis (Tiefe 0), `tiefe1` … `tiefe4`, `positionen`, `positionen_tiefe1` |
| F6 `f6_befugnis` | Befugnis als Zustand | basis |
| F7 | HOF-02 bei Tiefe 0 (wie R8): Handlungsspielraum | Spieler wartet; jede einzelne Spielerhandlung in Takt 1, 2 oder 3; nach „in den Hof“ in Takt 1 jede einzelne Handlung in Takt 2 oder 3; Welten basis und `gesund` |
| F8 Regression | Szenarien aus Versuch 01, Gegenbeispiele GB1–GB6, F1–F6, HOF-02 Tiefe 0 (P0, P4) | jeweils alle Varianten |

## 5. Versuchsreihen

| Reihe | Kern | Inhalt |
|---|---|---|
| R0 | Referenz `kern.gd` | Widerlegungsversuche aus Abschnitt 1, F1–F6 mit allen Varianten |
| R1 | kern3, alles aus | F8: Fingerabdrücke gleich der Referenz |
| R2 | X1 allein (k = 2, 3) | F1–F4, F6; F7 mit k = 2 |
| R3 | X2 allein | F1–F4, F6, F7 |
| R4 | X3 allein | F1–F4, F6, F7 |
| R5 | X2 + X3 | F1–F4, F7 |
| R6 | X1(k=2) + X2 + X3 | F1–F4, F7 |
| R7 | jede Variante aus R2–R6 | Kausalität und Nachspielen in jedem Lauf; Laufzeit; Verhalten der Prüfungen aus Versuch 01 (nur berichtet, nicht als Ziel) |

## 6. Kriterien

**R1 Regression (muss gelten):** In F8 sind die Fingerabdrücke von kern3 (alles aus) und Referenz gleich. Gilt das nicht, ist kern3 fehlerhaft; das wird behoben und als Korrektur dokumentiert.

**X1:**
- **Erfolg:** In F1 basis bindet sich der Akteur bei k = 2 und bei k = 3 nie. In F1 `gilt` bindet er sich erst nach der Bekanntgabe (erste Bindung ≥ Takt 4) und hat am Ende Nutzen 10.
- **Widerlegt:** bei k = 3 eine Bindung vor der Bekanntgabe in einer der beiden Welten.
- **Unabhängigkeit:** X1 ändert die Endüberzeugungen in F2 bis F4 nicht.

**X2:**
- **Erfolg**, alle drei Bedingungen zugleich:
  1. In F2 basis sinkt die Überzeugung der Beobachterin über x um mindestens 0,1 unter ihre Vorannahme 0,4, also in Richtung der Überzeugung der Handelnden, obwohl x wahr ist (kein Durchsickern der Wahrheit).
  2. In F2 `uninformativ` bleibt sie bei 0,4 (±10⁻⁶).
  3. In F3 bleibt die Gleichheit der Endüberzeugung der Aufsicht zwischen basis und `neutral` erhalten.
- **Widerlegt**, wenn eine der drei Bedingungen nicht gilt.

**X3:**
- **Erfolg**, alle Bedingungen zugleich:
  1. |F4 basis − F4 `umgekehrt`| ≤ 0,05.
  2. F4 `wiederholung` = F4 `einzeln` (±10⁻⁶).
  3. F4 `revision` = F4 `einzeln_falsch` (±10⁻⁶).
  4. F4 `unabhaengig` > F4 `einzeln` + 0,01.
  5. F3: Aufsicht in basis und `neutral` gleich.
- **Widerlegt**, wenn eine Bedingung nicht gilt.

**Kombinationen (R5, R6):** Die Erfolgsbedingungen jedes enthaltenen Schalters gelten weiter. Gilt eine nicht, ist das eine Wechselwirkung und wird berichtet.

**H-W:** gestützt, wenn X1 und X2 ohne neue Operation und ohne neue Zustandsdimension auskommen (Zählung im Code) und die Erfolgsbedingungen erfüllen. Widerlegt, wenn einer von beiden eine neue Operation, eine neue Zustandsdimension oder vom Autor gesetzte Größen über k bzw. τ hinaus braucht.

**H-C:** gestützt, wenn X2 allein F4 nicht verändert und X3 allein F2 nicht in die Richtung von X2 verschiebt.

**H-D:** gestützt, wenn F6 auf der Referenz durchläuft und gilt: Die Ausführung kauft bis zur Grenze 2, nach der Stufe bis 4, und nach dem Widerruf nicht mehr.

**H-P:**
- gestützt, wenn F5 `positionen` auf der Referenz Ja-Stimmen erzeugt;
- strukturell, wenn auch `tiefe2` bis `tiefe4` keine Ja-Stimme erzeugen;
- wird bei `tiefeN` eine Mehrheit erreicht, ist die Grenze R oder A.

Die Zahl 205 aus der Rekonstruktion ist kein Ziel und wird nicht verwendet.

**H-AG:** Gemessen wird die Zahl der Strategien in F7 (Grundwelt), deren Klasse von der des wartenden Spielers abweicht, je Schalter. Es gibt keine Schwelle, berichtet wird beobachtet.

## 7. Ressourcen und Abbruch

- **Abbruch:** Ein Lauf über 300 s beendet seine Reihe; fertige Läufe bleiben stehen.
- **Kernfehler:** „keine Ruhe“ oder Kausalfehler gelten als Befund, nicht als Abbruch.
- **Tiefe:** F5 läuft bis höchstens Tiefe 4. Ein Lauf über 300 s beendet die Tiefenreihe.
- **HOF-02 mit Tiefe 1** gehört nicht zum Versuch: Ein Lauf dauert dort schon ohne Schalter 90 s und mehr.
- **Gemessen** wird die Laufzeit jedes Laufs.

## 8. Nicht Teil des Versuchs

- keine Änderung an `grammatik/kern.gd`, an Versuch 01/02, an den Rekonstruktionen oder an HOF-02;
- keine Freigabe von HOF-02 im Flur;
- keine Kalibrierung an historischen Endzuständen.

## 9. Eingefroren (sha256)

| Datei | sha256 |
|---|---|
| `grammatik/kern.gd` | `0d98a981d6fcb6da065d06d3e61e229a3a38b9e82a033258355f3468ccb2f168` |
| `grammatik/v3/faelle/f1_abwarten.json` | `a220d4891b6fa63ae759657c82638d127e1bbf9c554120d0dc4710f00e949d27` |
| `grammatik/v3/faelle/f2_signal.json` | `200678618ee01087830784bce85dd24125399c0985f0c3eb3dcb2219e577470e` |
| `grammatik/v3/faelle/f3_herkunft.json` | `672cb6e788f409a2c46f05126a12180971bb0559f7211c71ddabe970caa5a70e` |
| `grammatik/v3/faelle/f4_evidenz.json` | `355d69771a2d2ef0c47bcfc4bd51be7db91c446fa84da7cfd11891e5ff098ee4` |
| `grammatik/v3/faelle/f5_abstimmung.json` | `78fe146308fd7b60f05f164a48ed1fa1afdf35c5b3bd975650fe534331c4519b` |
| `grammatik/v3/faelle/f6_befugnis.json` | `97a94fc85113675bca7894ad99cdbca36809fd65635f97af94558e9a9239d377` |
| `tools/v3_reihen.gd` | `d998e8f4830c088c1a1c96f5e265ab856357efd2966e6219bd713a589ccedecf` |
