# Empirische Prüfung der Modellgrammatik: Pkw-Maut, Wirecard, TARP

**Stand:** 29. November 2026 · **Kern:** `grammatik/kern.gd`, unverändert (sha256 `0d98a981…`)

**Dateien:**

| Teil | Ort |
|---|---|
| Quellenkatalog | `docs/empirie/quellenkatalog-2026-11.md` |
| Quellenregister | `grammatik/empirie/quellenregister.json` |
| Rekonstruktionen | `grammatik/empirie/faelle/*.json` (Schema `grammatik/empirie/schema.md`) |
| Einzelstimmen TARP | `grammatik/empirie/tarp_abstimmungen.json` |
| Abdeckungsmatrix | `grammatik/empirie/abdeckung.json` |
| Gegenbeispiele | `grammatik/empirie/gegenbeispiele/*.json`, `tools/empirie_gegenbeispiele.gd` |
| Tests | `test/test_empirie.gd`, `tools/tests/empirie.test.ts` |

Kennzeichnung: **[Quelle]** belegt in der Rekonstruktion (Aussage-ID), **[beobachtet]** Ausgabe des Kerns, **[Schluss]** meine Folgerung.

## Ergebnis in fünf Sätzen

1. **Repräsentation trägt** in allen 14 Mechanismen; nur zwei brauchen einen Umweg. Fehlende Darstellbarkeit ist nicht das Problem.
2. **Die Entscheidungslogik trägt nicht:** In 6 von 14 Mechanismen kann die belegte Entscheidung strukturell nicht aus dem verfügbaren Wissen hervorgehen, in einem weiteren nur über einen Umweg, in einem nur mit Rechenzeiten, die praktisch nicht gehen. Die Ursachen lassen sich auf **vier strukturelle Lücken** zurückführen: Schluss aus Beobachtungen, Bewertung über den laufenden Takt hinaus, eine reihenfolgeunabhängige Zusammenführung von Hinweisen, Regeln als veränderlicher Zustand.
3. Die größte Lücke ist der **fehlende Schluss aus Beobachtungen**. Ihn belegen vier Banken bei Wirecard (K8), die Behörde, die Warnungen als Angriff deutet (K10), und die Befunde aus Versuch 02 (Risse ohne Schluss auf Morschheit).
4. **Ein belegter Verlauf entsteht von selbst:** Die Herkunft einer Information geht über eine vertraute Stelle verloren (Wirecard → Staatsanwaltschaft → BaFin, K7).
5. **Drei Mechanismen sind mangels Evidenz nicht prüfbar** (Motiv der Kündigungsgründe, umstrittenes Angebot, Gründe der 58 Stimmwechsel). Einer scheitert nur an der Rechenzeit (435 Abgeordnete).

## 1. Integrität und Auswahl

**Reihenfolge:**

| Schritt | Commit |
|---|---|
| Quellen geladen und Fundstellen gelesen | – |
| Rekonstruktion geschrieben, ohne den Kern zu öffnen | – |
| Formprüfung (48 Aussagen) | – |
| **Einfrieren** | `9395a1c` |
| erst danach: Modellabgleich und Gegenbeispiele | später |

Die sha256 der Rekonstruktionen prüft `tools/tests/empirie.test.ts` bei jedem CI-Lauf.

**Gesperrte Prüffälle:** BER, Atomausstieg, Irak, Horizon und Flint wurden nicht geöffnet. Der Test prüft, dass sie in den Rekonstruktionen nicht vorkommen.

**Episoden:**

| Fall | Episode | Warum |
|---|---|---|
| Pkw-Maut | M-E1 Vertragsschluss 30.12.2018 vor dem Urteil | Entscheidung mit belegtem Wissensstand, Warnungen, Fristen, umstrittenem Angebot |
| Pkw-Maut | M-E2 Kündigung am Tag des Urteils mit zwei Gründen | Wahl mit Haftungsfolge, Briefe wörtlich im Bericht |
| Wirecard | W-E1 Fax der StA, Leerverkaufsverbot (15.–18.2.2019) | Informationskette mit Vermerken und getrennten Wissensständen |
| Wirecard | W-E2 Banken lesen Verbot und Testat als Entlastung | vier unabhängige Zeugenaussagen zum selben Schluss |
| TARP | T-E1 29.9. abgelehnt, 3.10. angenommen | Einzelstimmen amtlich, vollständig ausgezählt |

**Ausgeschlossen, mit Grund:**
- Koalitionsverhandlungen, Gesetzgebung und Vertragsverletzungsverfahren der Maut: für die gewählten Entscheidungen mittelbar.
- Schiedsverfahren: nicht öffentlich.
- Wirecard-Lobbying, politische Verantwortung, Geheimdienste: umstritten oder unvollständig.
- TARP-Umsetzung: Die einzige erreichbare Quelle belegt den Entscheidungsweg nicht.
- Begründungen einzelner Abgeordneter im Congressional Record: nicht ausgewertet.

