# Grammatik politischer Wechselwirkungen: experimenteller Kern

**Stand:** 29. November 2026 · **Code:** `grammatik/kern.gd`, `grammatik/szenarien/*.json`, `test/test_grammatik.gd`, `tools/grammatik_lauf.gd` · **Bezug:** Spezifikation 0.1 Kap. 5, 7, 15.3, 16; `world_core/`; `docs/karriere-versuch-2026-11.md`

Kennzeichnung: **[gerechnet]** automatisch geprüft (Test oder Prüfung im Szenario), **[gelesen]** Ausgabe des Werkzeugs selbst gelesen, **[Quelle]** in der genannten Quelle nachgelesen.

## Ergebnis in fünf Sätzen

1. Ein Kern aus **einer Grundoperation** (Zuweisung eines Schlüssels in einer von drei Schichten: Welt, Überzeugung eines Akteurs, öffentlicher Bestand) und **Regeln (Muster, Bedingung, Änderung)** reicht für alle drei geprüften historischen Mechanismen. Der Graph ist dabei eine Sicht auf den Schlüsselraum, keine eigene Grundstruktur.
2. Die vorgeschlagene Entscheidungsfunktion **U = Σ w·E[Δx | a] − C ist in ihrer wörtlichen Form nicht hinreichend.** Drei fehlende Eigenschaften sind durch Gegenbeweis belegt: Reaktionen der Welt im Erwartungswert, Antworten anderer Akteure, Informationswert. Mit diesen drei Ergänzungen bleibt die Formel, die Erwartung wird aber im eigenen Weltbild gerechnet.
3. Mit **unverändertem Kern** (eingefroren in Commit `e3b00fd`) treffen beim unabhängigen Fall Pkw-Maut 6 von 7 vorab festgelegten Erwartungen ein. Die siebte scheitert an einer benannten Grenze: Der Kern sieht nicht über den laufenden Takt hinaus.
4. Insgesamt stehen 25 Prüfungen in den Szenarien, davon 4 vorab festgelegte Erwartungen, die der Lauf **widerlegt** hat. Sie bleiben mit Befund stehen. Dazu kommen 3 ausdrücklich nachträgliche Prüfungen. Alle Läufe sind reproduzierbar, aus dem Protokoll nachspielbar und kausal geschlossen. **[gerechnet]**
5. Ehrlichkeit, Schweigen und Lüge entstehen aus derselben Akteursdefinition unter verschiedenen Bedingungen. Es gibt keinen Persönlichkeitstyp im Kern. **[gerechnet]**

## 1. Bestandsaufnahme

Ein „Ausschusslabor“ unter diesem Namen gibt es im Repo nicht (gesucht in Code, Docs, Branches). Ausschuss-Mechanik gibt es an zwei Stellen: der Widerlegung im Ausschussraum (`cases/bank_01/bank_widerlegung.gd`, E2) und dem Karriere-Kern (`karriere_kern/`, Ausschussvorsitz, Gutachten). Geprüft und übernommen:

| Vorhanden | Übernommen als | Nicht übernommen, weil |
|---|---|---|
| `world_core/amt_world.gd`: Operationen `set/inc/append/erase`, Ereignis mit `caused_by`, `replay`, `causality_errors` | Ereignis mit Änderungen und Ursachen, Nachspielen, Kausalprüfung | Die Fallsteuerung ist dort handgeschriebener GDScript-Code je Fall (`handle(tx)`). Für eine Grammatik müssen Regeln Daten sein. `caused_by` wird dort von Hand gesetzt, hier aus den gelesenen Werten abgeleitet. |
| Spezifikation 5.1/16.1: Realität, institutionelle Behauptung und Spielerwissen getrennt | die drei Schichten über **einem** Schlüsselraum | – |
| `karriere_kern/`: Aktenlage und Fundament getrennt, Figuren lesen nur die Akte | öffentlicher Bestand gegen Welt; Akteure entscheiden nach Überzeugung | Die Figurenregeln sind dort fest programmiert. |

**Isoliert:** Neuer Ordner `grammatik/`. Keine bestehende Datei geändert außer Dokumentation (diese Datei, Notizen, CLAUDE.md-Verweis). Kein Autoload, keine Szene, keine Oberfläche, kein Spielstand.

## 2. Das Modell

### 2.1 Zustand