**Nicht erreichbar:**
- EUR-Lex (leere Antwort).
- MWP-Gutachten (Verbindung abgebrochen, HTTP 503). Dessen Randnummern sind nicht verwendet.
- CRS R41427 und congress.gov (Bot-Abfrage).
- FT-Artikel (Bezahlschranke).

**Seitenzahlen:** gedruckte Seiten der Berichte, geprüft an den Marken „– N –“. Statutes at Large für P.L. 110-343.

## 2. Rekonstruktion (Kurzfassung, Einzelheiten in den JSON-Dateien)

**Pkw-Maut [Quelle]**
- Vertragsschluss am frühestmöglichen Tag, dem 30.12.2018 (M1-01, M1-02).
- Das Ministerium setzte das Risiko eines negativen Urteils mit „bis zu 15 Prozent“ an. Das ist eine Akteursaussage vom Juli 2019 über einen früheren Zeitpunkt (M1-03).
- Öffentliche Warnungen am 19. und 20.12.2018; Urteil zur Jahresmitte 2019 erwartet (M1-05).
- Die Ladung zu den Schlussanträgen lag zwei Tage vor Vertragsschluss im Haus. Die Leitung erfuhr am 2.1.2019 davon (M1-06): Verfügbarkeit und Empfang getrennt belegt.
- Ein Angebot der Betreiber, mit der Unterzeichnung zu warten, ist **widersprüchlich** belegt (M1-08).
- Die Leitung gab „noch 2018“ vor, obwohl rechtlich kein Termin galt (M1-10).
- Die finanziellen Folgen einer Kündigung allein aus ordnungspolitischen Gründen wurden vorher nicht untersucht (Ausschuss, M1-11).
- Kündigung am Tag des Urteils mit einem zusätzlichen Leistungsgrund (M2-01). Nach der dargestellten Vertragslage entfällt mit ihm die Entschädigung; die Verknüpfung ist **Ableitung**, kein belegtes Motiv (M2-02).

**Wirecard [Quelle]**
- Am 15.2.2019 kam ein Fax der StA: Wirecard werde erpresst, eine Short-Attacke stehe bevor; als glaubhaft eingestuft, vertraulich (W1-02).
- Die Information ging auf die Aussage eines Wirecard-Vertreters zurück. Die entscheidende Mitarbeiterin der BaFin kannte den Vermerk nicht und zweifelte nicht, „zumal diese Wertungen von einer Staatsanwaltschaft kamen“ (W1-03, W1-04).
- Leerverkaufsverbot am 18.2.2019 (W1-08); zugleich DPR-Prüfung und Strafanzeige gegen Journalisten (W1-09).
- Vier Banken nennen Verbot, Ermittlungen und Testat als Gründe, die Vorwürfe für ausgeräumt zu halten (W2-01 bis W2-04).
- Bewertung der Koalitionsfraktionen: Die Testate zerstreuten Vorwürfe (W2-05). Eine gemeinsame Bewertung aller Fraktionen gibt es nicht (W2-07).

**TARP [Quelle]**
- 29.9.2008: 205 zu 228 abgelehnt (T1-01); Dow −777,68 Punkte (T1-02, Presse).
- Die Abstimmung blieb 40 Minuten offen, zwei Abgeordnete wechselten (T1-03).
- Ryan: „I want this thing to pass, but I want you to vote for it, not me“ (T1-04).
- Die Schuldzuweisung um Pelosis Rede ist widersprüchlich (T1-05).
- Senat 74 zu 25 (T1-07). Das Gesetz stuft die Ermächtigung (250/350/700 Mrd., 15-Tage-Missbilligung) und hebt die Einlagensicherung an (T1-08, T1-09).
- 3.10.: 263 zu 171 (T1-11). Eigene Auszählung: 58 wechselten von Nein zu Ja, einer umgekehrt (T1-12).
- **Warum sie wechselten, ist unbekannt** (T1-13).

## 3. Abdeckungsmatrix