S = (W, B, P) über einem Schlüsselraum K:

- **W: K → Wert**, die Welt. Schlüssel: `@id` (Entität und Typ), `id.attr` (Eigenschaft), `typ(a,b)` (Beziehung). V, E und X der Ausgangshypothese sind also Teilmengen desselben K.
- **Bᵢ: K → Verteilung**, die Überzeugung von Akteur i, je Schlüssel eine endliche Verteilung `[[Wert, p], …]` mit Herkunft (Ereignis).
- **P: K → (Wert, Behauptender, Ereignis)**, der öffentliche Bestand.

Was ein Akteur am Anfang weiß, ist ausdrücklich: Allgemeinbekanntes (`common`), die eigenen Eigenschaften und Beziehungen, ausdrückliche Überzeugungen, sonst die Vorannahme (`priors`) oder nichts. Niemand liest W direkt.

### 2.2 Die eine Grundoperation

`assign(Schicht, k, v)`: Schlüssel k bekommt in Welt, Überzeugung oder öffentlichem Bestand den Wert v (`null` entfernt). Jede Zuweisung steht mit altem und neuem Wert im Ereignis. Alle weiteren Änderungen sind Abkürzungen:

| Abkürzung | Zurückgeführt auf |
|---|---|
| `set`, `add` | eine Zuweisung in W |
| `move` (Ressource übertragen) | zwei Zuweisungen in W mit Erhaltung der Summe, begrenzt auf den Bestand |
| `link`, `unlink` (Beziehung) | Zuweisung von `typ(a,b)` |
| `spawn`, `remove` (Entität) | Zuweisung von `@id` und aller `id.*`, beim Entfernen auch der Beziehungen |
| `tell` (Information übertragen) | Zuweisung in B des Hörers: Mischung aus alter Verteilung und Gesagtem nach Vertrauen τ |
| `publish` (öffentlich behaupten) | Zuweisung in P und in B aller anderen nach Vertrauen |
| `learn` (erkunden) | Zuweisung in B des Handelnden mit dem Wert aus W |
| Beobachtung | Zuweisung in B jedes Beobachters mit dem neuen Weltwert |

Test `test_derived_operations_reduce_to_assignment`: Übertragung erhält die Summe, Entfernen löscht Eigenschaften und Beziehungen, jede protokollierte Änderung ist eine Zuweisung. **[gerechnet]**

**Kleinster Satz:** eine Operation. Die fünf Grundoperationen der Hypothese sind ableitbar. Eine Unterscheidung bleibt nötig, und sie ist keine Operation: die **Schicht**. Ohne sie ließe sich Lüge, Verdacht und Aktenlage nicht von der Welt trennen.

### 2.3 Regeln r = (M, C, Δ)

- **M**, Muster: Atome `["is", ?x, Typ]`, `["rel", Typ, ?a, ?b]`, `["actor", ?x]`, `["in", ?v, [Werte]]`, `["ne", ?x, ?y]`. Ergebnis: alle Bindungen.
- **C**, Bedingung: kleine Ausdruckssprache (Lesen aus W, P, B; Arithmetik; Logik; `count`/`sum` über ein Muster für Mehrheiten).
- **Δ**, Liste von Änderungen wie oben.
- Wer auslöst:
  - mit `"by": ?a` eine **Handlung**, die ein Akteur wählt;
  - ohne `by` eine **Reaktion** der Welt (Institution, Physik), die feuert, wenn C wahr *wird* (steigende Flanke), bis Ruhe herrscht. Wiederholte gleiche Lagen vermehren keine Ereignisse (Spezifikation 7.3);
  - mit `"every": "tick"` eine **Taktregel**, die am Ende jedes Takts wirkt, solange C gilt (laufende Lasten, Fristen).

Handlung und Reaktion sind dieselbe Struktur. Sie unterscheiden sich nur darin, wer zwischen den passenden Bindungen auswählt.

### 2.4 Akteure

Die Wahl von i in S:

> U_i(a) = E_{w ∼ B_i}[ Σ_j w_ij · (x_j(T_d(a, w)) − x_j(w)) ] − C_i(a)

- **Weltbild:** Die Rechnung läuft auf einem Zustand derselben Form, dessen Welt aus Bᵢ besteht. Anderen unterstellt i das Öffentliche, das Allgemeinbekannte und deren eigene Eigenschaften. Danach bewertet i diese Eigenschaften so, wie i sie glaubt.
- **Erwartung:** Liest die Rechnung einen unsicheren Schlüssel, verzweigt sie über seine Werte (lazy, höchstens 8 offene Schlüssel gleichzeitig).
- **T_d(a, w):** a ausführen, Reaktionen bis zur Ruhe, bei Tiefe d ≥ 1 die besten Antworten der anderen (jeweils mit Tiefe d−1 in deren Weltbild), dann das Ende des Takts.
- **Informationswert:** Für eine Handlung, die einen unsicheren Schlüssel k erkunden lässt, gilt U(a) + Σ_v p(v)·max U(·|k=v) − max U(·).
- **Abwarten** ist immer eine Möglichkeit und gewinnt bei Gleichstand. Auch das wird mit Alternativen und Gründen protokolliert (Zurückhaltung als Entscheidung).

Interessen sind Gewichte auf Schlüssel der Welt oder des öffentlichen Bestands (`pub:k`). Es gibt keine Typen wie ehrlich oder opportunistisch.

### 2.5 Ablauf

Der Ablauf ist deterministisch, ohne Zufall. Anfangsreaktionen; dann je Takt jeder Akteur einmal in fester Reihenfolge (wählen, ausführen, Reaktionen); dann die Taktregeln. Unvorhersehbarkeit kommt aus verborgener Information, nicht aus Würfeln.

## 3. Prüfung der Ausgangshypothese

| Hypothese | Befund |
|---|---|
| S(t) = (V, E, X) als attributierter Graph | **Vereinfacht.** Ein Schlüsselraum mit drei Schichten genügt; V, E, X sind Schlüsselformen. Der Graph ist eine Sicht für Muster. |
| r = (M, C, Δ) | **Bestätigt**, mit einer Ergänzung: Wer zwischen Bindungen wählt (Akteur, Welt, Takt). |
| Fünf Grundoperationen | **Auf eine reduziert** (Zuweisung je Schicht), Abschnitt 2.2. |
| Uᵢ(a) = Σ wᵢⱼ·Eᵢ[Δxⱼ \| a] − Cᵢ(a) | **In wörtlicher Form widerlegt** für drei Mechanismen. Erhalten mit drei Ergänzungen. |

Die drei Gegenbeweise, alle mit demselben Kern und nur einem Schalter im Szenario:

1. **Nur unmittelbare Wirkung** (`horizon: direct`, die wörtliche Formel): In der Kubakrise macht niemand ein Angebot, der Konflikt bricht aus. Ein Angebot ändert für den Anbietenden unmittelbar nichts. Variante `kuba_1962/ohne_vorausschau`. **[gerechnet]**
2. **Reaktionen ja, Antworten anderer nein** (Tiefe 0): Ebenfalls kein Angebot, ebenfalls Konflikt. Kooperation braucht die Erwartung, dass der andere annimmt. Variante `kuba_1962/ohne_antwort`. **[gerechnet]**
3. **Ohne Informationswert:** Erkunden kostet etwas und ändert keine Weltgröße, also U < 0. Ein unsicherer Anleger prüft nie und investiert nie. Mit Informationswert prüft er erst (Wert 5, Kosten 1) und investiert dann. Ist er sicher, prüft er nicht. Test `test_information_gathering_needs_the_value_of_information`. **[gerechnet]**

Offenlegung und Zurückhaltung brauchen keine eigene Ergänzung. Ihr Wert entsteht aus Reaktionen der Welt auf den öffentlichen Bestand, also aus Ergänzung 1. Beispiel: Senatoren reagieren auf den Bestand, nicht auf die Wahrheit.

## 4. Akteursmodell ohne Persönlichkeitstypen

Ein Zeuge mit genau einer Definition: Interesse am öffentlichen Bestand einer ihn belastenden Tatsache (−3) und an seinem Ansehen (+1). Die Welt hat drei allgemeine Regeln: Prüfung (stellt den wahren Wert fest), Glaubwürdigkeit (Ansehen −5 bei widerlegter Behauptung), Missachtung (Ansehen −4 je Takt, wenn vorgeladen und geschwiegen). **[gerechnet]**