| ID | Mechanismus | Repr. | Trans. | Entsch. | Emergenz | Art der Abweichung |
|---|---|---|---|---|---|---|
| K1 | Bindung vor angekündigter Information | ja | ja | **nein** | – | strukturell |
| K2 | im Haus verfügbar, nicht verarbeitet | ja | ja | ja | – | keine |
| K3 | Wahl der Kündigungsgründe mit Haftungsfolge | ja | ja | ? | – | Evidenz fehlt |
| K4 | widersprüchliche Aussagen über ein Angebot | ja | – | ? | – | Evidenz fehlt |
| K5 | selbst gesetzte Frist | ja | ja | Parameter | – | Parameter unbekannt |
| K6 | Risiko nicht tragbar | Umweg | ja | Umweg | – | strukturell (schwach) |
| K7 | Herkunftsverlust über vertraute Stelle | ja | ja | ja | **ja** | keine |
| K8 | Maßnahme als Beleg gelesen | ja | ja | **nein** | **nein** | strukturell |
| K9 | widersprechende Hinweise gewichten | ja | **nein** | **nein** | – | strukturell |
| K10 | Warnung als Angriff gedeutet | ja | ja | **nein** | – | strukturell |
| K11 | Scheitern trotz Präferenz für Annahme | ja | ja | **nein** | **nein** | strukturell |
| K12 | Annahme nach Änderung der Vorlage | Umweg | **nein** | ? | ? | strukturell + Evidenz |
| K13 | 435 Abstimmende | ja | ja | Rechenzeit | Rechenzeit | Implementierung |
| K14 | Abstimmung offen halten | ja | ja | **nein** | – | strukturell |

„?“ heißt: nicht beurteilbar mangels Evidenz. „–“ heißt: Die Ebene stellt sich nicht.

**Nicht als Nachweis gezählt:** Die Kubakrise, Watergate und die Maut aus Versuch 01 codieren historische Ergebnisse über gewählte Gewichte und Regeln. Nach der Vorgabe dieses Auftrags ist das kein Nachweis generativer Tragfähigkeit und wird hier nicht verwendet.

## 4. Minimale Gegenbeispiele [beobachtet]

Aufruf: `godot --headless --path . --script res://tools/empirie_gegenbeispiele.gd -- --skalierung` → `GEGENBEISPIELE_OK`.

| | Aufbau | Kern tut | Empirie |
|---|---|---|---|
| GB1 | 85 % Rechtsgültigkeit, Urteil in Takt 3, Bindung jetzt oder später | bindet in Takt 3, vor dem Urteil (2,5 statt 8,5), verliert 40 | K1: Warten hätte Information gebracht (M1-05, M1-10) |
| GB2 | Dokument geht ein, Leitung kann lesen | liegt vor, wird nicht gelesen (kein Informationswert) | K2: darstellbar, kein Defizit |
| GB3 | Partei (Vertrauen 0,3) oder neutrale Quelle (0,9) → Mittler (0,9) → Aufsicht | Mittler 0,44 bzw. 0,92; Aufsicht in beiden Fällen 0,92 | K7: entspricht W1-03/W1-04 |
| GB4 | Aufsicht erlässt Verbot, Bank sieht es | Bank bleibt bei 0,4 | K8: Banken lasen es als Entlastung |
| GB5 | Presse (0,6) und Testat (0,9) widersprechen sich | 0,08 oder 0,62, je nach Reihenfolge | K9: Gewichtung, nicht Reihenfolge |
| GB6 | 5 Abstimmende, Annahme +5, eigene Ja-Stimme −1 | null Ja-Stimmen bei Tiefe 0, Tiefe 1 und Gewicht 15 | K11: 205 Ja-Stimmen ohne Mehrheit, dann 263 |
| GB7 | Handlung „Gesetz beschließen“ erzeugt eine Regel | Formfehler „unbekannte Änderung“ | K12: Sec. 115 schafft gestufte Befugnisse |
| GB8 | Abstimmung mit 3, 5, 7, 9 Personen, Tiefe 1 | 5, 22, 70, 173 ms (etwa kubisch) | K13: 435 Abstimmende |

## 5. Falsifikation und Verallgemeinerung [Schluss]

| Defizit | Mit vorhandenen Mitteln auflösbar? | Gemeinsamer Mechanismus | fallspezifisch? |
|---|---|---|---|
| K8, K10 | nein. Eine Szenario-Regel „Verbot ⇒ Bank glaubt Entlastung“ hätte den Ausgang codiert, genau das ist verboten | **A: Schluss aus Beobachtungen** (Wahrscheinlichkeit einer beobachteten Handlung je nach verborgenem Zustand). Auch Versuch 02 (Risse → morsch) und Watergate (Senatoren) gehören dazu | nein |
| K1 | teilweise: sofortige Erkundung (GB1, Variante) entscheidet richtig, entspricht aber nicht der Quelle | **B: Bewertung über mehrere Takte** mit verzögerter Information. Dazu gehören auch die Maut in Versuch 01 und das nie angeforderte Gutachten in Versuch 02 | nein |
| K9 | nein (Reihenfolge steckt in der Mischregel) | **C: kommutative, quellengewichtete Zusammenführung.** Dazu gehört auch Klasse F in Versuch 02: Wiederholung erzeugt Gewissheit | nein |
| K12 | Umweg: vorab deklarierte, freischaltbare Regeln. Generativ unzureichend, weil der Inhalt eines Gesetzes in der Verhandlung entsteht | **D: Regeln als Zustand** | nein |
| K11, K14 | nein | **B** und verbindliche Zusagen (**E**). Ob E aus B folgt, ist offen | eher allgemein |
| K6 | Umweg | nicht-linearer Nutzen | schwach |
| K13 | nein | Implementierung (Aggregation oder Stichprobe statt vollständiger Vorausschau) | nein |