| Bedingung | U(schweigen) | U(wahr) | U(falsch) | Verhalten |
|---|---|---|---|---|
| vorgeladen, niemand prüft | −4 | −3 | 0 | **lügt** |
| vorgeladen, Prüfung droht | −4 | −3 | −8 | **sagt die Wahrheit** |
| nicht vorgeladen, Prüfung droht | 0 | −3 | −8 | **schweigt** |

Die Werte stimmen mit der Handrechnung überein (`tools/grammatik_lauf.gd`, Probelauf **[gelesen]**).

## 5. Historische Funktionsprüfung

Für jeden Fall stehen der zu prüfende Mechanismus, die vorab festgelegten Erwartungen, die Quellen und die Annahmen in der Szenario-Datei selbst (`mechanism`, `checks`, `sources`, `assumptions`). Geprüft wird, ob der Mechanismus mit den allgemeinen Regeln entstehen kann. Ob das Ergebnis exakt nachgebildet wird, ist nicht das Kriterium. Gewichte sind Annahmen und keine Messungen. Belegt sind nur die Richtungen, die in den Quellen stehen.

### 5.1 Kubakrise 1962 (`kuba_1962.json`): erfolgreiche Kooperation

**Mechanismus M-K:** Eine Einigung entsteht, wenn ein Zugeständnis, das öffentlich zu teuer wäre, außerhalb des öffentlichen Bestands bleiben kann.

**Quellen [Quelle]:**
- FRUS 1961–1963, Bd. XI, Dok. 96 (Memorandum R. Kennedy an Rusk, 30.10.1962): öffentliche Bedingungen Abbau gegen Invasionsverzicht; offiziell „no quid pro quo“, die Türkei sei Sache der NATO.
- J. G. Hershberg, „Anatomy of a Controversy“, National Security Archive, mit Dobrynins Telegramm vom 27.10.1962: Abzug der Jupiter-Raketen nur als geheime Verständigung; „die größte Schwierigkeit für den Präsidenten ist die öffentliche Erörterung der Türkei-Frage“; erste maßgebliche Bestätigung auf US-Seite im Januar 1989.

**Abbildung:** Kennedy kann ein Angebot mit oder ohne Jupiter-Zusage, vertraulich oder öffentlich, machen. Chruschtschow nimmt an, lehnt ab oder wartet. Das Risiko wächst je Takt; ab einer Schwelle bricht der Konflikt aus. Kennedy gewichtet die öffentliche Verknüpfung mit der Türkei stark negativ (die Richtung ist belegt, die Höhe angenommen).

| Variante | Ergebnis [gerechnet] |
|---|---|
| Grundfall | Vertrauliches Angebot mit Jupiter-Zusage in Takt 1, angenommen. Kein Konflikt. Die Welt sagt: Jupiter abgezogen und gehandelt. Der öffentliche Bestand sagt: Abzug aus Kuba und Invasionsverzicht, keine Verknüpfung. |
| kein vertraulicher Kanal | Kennedy wartet. Erst am Rand (Takt 3) bietet er ohne Jupiter an, angenommen. Kein Konflikt, die Jupiter bleiben. |
| kein Kanal, Chruschtschow verschätzt die Schwelle (6 statt 4) | Angebot am Rand, Chruschtschow wartet, **der Konflikt bricht aus**. |
| Kanal, Fehleinschätzung | Einigung in Takt 1, kein Konflikt. |
| keine Stationierung | nichts geschieht, null Ereignisse. |

Damit sind auf einem Kern beide Fälle belegt: Konflikte entstehen, und sie bleiben aus, je nach Bedingungen. Die Ursache des Ausbruchs steht im Protokoll: Kennedy rechnet mit Annahme am Rand (U(abwarten) = −31). Chruschtschow wartet, weil er die Schwelle bei 6 glaubt (seine Gründe enthalten `lage.schwelle`).

### 5.2 Watergate 1972–1974 (`watergate_1972.json`): Verdeckung und institutionelle Kontrolle

**Mechanismus M-W:** Unterstützung folgt dem öffentlichen Bestand, nicht dem Sachverhalt. Eine Instanz, die die Herausgabe von Belegen durchsetzen kann, macht privates Wissen öffentlich. Dann kippt die Unterstützung, und der Betroffene gibt auf, bevor er abgesetzt wird.

**Quellen [Quelle]:**
- U.S. Senate, Watergate-Ausschuss: eingesetzt am 7.2.1973 einstimmig; Butterfield macht das Aufzeichnungssystem bekannt; einstimmige Vorladung; Verweigerung unter Berufung auf Executive Privilege; Supreme Court am 24.7.1974 einstimmig für die Herausgabe; Nixon kommt nach; die Aufnahmen zeigen die Beteiligung an der Verdeckung; Rücktritt am 9.8.1974 vor der Abstimmung im Repräsentantenhaus.
- Nixon Library, Almanach 5.8. und 8.8.1974: weitere Abschriften freigegeben, Senator Griffin fordert den Rücktritt; Goldwater, Scott und Rhodes nach dem Treffen: Lage im Kongress „gloomy“; Ansprache zur Rücktrittsentscheidung am 8.8.
- United States v. Nixon, 418 U.S. 683 (1974).

**Abbildung:** Informant, Zeitung, Präsident, drei Senatoren mit unterschiedlicher Loyalität L. Die Zeitung berichtet, wenn ihre erwartete Trefferquote positiv ist. Ihr Ertrag hängt von der Wahrheit ab, ihre Entscheidung von ihrer Überzeugung. Ausschuss, Bekanntwerden der Aufzeichnungen, Vorladung und durchgesetzte Herausgabe sind Reaktionen der Welt. Unterstützung unter öffentlichem Beleg kostet Ansehen. Unter zwei Unterstützern beginnt ein Verfahren, einen Takt später wird abgesetzt.

| Variante | Ergebnis [gerechnet] |
|---|---|
| Grundfall | Hinweis → Bericht (erwartete Trefferquote 0,58) → Ausschuss → Aufzeichnungen bekannt → Vorladung. Nixon legt nicht offen (Offenlegen, Dementi und Warten sind alle −2: Die Herausgabe kommt ohnehin). Herausgabe am Ende von Takt 1. In Takt 2 entziehen B und C die Unterstützung, das Verfahren beginnt. In Takt 3 Rücktritt (−10 gegen −25 bei Absetzung). |
| ohne Informant | nichts wird öffentlich, Amt bleibt |
| keine Aufzeichnungen | Ausschuss ja, kein Beleg, Unterstützung hält |
| keine Durchsetzung | vorgeladen, nicht herausgegeben, Unterstützung hält |
| nicht beteiligt | Bänder entlasten, Amt bleibt, kein Verfahren |
| zwei treue Senatoren | Beleg öffentlich, nur A geht, B gibt als Zünglein den Ausschlag nicht: Amt bleibt |

**Widerlegte Vorab-Erwartungen (3):** „Niemand entzieht die Unterstützung, bevor der Beleg öffentlich ist“ und die davon abhängige Reihenfolge im Grundfall treffen nicht ein. Ebenso „ohne Beteiligung bleibt die Unterstützung“. **Befund:** Senator A, der am wenigsten loyale, zieht sich im Takt der Vorladung zurück. Er *erwartet* die Herausgabe (Vorannahme 30 % Beteiligung) und weicht dem erwarteten Ansehensverlust aus. Das tut er auch, wenn Nixon unschuldig ist, und kehrt danach nicht zurück: Das Regelwerk hat keine Handlung „Unterstützung wieder aufnehmen“. Die Unterstützung folgt also dem **erwarteten** öffentlichen Bestand. Der Befund blieb stabil, nachdem zwei Kernfehler behoben waren (Platzhalter im Text, fehlende Ursache bei gezählten Beziehungen). Er wurde nicht wegkalibriert.

### 5.3 Pkw-Maut 2018/2019 (`pkw_maut_2018.json`): unabhängiger Prüffall

**Vorgehen:** Der Kern wurde nach Kubakrise und Watergate eingefroren: Commit `e3b00fd`, `grammatik/kern.gd` sha256 `0d98a981d6fcb6da065d06d3e61e229a3a38b9e82a033258355f3468ccb2f168`. Danach wurde dieser Fall geschrieben, mit Mechanismus und Erwartungen vor dem ersten Lauf, und in Commit `c1085a8` ohne Kernänderung eingecheckt (der Commit enthält nur die Szenario-Datei).

**Mechanismus M-M:** Ein Entscheider bindet die öffentliche Hand vor der Klärung einer Rechtsunsicherheit, wenn der Schaden im Fall des Scheiterns nicht bei ihm anfällt und Abwarten ihn etwas kostet. Eine bloß pessimistischere Erwartung ändert das nicht. Ein Vertragspartner, der das Risiko selbst tragen und daran scheitern könnte, bietet nicht an. Die Kontrolle danach ändert den Schaden nicht.