**Kleinste hinreichende Erklärung** [Schluss]: Zwei Mechanismen, A (Schluss aus Beobachtungen) und B (mehr als ein Takt), erklären fünf der acht strukturellen Abweichungen (K1, K8, K10, K11, K14), dazu die Befunde aus Versuch 01 und 02. C (K9) und D (K12) sind eigenständig und nicht auf A oder B zurückzuführen. K6 betrifft die Form des Nutzens.

**Bestätigung, die nicht als solche zählt:** K7 (Herkunftsverlust) entsteht von selbst. Der Kern könnte aber auch das Gegenteil nicht erzeugen. Dass er hier „richtig“ liegt, folgt aus einer Lücke, nicht aus Ausdrucksstärke.

## 6. Hypothesen für Versuch 03 (falsifizierbar)

| | Hypothese | Prüfung | Widerlegt, wenn |
|---|---|---|---|
| H1 | Eine allgemeine Schlussregel, also Bayes-Aktualisierung über ein Beobachtungsmodell P(beobachtete Änderung \| verborgener Zustand) als Teil jeder Regel, erzeugt K8 und K10 **ohne** fallspezifische Regel | GB4, eine Variante zu W-E2 und HOF-02 (Risse → morsch) mit demselben Kern | für einen Fall eine eigene Likelihood gebraucht wird, die das Ergebnis vorgibt, oder GB3 seinen belegten Verlauf verliert |
| H2 | Eine Bewertung über k Takte (k ≥ 2) mit Ankunftszeit für Information lässt GB1 abwarten und das Gutachten in HOF-02 vorkommen, bei gleichen Gewichten | GB1, HOF-02 R1 | GB1 bei k = 2 weiter vor dem Urteil bindet oder sich die Klassen von HOF-02 nicht ändern |
| H3 | Eine reihenfolgeunabhängige Zusammenführung (Log-Odds nach Glaubwürdigkeit, Wiederholung derselben Quelle zählt einmal) beseitigt GB5 und Klasse F aus Versuch 02, ohne K7 zu verlieren | GB3, GB5, HOF-02 R5 | Reihenfolge in GB5 weiter mehr als 0,05 ausmacht oder GB3 nicht mehr 0,92/0,92 ergibt |
| H4 | B allein (ohne Zusagen) erzeugt in GB6 eine Mehrheit, sobald die eigene Stimme mit Wahrscheinlichkeit > 0 den Ausschlag geben kann | GB6 mit k = 2 | null Ja-Stimmen bleiben; dann ist E (Zusagen) ein eigener fehlender Mechanismus |
| H5 | Regeln als Zustand (Hinzufügen und Entziehen von Befugnissen als Änderung) sind nötig, sobald Gesetzgebung Inhalt eines Vorgangs ist | gesperrter Prüffall Atomausstieg 2011 (Gesetz ändert Laufzeiten) | sich der Prüffall vollständig mit vorab deklarierten, freischaltbaren Regeln darstellen lässt |
| H6 | Der Rechenaufwand der Vorausschau wächst etwa wie n³; für n > 20 braucht es Aggregation | GB8 bis n = 15 | Aufwand bei n = 15 unter 1 s bleibt |

Alle Hypothesen sind zuerst an den Entwicklungsfällen zu prüfen. Die fünf gesperrten Fälle bleiben für die Übertragbarkeit (H1 bis H5) unberührt, bis H1 bis H4 entschieden sind.

## 7. Grenzen dieser Untersuchung

- **Genannte Akteure:** Je Fall wurden nur die Akteure rekonstruiert, die in den gewählten Stellen vorkommen. Interne Abläufe von StA, BMVI oder Fraktionen sind nicht modelliert.
- **Wirecard, Erster Teil:** Pressewiedergabe, nicht Feststellung (W2-06 trägt einen Hinweis).
- **TARP, Gesetzestext:** Die Unterschiede zwischen der abgelehnten und der angenommenen Fassung sind nur aus der Presse und dem Endgesetz belegt, die Vorfassungen nicht eingesehen. Wer zwischen den Abstimmungen welche Änderung erhielt, ist unbekannt.
- **Gegenbeispiele:** Sie zeigen Verhalten des Kerns unter gewählten Zahlen. Die Zahlen sind keine Kalibrierung an historischen Ergebnissen, sondern die kleinsten Werte, die den Mechanismus zeigen.