**Quellen [Quelle]:** BT-Drucksache 19/30500 (Abschlussbericht des 2. Untersuchungsausschusses):
- S. 202 und 331: Vertragsschluss am 30.12.2018.
- S. 38: BMVI setzte das Risiko eines negativen Urteils mit „nur bis zu 15 Prozent“ an.
- S. 39: Bei Kündigung aus ordnungspolitischen Gründen Anspruch auf den Bruttounternehmenswert; solche Gründe seien „eigentlich von der öffentlichen Hand zu übernehmen“.
- S. 245: Eine unterlegene Bietergemeinschaft konnte und wollte das Risiko eines negativen Urteils nicht tragen.
- S. 31: Warnungen im Dezember 2018; Urteil zur Jahresmitte 2019 erwartet.
- Inhaltsverzeichnis: Kündigungen am 19.6.2019.

Weitere Quellen:
- EuGH, Pressemitteilung 75/19 vom 18.6.2019, C-591/17: diskriminierend, unionsrechtswidrig.
- hib 785/2021: keine offensichtlichen Rechtsverstöße, Unterzeichnung vor dem Urteil „vertretbar“; ob die Betreiber ein Abwarten angeboten haben, blieb ungeklärt. Dieser strittige Punkt ist deshalb **nicht** modelliert.

| Variante | Ergebnis [gerechnet] |
|---|---|
| Grundfall (15 %, Schaden beim Haushalt, Gewicht 0,05) | Unterzeichnung in Takt 1 (U = 4,8 gegen Abwarten −1,7 mit Informationswert 0,3). Urteil, Kündigung, Haushalt −40, Betreiber entschädigt, Schaden öffentlich, Ausschuss eingesetzt, Schaden danach unverändert. |
| pessimistisch (50 %) | unterzeichnet trotzdem (U = 2,0) |
| Urteil zulässig | Betrieb, kein Schaden, kein Ausschuss |
| Risiko beim Betreiber, der 50 % erwartet | bietet nicht an, kein Vertrag |
| Risiko beim Betreiber, der 15 % erwartet | bietet an, scheitert daran (insolvent), Haushalt unberührt |
| Minister trüge den Schaden selbst | **kein Angebot**, keine Unterschrift, kein Schaden |

**Bilanz: 6 von 7 Vorab-Erwartungen treffen ein.** Die siebte („er wartet ab und unterzeichnet nicht“) ist widerlegt. Der Betreiber sieht voraus, dass dieser Minister abwarten würde, und bietet erst gar nicht an: Gleichstand mit Nichtstun. Dass der Minister *nach* dem Urteil unterzeichnen könnte, liegt jenseits des Horizonts. Das ist eine Grenze des Kerns (6.1), kein Fehler des Falls. Der Kern wurde dafür nicht geändert.

## 6. Fehlgeschlagene Experimente und Modellgrenzen

### 6.1 Fehlende mathematische Eigenschaften (benannt, nicht gebaut)

1. **Kein Horizont über den laufenden Takt.** Erwartet wird bis zum Ende des Takts. Was erst nach einer späteren Information geschieht, sieht kein Akteur voraus. Belegt durch die widerlegte Maut-Erwartung. Für die drei Fälle reicht das, weil Folgen innerhalb eines Takts eintreten oder als gegenwärtige Größe dastehen (Ansehen, Verfahren seit Takt t). Fehlende Eigenschaft: eine Bewertung über mehrere Takte, etwa rekursiv mit Abzinsung V_t = max_a E[u + γ·V_{t+1}]. Das wäre exponentiell in Akteuren und Takten und bräuchte eine Begrenzung.
2. **Information kommt nur sofort an.** `learn` liefert den Wert in der Handlung. „Abwarten bis zum Urteil“ musste als Entscheidung in Kenntnis des Urteils dargestellt werden. Fehlende Eigenschaft: verzögerte Beobachtung (Information mit Ankunftszeit).
3. **Lineare Nutzenfunktion.** „Kann das Risiko nicht tragen“ (Drucksache S. 245) ist Risikoscheu und linear nicht darstellbar. Ersatz im Fall: eine Insolvenzgröße mit hohem Gewicht. Das macht den Nutzen stückweise konkav, aber nur über eine eigens geschriebene Regel.
4. **Theorie des Geistes erster Ordnung, fest.** Anderen unterstellt i das Öffentliche, das Allgemeinbekannte und deren eigene Eigenschaften. Was j privat weiß, kann i nicht richtig vermuten. Überzeugungen über Überzeugungen gibt es nicht. Watergate funktioniert, weil die Senatoren auf den öffentlichen Bestand reagieren. Ein Fall, der von einer falschen Annahme über das Wissen des anderen lebt, wäre nicht abbildbar.
5. **Informationswert nur einen Schritt weit.** Die Folgeentscheidung wird vor den eigenen Wirkungen der Erkundung bewertet. Erkundet wird ein Schlüssel je Handlung. Andere Handlungen bekommen keinen Folgewert gutgeschrieben.

### 6.2 Vereinfachungen in den Fällen

- **Gewichte und Schwellen sind gesetzt, nicht gemessen.** Die Quellen belegen Richtungen (öffentliche Türkei-Verknüpfung teuer; Schaden beim Bund; 15 %). Die Höhen sind Annahmen und in jeder Datei unter `assumptions` benannt. Ein Mechanismus gilt als abbildbar, wenn er unter plausiblen Gewichten entsteht *und* unter geänderten Bedingungen verschwindet. Das ist kein Nachweis, dass die historischen Akteure so gewichtet haben.
- **Zeit ist gestaucht.** Ein Takt hat keine feste Dauer. Watergate läuft in drei Takten.
- **Durchsetzung der Herausgabe ist eine Reaktion, keine Wahl.** Nixon kam nach (Senatsquelle). Ein Verweigern trotz Urteils ist nicht modelliert.
- **Widerlegung** wird gezählt, wenn eine spätere öffentliche Feststellung den tatsächlichen Wert setzt. Der Kern nutzt dafür die Welt. Das ist eine Institution, die die Wahrheit kennt, also eine Annahme.
- **Kein Zufall.** Alles ist deterministisch. Gleichstände gehen an „abwarten“, sonst an die erste Möglichkeit in Regelreihenfolge. Das kann Ergebnisse tragen (Maut: kein Angebot bei Gleichstand).
- **Reaktionen feuern bei steigender Flanke.** Was am Anfang schon gilt, feuert einmal beim Start. Eine endlose Schleife ist so kaum möglich. Gegen sie gibt es trotzdem die Grenze von 25 Durchgängen mit Fehlermeldung; in keinem Lauf wurde sie erreicht.
- **Rechenaufwand:** Tiefe 1 mit sechs Akteuren braucht für Watergate (7 Varianten, je bis 6 Takte) einige Sekunden. Die ganze Testdatei läuft in etwa 12 s. Tiefe 2 wurde nicht versucht.

### 6.3 Fehler, die beim Bau auffielen und behoben sind

- Ereignisse nannten sich selbst als Ursache (Herkunft wurde nach dem Schreiben gelesen). Jetzt wird sie vor dem Schreiben festgehalten.
- Gezählte Beziehungen (`count`) erzeugten keine Ursache. Jetzt zählen auch entfernte Beziehungen als gelesen; das Verfahren bei Watergate nennt die beiden Rückzüge als Ursache.
- Platzhalter im Text („?s entzieht …“) wurden als Variable gelesen.

## 7. Kausalität und Spielerperspektive

Jedes Ereignis trägt:

| Feld | Inhalt |
|---|---|
| `kind` | `action`, `reaction`, `tick`, `pass`, `failed` |
| `rule`, `actor`, `bind` | Regel, Handelnder (sonst „Welt“), Bindung |
| `inputs` | gelesene Schlüssel mit Werten |
| `changes` | jede Zuweisung mit Schicht, alt, neu |
| `causes` | Ereignisse, die die gelesenen Werte zuletzt geschrieben haben, bei Handlungen auch die Herkunft der benutzten Überzeugungen |
| `visible` | wer es gesehen hat |
| `decision` | bei Handlungen und beim Abwarten: alle Möglichkeiten mit U, Informationswert, die benutzten Überzeugungen |

`causes` wird nicht von Hand gesetzt, sondern aus den Lesezugriffen abgeleitet. Damit ist der Kausalgraph vollständig, sobald die Regeln es sind.

**Geprüft [gerechnet]** (`test_runs_are_reproducible_replayable_and_causal`, über alle 3 Szenarien und alle 19 Varianten):
- gleicher Fingerabdruck bei Wiederholung;
- Welt, öffentlicher Bestand und alle Überzeugungen aus dem Protokoll nachgespielt gleich dem Endzustand;
- keine Ursache unbekannt oder später;
- jede Welt kommt zur Ruhe.

**Designaxiom „unvorhersehbar vor der Entscheidung, erklärbar nach der Aufklärung“ [gerechnet]** (`test_unpredictable_before_explainable_after`): Senator C hat in der Watergate-Grundwelt und in der Welt „nicht beteiligt“ dasselbe Anfangswissen, der Ausgang ist verschieden. `explain()` führt den Rücktritt in der Systemsicht ohne Lücke bis zum vertraulichen Hinweis zurück. Aus Sicht des Senators bleiben Stationen verborgen, der Hinweis darunter: Er wird gezählt, aber nicht gezeigt.

## 8. Sprachmodelle

Der Kern ruft kein Sprachmodell auf und ist ohne eines ausführbar und getestet. Vorgesehene Grenze für später: Ein Sprachmodell darf aus `describe()`, `explain(…, observer)` und den `decision`-Feldern Text machen. Es bekommt nur die Ereignisse, die der jeweilige Akteur gesehen hat. Es darf keine Änderung vorschlagen, die nicht als Handlung einer Regel ausgeführt wird. Das entspricht Spezifikation 16.5: Ergebnisse werden in freigegebene Befehle übersetzt.

## 9. Selbst ausführen

```
godot --headless --path . --script res://tools/grammatik_lauf.gd -- kuba_1962
godot --headless --path . --script res://tools/grammatik_lauf.gd -- watergate_1972 basis --protokoll --erklaere=senator_c
godot --headless --path . --script res://tools/grammatik_lauf.gd -- pkw_maut_2018
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://test/test_grammatik.gd -gexit
```

Ohne Variante zeigt das Werkzeug alle Varianten und die Prüfungen. Es endet mit `GRAMMATIK_OK`, wenn jede Prüfung sich wie dokumentiert verhält. Ein neues Szenario ist nur eine JSON-Datei in `grammatik/szenarien/`; der Test nimmt es automatisch auf.

## 10. Bewertung der Ausdrucksfähigkeit

**Trägt:**
- Informationsasymmetrie (Kuba: Schwelle; Maut: 15 %);
- strategische Informationsweitergabe (Hinweis; vertraulicher Kanal);
- Zurückhaltung (Nixon, Zeuge);
- institutionelle Kontrolle (Ausschuss, Gericht);
- Verantwortungs- und Risikoverschiebung (Schaden beim Haushalt);
- Koalitionsbildung und -zerfall mit Zünglein an der Waage (Senatoren);
- gelungene Kooperation (Kuba).

All das entsteht aus derselben Grundoperation und derselben Wahlregel. Auch die Trennung von Welt, Überzeugung und öffentlichem Bestand trägt durchgehend: Jede Pointe der drei Fälle liegt in der Differenz zwischen zwei Schichten.

**Trägt nicht:** Mechanismen über mehrere Takte, verzögerte Information, Risikoscheu, Überzeugungen über Überzeugungen (6.1). Das sind die nächsten Erweiterungen, falls ein Fall sie verlangt. Nach Auftrag (Abschnitt 7) wird erst erweitert, wenn ein relevanter Mechanismus nachweislich fehlt. Für den ersten Punkt ist das jetzt belegt, für die anderen drei nur absehbar.

**Nicht geprüft:** ob der Kern mehr als eine Handvoll Akteure trägt; Tiefe 2; ein Fall mit echten Zahlen statt gesetzter Gewichte; Spielgefühl (es gibt keine Oberfläche).

## 11. Stop-Kriterium und nächster Schritt

Die funktionalen Abnahmekriterien sind erfüllt (Abschnitte 2 bis 7). Integration in die Godot-Spielwelt ist **nicht** begonnen. Ob und wo der Kern in die Welt kommt, ist eine Produktentscheidung: etwa als Regelwerk eines Vorgangs im Innenhof statt der handgeschriebenen Fallsteuerung von BANK-01, oder als Nachfolger von `karriere_kern`.
