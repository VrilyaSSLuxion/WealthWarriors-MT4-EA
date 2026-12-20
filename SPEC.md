# Wealth Warriors EA — Anforderungs-Sammlung (MT4 / MQL4)

> Status: **Sammelphase** — noch kein Code. Teile werden fortlaufend ergänzt.

---

## TEIL 1 — Basis & Rahmenbedingungen  *(erfasst)*

### 1.1 Plattform / Sprache
- Strikt **MQL4**, klassische MT4-API: `OrderSend`, `OrderSelect`, `OrderModify`, `OrderClose`
- **Keine** MQL5-only Funktionen (kein `CTrade`, kein `PositionSelect`, kein `MqlTradeRequest`)
- Ziel: kompiliert in MetaEditor (Build 600+) **ohne Fehler und ohne Warnungen**

### 1.2 Laufzeit-Robustheit
- **State Recovery**: voller Zustand nach MT4-Neustart / Terminal-Crash / Chart-Reload wiederherstellbar
  (Rekonstruktion aus offenen Orders + History, plus persistente Datei/GlobalVariables)
- **Koexistenz**: muss neben anderen EAs auf demselben Konto laufen, ohne zu stören
- **Magic Number**: eigene, im Input einstellbar; EA öffnet/ändert/schließt **ausschließlich** eigene Tickets
- **Symbol-agnostisch**: läuft auf jedem Symbol (Digits, Point, StopLevel, TickValue, Suffixe dynamisch)
- Effizienter Code: keine redundanten Schleifen/Neuberechnungen (Tick-Last minimieren)

### 1.3 Logging & Statistik (gefordert)
- Detailliertes Trade-Logging
- Performance-Statistiken
- Win Rate
- Profit Factor
- Maximum Drawdown
- Sharpe Ratio (Schätzung)
- Monats-Performance-Report

### 1.4 Code-Qualität
- Sauberer, modularer Aufbau
- Objektorientiertes Design (MQL4 `class` — Module z. B. Risk, Trade, Stats, Logger, State)
- Gut kommentierte Funktionen
- Error Handling (`GetLastError`, Retry-Logik, Requote/Off-Quotes-Behandlung)
- Speichereffizient

### 1.5 Deliverable
- Vollständiger EA-Quellcode als `.mq4`

---

## KONTEXT — "Wealth Warriors Trade Manager V3.0.12" (Screenshot)

Aus dem Google-Sheet abgeleitet (Money-Management-Logik, die vermutlich in den EA soll):

| Feld | Wert im Screenshot |
|---|---|
| Initial Capital | 3.333,00 € |
| Total Trades (max. Sequenz) | 13 |
| Win Trades (nötig) | 1 |
| Payout % | 200 % |
| Session Target / Win Profit | 17,21 € |
| Account Gain | 0,52 % |
| Stop Loss (Kapitalgrenze) | 2.666,40 € (= 20 % Drawdown) |
| Max Loss Limit | 13 Trades bis Liquidation |
| Daily Profit Target | 2 % |
| Sessions Required | 4 |

**Trade-Progression (Screenshot):** 8,61 → 12,91 → 19,37 → 29,05 → 43,57 → 65,36 → 98,04 → 147,06 → 220,59 → 330,89
→ **Faktor ≈ 1,50 pro Verlust** (Martingale / Recovery-Serie, bei 200 % Payout).
Nach 1 Win (+661,77) endet die Session → `SESSION END`.

**Weitere UI-Elemente:** Session Counter, Auto-Copy Balance, Auto-Log Session, Auto-Count Session,
Stop Loss Alert %, Session End Alert, Low Trade Alert, Daily Goal Format (% / absolut), Currency.

---

## OFFENE PUNKTE (klären, bevor gecodet wird)

1. **Payout 200 % ist Binäroptions-Logik.** Im MT4-Forex/CFD-Kontext entspricht das einem festen
   **Risk:Reward von 1:2** (TP = 2 × SL in Geld). → Bestätigen: TP/SL fix in Geldwert, oder in Pips?
2. **Ist die 1,5×-Martingale-Progression tatsächlich gewünscht?** (Hinweis: mathematisch führt jede
   Martingale bei genügend langer Verlustserie zur Kontoliquidation — bei 13 Stufen ist der Ruin-Fall
   real. Ich baue es, wenn du es so willst, aber mit harten Schutzmechanismen: Kapital-Stop,
   Max-Stufen-Limit, Tages-Stop.)
3. **Entry-Signal fehlt noch komplett** — der Sheet ist reines Money-Management. Welche Strategie
   löst den Einstieg aus? (kommt vermutlich in Teil 2)
4. Session-Logik: Start-/Endzeiten, Anzahl Sessions/Tag (4 laut Sheet), Verhalten nach Tagesziel.
5. Broker-Realität: Spread-/Slippage-Filter, ECN (SL/TP nach Open setzen), Min-/Max-Lot, Margin-Check.

---

## TEIL 2 — Dashboard-Grundgerüst + 10 Risiko-Stufen  *(erfasst)*

### 2.1 Quell-Dateien (im Ordner gefunden, Zugriff bestätigt)
| Datei | Datum | Größe | Rolle |
|---|---|---|---|
| `Experts/-SL+TP-Manager-EA-V.241-07092026-.mq4` | 07.09.2026 18:11 | 2.266 KB | **Basis-Manager V.241** (exakt die vom User genannte Datei), 15.812 Zeilen |
| `Experts/-SLTP-Manager-V.241-Multislot-V.22-XAUUSD-08092026-.mq4` | 08.09.2026 17:08 | 3.750 KB | **Neuer**: V.241-Unterbau + 10 Einstiegs-Slots + `-ENTRY-SLOTS-`-Panel, 20.272 Zeilen — das ist der EA aus Screenshot 2 |

> Hinweis: Der Ordner `bisherige Experts` ist **leer**. Alle EAs liegen in `Experts/` (>1000 Dateien).

### 2.2 Layout-Werte, die 1:1 übernommen werden
**Linkes Dashboard** (Objekt-Präfix `SLTPMGR_`, BG-Objekt `SLTPMGR_BG`, `OBJ_RECTANGLE_LABEL`):
- `Dashboard_X = 20`, `Dashboard_Y = 20` (Ecke `CORNER_LEFT_UPPER`; BG sitzt auf `x-6 / y-4`)
- `Dashboard_Width = 470`, `Dashboard_Height = 685`
- Schwarzer Hintergrund, Rahmenfarbe/-typ über `Dashboard_BGColor` / `Dashboard_BorderColor` / `DashboardBorderType()`
- Zeilenraster über `DB_LH` + laufenden `currentRow`-Zähler
- Kopfzeilen werden übernommen: **Date | Time / Broker | Currency / Balance | Leverage / Equity | Free**
  (Objekte `SLTPMGR_DATE_*`, `_TIME_*`, `_BROKER_*`, `_CURRENCY_*`, `_BALANCE_*`, `_LEVERAGE_*`, `_EQUITY_*`, `_FREE_*`)
- Jede Zeile hat eigene `Show_*` / `Color_*` / `Size_*` / `*Offset`-Externs → bleibt vollständig individuell einstellbar
- Buttons der Kopfleiste: `ON BE TS R X [-]` / `L EMA SIG S` / `VW RR PIN MOV` / `TOP` (aus `DrawButtons()`)
- `Dashboard_KeepOnTop`, `DashboardToFront()`, `Dash_TopFix()` → Panel bleibt über Indikatoren

**Rechtes Panel** (Vorlage für die Stufen-/Historien-Anzeige, Präfix `EStat_`):
- `EStat_AlignRight = true`, `EStat_X = 8`, `EStat_Y = 20`, `EStat_Width = 1090`, `EStat_Height = 250`
- `EStat_RowHeight = 16`, `EStat_FontSize = 8`, `EStat_TitleFontSize = 10`
- Farben: BG `C'22,46,44'`, Rahmen `C'0,140,130'`, Head `C'0,200,190'`, Profit `clrLimeGreen`, Loss `clrTomato`
- Spalten frei setzbar: `EStat_ColName/ColSignals/ColTrades/ColWinLoss/ColRate/ColProfit`
- Minimieren-Knopf `[-]` / `[+]`, `EStat_AlwaysOnTop`

### 2.3 NEU: 10 Risiko-Stufen (Kern des Wealth Warriors EA)

**Bedienung**
- 10 Knöpfe `1 … 10` im Dashboard
- **Radio-Verhalten**: immer genau **eine** Stufe aktiv; Klick auf 4 → Stufe 4 gilt, Klick auf 8 → Stufe 8 gilt
- **Modus AUTO**: Stufen laufen automatisch 1 → 10 durch
- **Modus MANUELL**: Stufe wird per Knopf gesetzt und bleibt stehen
- Am Knopf/daneben steht **vorab sichtbar**, was diese Stufe riskiert (max. Verlust)

**Risiko-Beträge je Stufe** (Default aus dem Trade-Manager-Sheet, jede Stufe einzeln einstellbar):
| Stufe | Betrag | | Stufe | Betrag |
|---|---|---|---|---|
| 1 | 8,61 | | 6 | 65,36 |
| 2 | 12,91 | | 7 | 98,04 |
| 3 | 19,37 | | 8 | 147,06 |
| 4 | 29,05 | | 9 | 220,59 |
| 5 | 43,57 | | 10 | 330,89 |

- Je Stufe einstellbar: **Betrag** (Kontowährung) **und/oder Lotsize**; Standard = Betrag
- Der Betrag ist der **maximale Verlust**, wenn der SL greift

**Lot-Berechnung**
- SL/TP über ATR einstellbar, z. B. **SL = 1 × ATR**, **TP = 3 × ATR** (R:R frei wählbar)
- Lot wird so berechnet, dass ein SL-Treffer exakt dem Stufenbetrag entspricht:
  `Lot = Stufenbetrag / (SL-Distanz_in_Points × TickValue_pro_Point)`
- Danach Clamp auf `MODE_MINLOT` / `MODE_MAXLOT` / `MODE_LOTSTEP` → Restabweichung wird angezeigt

**Anzeige im Dashboard**
- Aktuelle Stufe / letzte Stufe
- Lotsize dieser Stufe
- **Soll-Risiko** (eingestellter Betrag) vs. **Ist-Verlust** (tatsächlich realisiert, inkl. Spread, Slippage, Kommission, Swap)
- Trade-Historie
- **Durchgänge**: wie oft die Serie 1→10 komplett durchgelaufen ist (z. B. „3")
- Aktueller Durchgang + aktuelle Stufe + aktuell gesetztes Risiko
- Profit/Verlust je Durchgang und gesamt

---

## OFFENE PUNKTE AUS TEIL 2

6. **Stufenwechsel-Regel im AUTO-Modus**: Stufe +1 nach Verlust, Reset auf 1 nach Gewinn? Oder stur 1→10 durch, egal ob Win/Loss?
7. **R:R 1:3 statt 1:2**: Die 1,5×-Progression stammt aus 200 % Payout (1:2). Bei TP = 3 × ATR holt ein Win deutlich mehr zurück — die Progression könnte flacher sein. Soll der Faktor (1,5) einstellbar bleiben und die 10 Beträge optional automatisch daraus berechnet werden?
8. **Min-Lot-Konflikt**: Wenn ATR groß und Stufenbetrag klein ist, liegt das rechnerische Lot unter `MODE_MINLOT` → die Stufe riskiert dann mehr als eingestellt. Verhalten: Trade blockieren, oder mit Warnung trotzdem handeln?
9. **Einstiegssignal** weiterhin offen — Stufen sind Money-Management, nicht Entry.
10. Soll der neue EA vom Multislot-V.22 auch die 10 **Einstiegs-Slots** (Indikator-Signale S1–S10) erben, oder nur das Layout?

---

## TEIL 3 — AUTO-Modi, R:R-Dropdown, Min-Lot, Handelsmodus  *(erfasst)*

### 3.1 Die Formel hinter dem Sheet (nachgerechnet, stimmt auf den Cent)

Das Sheet folgt exakt dieser Regel — jede Stufe holt allen aufgelaufenen Verlust
zurück **plus** einen konstanten Zielgewinn P:

```
Stufe_n  = (kumulierter Verlust vorher + P) / R
Faktor   = (R + 1) / R
Stufe_1  = P / R
```

Gegenprobe mit P = 17,21 und R = 2 → 8,61 / 12,91 / 19,37 / 29,05 / 43,57 / 65,36 /
98,04 / 147,06 / 220,59 / 330,89 — **alle 10 Werte identisch mit dem Sheet.**
Der Gewinn bei einem Win ist auf jeder Stufe konstant 17,21.

### 3.2 R:R-Dropdown mit Auto-Umrechnung der Beträge

`Faktor = (R+1)/R` liefert die Multiplikator-Tabelle direkt:

| Dropdown | Payout | Faktor | Stufe 1 | Stufe 10 | Summe 1–10 | % von 3.333 |
|---|---|---|---|---|---|---|
| 1 : 0.5 | 50 % | 3,0000 | 34,42 | 677.488 | 1.016.216 | 30.490 % |
| 1 : 1 | 100 % | 2,0000 | 17,21 | 8.811,52 | 17.605,83 | 528 % |
| 1 : 1.5 | 150 % | 1,6667 | 11,47 | 1.138,49 | 2.829,01 | 85 % |
| **1 : 2** | **200 %** | **1,5000** | **8,61** | **330,81** | **975,21** | **29 %** ← Default |
| 1 : 2.5 | 250 % | 1,4000 | 6,88 | 142,23 | 480,60 | 14 % |
| 1 : 3 | 300 % | 1,3333 | 5,74 | 76,40 | 288,40 | 8,7 % |
| 1 : 4 | 400 % | 1,2500 | 4,30 | 32,06 | 143,07 | 4,3 % |
| 1 : 5 | 500 % | 1,2000 | 3,44 | 17,76 | 89,35 | 2,7 % |
| 1 : 6 | 600 % | 1,1667 | 2,87 | 11,49 | 63,19 | 1,9 % |

- Default: **1 : 2 (200 %) = TP 2 × ATR** → die Sheet-Beträge bleiben unverändert stehen
- Dropdown-Beschriftung wie gewünscht: `1 : 2 (200 %)`
- Umschalten rechnet alle 10 Beträge automatisch neu (Basis: Zielgewinn P + Kapital)
- Manuelles Überschreiben einzelner Stufen bleibt möglich (Override-Schalter je Stufe)

### 3.3 AUTO-Modi (wählbar per Dropdown)

| Modus | Verhalten |
|---|---|
| **A — Reset nach Gewinn** | Klassisch: Win → zurück auf Stufe 1. Loss → Stufe +1 |
| **B — Durchlauf 1→10** | Stur durch, unabhängig vom Ergebnis, dann neuer Durchgang |
| **C — Ausgleich / Recovery** ⭐ | **Hauptmodus.** EA führt ein Defizit-Konto je Durchgang. Jede neue Stufe zielt auf `Defizit + Puffer %`. Beispiel: Stufe 4 → −200 €. Stufe 5 holt nur 190 € → Rest −10 €. Stufe 6 startet und **schließt bereits bei +10 € (+ Puffer)**, nicht erst beim vollen TP. Danach Durchgang beendet, zurück auf Stufe 1 |
| **D — Globales Gewinnziel** | Bei +X (Betrag oder %) wird **alles** geschlossen → Pause oder Neustart. Stufen werden dann nicht weiter abgearbeitet |

**Zusatzschalter zu Modus C:**
- `Puffer %` (z. B. 10 %) — wieviel über Null hinaus geschlossen wird
- Puffer wahlweise in % des Defizits oder als fester Betrag

**Weitere Modi, die ich zusätzlich vorschlage:**
- **E — Anti-Martingale**: Stufe steigt nach GEWINN, fällt nach Verlust (Pyramiding)
- **F — Notbremse**: nach N Verlusten in Folge zurück auf Stufe 1 statt weiter hoch
- **G — Kapital-Stop**: wie im Sheet 20 % DD → alles aus, EA pausiert
- **H — Tagesverlust-Limit**: Betrag oder % pro Tag, danach Pause bis zum nächsten Tag

### 3.4 Min-Lot-Konflikt (Dropdown, mehrere Strategien)

Wenn das rechnerische Lot unter `MODE_MINLOT` liegt:

| Option | Verhalten |
|---|---|
| `BLOCK` | Trade wird nicht eröffnet, Meldung im Dashboard + Journal |
| `WARN_TRADE` | Trade läuft mit Min-Lot, Warnung + Anzeige des tatsächlichen Mehrrisikos |
| `ROUND_UP` | auf Min-Lot aufrunden (stillschweigend, Risiko steigt) |
| `ROUND_DOWN` | abrunden; wird es 0 → wie `BLOCK` |
| `WIDEN_SL` | SL-Distanz vergrößern, bis der Betrag mit Min-Lot passt (R:R bleibt erhalten) |

Gleiches Schema am oberen Ende gegen `MODE_MAXLOT`.

### 3.5 Handelsmodus (Dropdown)

| Modus | Verhalten |
|---|---|
| **MANUELL** | Kein Auto-Einstieg. Die Knöpfe 1–10 im Dashboard sind **aktiv und bedienbar** |
| **AUTOMATIK** | Einstiegslogik übernimmt. Die Knöpfe 1–10 werden **gesperrt** (ausgegraut), Stufe wird vom gewählten AUTO-Modus gesetzt |

- Start: **MANUELL** — Einstiegssignal kommt später
- Beschriftung mit Klartext-Zusatz, z. B. `MANUELL (kein Auto-Handel)`

---

## TEIL 4 — Übernahme aus dem V.241-Manager  *(Machbarkeitsanalyse)*

**Frage:** Können BE-Stufen-, Teilprofit-, Trailing- und Legacy-SL/TP-Logik 1:1 übernommen werden?
**Antwort: Ja.** Die Architektur ist bereits dafür gebaut.

### 4.1 Warum es sauber geht — die Trennfuge
`ProcessStages()` (Zeile 6982) liest **keine einzige** Extern-Variable direkt. Alles läuft über
Zugriffsfunktionen `GetBEStage(slotIdx,id,...)`, `GetTSStage(...)`, `GetPTStage(...)`.
Nur diese Accessoren kennen die 660 `Asset1_BE01_*`-Externs.
→ **Engine bleibt unverändert, nur die Accessoren werden neu geschrieben.**
`ProcessStages()` wird zudem von genau **einer** Stelle aufgerufen (Zeile 8078).

### 4.2 Was als Block übernommen wird (~1.719 Zeilen, Z. 5542–7260)
| Block | Inhalt |
|---|---|
| Tracking/State | `g_trk*`-Arrays, `TrackEnsure/Save/Remove/Cleanup`, `STM_GV()` |
| **Restart-Recovery** | GlobalVariables `STM_<ticket>_<Feld>`, Bitmasken `g_trkBE/TS/PT` = erledigte Stufen → **erfüllt Teil-1-Anforderung direkt** |
| ATR-Basis | `GetATRConfig`, `ATR_GetPips`, `ATRSL_StageBasisPips`, `ATRSL_DistancePips` |
| Legacy SL/TP | `GetEffectiveInitialSLPips/TPPips` (+ `Ex`-Varianten) |
| BE/TS/PT-Engine | `ProcessStages`, `StageCatchUpSL`, Teil-Schluss, Cooldown, Overshoot-Schutz |
| Sonder-SL | Strict-SL, Manual-SL, Candle-SL, Abs-Levels |

### 4.3 Der eine echte Stolperstein: „Slot" ≠ „Stufe"
Im V.241 bedeutet **Slot** = *Asset/Symbol* (3 Stück: Asset1/2/3).
Im V.241 bedeutet **BE-/TS-Stufe 1–10** = *SL-Nachziehen INNERHALB eines offenen Trades*.
Im neuen EA bedeutet **Stufe 1–10** = *Risiko-Leiter ÜBER eine Trade-Serie*.

Das sind **drei verschiedene Achsen**. Sie kollidieren nicht, sie stapeln sich —
aber die Benennung muss strikt getrennt bleiben, sonst wird der Code unlesbar:

| Begriff neu | Bedeutung | Präfix |
|---|---|---|
| **Risiko-Stufe 1–10** | Geld-Leiter über die Trade-Serie (8,61 … 330,89) | `RISK01..RISK10` |
| **BE-Stufe 1–10** | SL-Nachziehen im laufenden Trade (aus V.241) | `BE01..BE10` |
| **TS-Stufe 1–10** | Trailing im laufenden Trade (aus V.241) | `TS01..TS10` |
| **PT-Stufe 1–10** | Teilprofit im laufenden Trade (aus V.241) | `PT01..PT10` |

### 4.4 Extern-Reduktion
| | V.241 | Neu (geschätzt) |
|---|---|---|
| Externs gesamt | **4.142** | ~800–1.200 |
| davon Asset1/2/3 | 1.574 | entfällt (1 Symbol) |
| davon BE/TS/PT-Stufen | 660 | 220 (1 Symbol × 3 Typen × 10 Stufen) |
| **neu: Risiko-Leiter** | – | ~60 |

---

## TEIL 5 — Kapital-basierte Leiter + Profit-Wächter  *(erfasst, V1-Scope)*

### 5.1 DIE EXCEL-FORMEL IST GEKNACKT ✅

Der Screenshot verriet den letzten Baustein: die Zahl **„(€) 387.24 min."** neben *Initial Capital*.
Das ist der **geometrische Summenfaktor**. Damit ist die komplette Sheet-Logik rekonstruiert:

```
f  = (R + 1) / R                    Progressionsfaktor
G  = (f^N - 1) / (f - 1)            geometrische Summe  <-- "387.24 min."
a1 = Kapital / G                    Stufe 1
an = a1 * f^(n-1)                   jede weitere Stufe
P  = a1 * R                         konstanter Gewinn je Durchgang
```

**Kernaussage: Die Summe aller N Stufen ergibt GENAU das eingesetzte Kapital.**
Die Leiter ist so gebaut, dass N Verluste in Folge das Konto exakt auf null fahren —
daher im Sheet „Max Loss Limit 13 = Max loss before liquidation".

**Vollständige Gegenprobe mit Kapital 3333 / N=13 / R:R 1:2:**

| Sheet-Feld | Sheet | Formel | |
|---|---|---|---|
| Divisor | 387,24 | 387,24 | ✅ |
| Stufe 1 | 8,61 | 8,61 | ✅ |
| Win Profit | 17,21 | 17,21 | ✅ |
| Capital Final | 3.350,21 | 3.350,21 | ✅ |
| Account Gain | 0,52 % | 0,52 % | ✅ |
| Stop Loss (20 %) | 2.666,40 | 2.666,40 | ✅ |
| Summe aller 13 | – | 3.333,00 | ✅ |

→ **Alle 10 sichtbaren Beträge und jede Kennzahl reproduziert. Die Excel ist vollständig im EA abbildbar.**

### 5.2 Eingabefelder statt fester Beträge

Der EA rechnet die Leiter zur Laufzeit, genau wie die Excel:

| Input | Beispiel | Wirkung |
|---|---|---|
| `Kapital` | 1000 | Basis der gesamten Leiter |
| `Stufenzahl N` | 9 … 15 | weniger Stufen = größere Beträge |
| `R:R-Dropdown` | `1 : 2 (200 %)` | setzt f = (R+1)/R |
| `Override je Stufe` | optional | einzelne Stufe von Hand überschreiben |

**Stufenzahl frei (Kapital 3333, 1:2):**

| N | Stufe 1 | Stufe N | Summe |
|---|---|---|---|
| 9 | 44,51 | 1.140,67 | 3.333,00 |
| 10 | 29,41 | 1.130,61 | 3.333,00 |
| 12 | 12,94 | 1.119,63 | 3.333,00 |
| **13** | **8,61** | **1.116,74** | **3.333,00** |
| 15 | 3,81 | 1.113,54 | 3.333,00 |

**Kapital frei (N=13, 1:2):**

| Kapital | Stufe 1 | Win-Profit |
|---|---|---|
| 500 | 1,29 | 2,58 |
| 1.000 | 2,58 | 5,16 |
| 3.333 | 8,61 | 17,21 |
| 10.000 | 25,82 | 51,65 |

### 5.3 Profit-Wächter — Teil-Schluss statt Alles-oder-nichts

Kernwunsch: Der Verlust der Vorstufen wird zurückgeholt, **ohne** die laufende Position
komplett zu opfern.

**Beispiel:** Stufe 1 verliert 5 €. Stufe 2 läuft und steht bei +10 € floating.
→ EA schließt **50 % der Position** = realisiert 5 € = Defizit gedeckt.
→ Die anderen 50 % laufen weiter Richtung TP.

| Modus | Verhalten |
|---|---|
| `ALL_ON_RECOVER` | Alles schließen, sobald Defizit + Puffer gedeckt ist (= Manager-Verhalten) |
| `PARTIAL_COVER` ⭐ | Nur so viele Lots schließen, wie zur Deckung nötig — **Rest läuft weiter** |
| `PARTIAL_CAPPED` | wie oben, aber **Deckel** `Max % der Position` (z. B. 50 %). Reicht das nicht, wartet der EA auf mehr Profit und schließt später |
| `TARGET_ONLY` | Gar kein Zwischen-Schluss, nur der feste TP zählt |
| `GLOBAL_TARGET` | Bei +X (Betrag oder %) wird **alles** geschlossen → Pause / Neustart |

**Buchhaltungs-Regel (wichtig für Exaktheit):**
Das Defizit wird in **tatsächlich realisiertem Geld** geführt — inkl. Spread, Slippage,
Kommission und Swap — nicht in R-Vielfachen. Dadurch bleibt die Rechnung auch bei
Teil-Schlüssen auf den Cent korrekt.

### 5.4 Übernahme aus V.241 — REVIDIERT (alles rein, aber einfach statt dreifach)

Statt 3 Assets → **1 Symbol**, daher **je ein** Satz statt drei:

| Modul | V1 | Herkunft |
|---|---|---|
| Legacy SL/TP | ✅ | V.241, 1× statt 3× |
| ATR-Einstellungen | ✅ | V.241 — **ATR-Timeframe unabhängig vom Chart-TF ist schon eingebaut** (`ATR_Timeframe = ATRTF_M5` bei M1-Chart) |
| ATR-Wert im Dashboard | ✅ | V.241, Rohwert wird angezeigt |
| Overshoot-Schutz | ✅ | V.241 |
| Kerzen-SL | ✅ | V.241 (`CandleSL_*`) |
| BE-Stufen 1–10 | ✅ | V.241 — **Teilprofite sind darin enthalten** (`BEnn_PartialOn/Type/Val`) |
| Trailing-Stufen 1–10 | ✅ | V.241 |
| Teil-Schluss-Maschinerie | ✅ | V.241 (`OrderClose` mit Teil-Lots, Cooldown, Min-Lot-Prüfung) → trägt den Profit-Wächter |
| Restart-Recovery | ✅ | V.241 (`STM_<ticket>_<Feld>` GlobalVariables) |
| Rückfrage-Dialoge | ✅ | V.241-Muster `Button_*_Confirm` + `Button_*_CfmTitle` |

**Empfehlung:** BE- und Trailing-Stufen ab Werk auf **AUS**. Sie verwässern die
±1R/+2R-Mathematik der Leiter. Angeschaltet werden kann alles jederzeit — dann steuert
aber der Profit-Wächter das Ergebnis, nicht mehr die reine Leiter-Formel.

### 5.5 BUY/SELL-Knöpfe im Dashboard
- Zwei Knöpfe `BUY` / `SELL`
- **Rückfrage-Dialog optional** (`Button_Buy_Confirm` / `Button_Sell_Confirm`, ab Werk **an**)
  — gleiches Muster wie die bestehenden Knöpfe, schützt vor Doppelklick
- Ablauf: Stufe 4 klicken → BUY → EA rechnet Lot aus 29,05 € und aktuellem ATR,
  setzt SL und TP, eröffnet
- Im AUTOMATIK-Modus werden Stufen- und BUY/SELL-Knöpfe gesperrt

---

## V1 — LIEFERUMFANG (festgelegt)

1. Dashboard links, schwarz, `X=20 / Y=20 / 470×685`, Kopfzeilen Broker/Currency/Balance/Leverage/Equity/Free
2. Stufen-Panel: 10 Knöpfe, Radio-Verhalten, Betrag je Knopf sichtbar
3. Risiko-Leiter aus **Kapital + Stufenzahl + R:R** berechnet, je Stufe überschreibbar
4. R:R-Dropdown `1:1 (100 %)` … `1:6 (600 %)` mit Auto-Umrechnung
5. Lot-Berechnung aus Stufenbetrag + ATR-SL
6. Min-Lot-Behandlung (BLOCK / WARN / ROUND / WIDEN_SL)
7. Handelsmodus MANUELL (BUY/SELL-Knöpfe) — Automatik-Hook vorbereitet, leer
8. Legacy SL/TP, ATR (eigener TF), Overshoot, Kerzen-SL
9. BE-/Trailing-Stufen inkl. Teilprofite — vorhanden, ab Werk aus
10. AUTO-Modi A–D + Schutzschalter (Notbremse, Kapital-Stop, Tagesverlust-Limit)
11. Profit-Wächter mit den 5 Teil-Schluss-Modi
12. Dashboard-Anzeige: Stufe, letzte Stufe, Lot, **Soll-Risiko vs. Ist-Verlust**, Durchgänge, P/L
13. Restart-Recovery, eigene Magic Number, koexistenzfähig
14. Trade-Logging + Statistik (Win Rate, Profit Factor, Max DD, Sharpe, Monatsreport)

## TEIL 6 — Nummerierung, Zyklus-Ende, Dateiname  *(erfasst)*

### 6.1 REGEL: Alle Dropdowns durchnummeriert
Jede Auswahlliste bekommt sichtbare Nummern, und **dieselbe Nummer steht im Dashboard**,
damit ohne Öffnen der Settings ablesbar ist, was gerade gilt.
Beispiel Anzeige: `TP-Modus: 1 - Alles zu bei Deckung`

### 6.2 Profit-Wächter (TP-Modus) — nummeriert
| # | Modus | Verhalten |
|---|---|---|
| 1 | `ALLES_BEI_DECKUNG` | Alles zu, sobald Defizit **+ Puffer** gedeckt. Puffer in **% oder Betrag** (100 € Defizit, 10 % → schließt bei +110 €) |
| 2 | `TEIL_DECKUNG` | Nur so viele Lots schließen wie zur Deckung nötig — Rest läuft weiter |
| 3 | `TEIL_GEDECKELT` | wie 2, aber Deckel `Max % der Position` (z. B. 50 %). Reicht es nicht, wartet der EA auf mehr Profit |
| 4 | `NUR_TP` | Kein Zwischen-Schluss, nur der feste TP |
| 5 | `GESAMTZIEL` | Bei +X (Betrag oder %) alles zu |

### 6.3 Zyklus-Ende-Aktion — nummeriert, gilt für **jeden** TP-Modus einzeln
Was passiert, wenn ein Durchgang abgeschlossen ist:
| # | Aktion |
|---|---|
| 1 | Neue Runde ab Stufe 1 |
| 2 | Pause (EA stoppt, Knöpfe gesperrt) |
| 3 | Stopp nach **N Durchgängen** (z. B. 3) |
| 4 | Stopp bei **Gesamtprofit ≥ X** (Betrag oder %) |
| 5 | Stopp bei **Tagesprofit ≥ X** (Betrag oder %) |

Beispiel aus Teil 6: Gewinn auf Stufe 3, dann 5, dann 7; im 4. Durchgang wird
Gesamtprofit 100 € erreicht → alles schließen, EA stoppt.

### 6.4 Dateiname-Konvention (verbindlich)
Muster nach Vorbild des Managers `-SL+TP-Manager-EA-V.241-07092026-.mq4`:

```
-<Name>-V.<Version>-<TT.MM.JJJJ>-.mq4
```
Erste Version: **`-WealthWarriors-EA-V.1-12.09.2026-.mq4`**
- Version immer mit `V.` davor, hochzählend (V.1, V.2, …)
- Datum **ganz am Ende**, mit Punkten
- Führender und abschließender Bindestrich

---

## V1 — GEBAUT am 12.09.2026

**Datei:** `-WealthWarriors-EA-V.1-12.09.2026-.mq4` — 2.419 Zeilen, 115 Einstellungen,
12 Auswahllisten, 10 Klassen, 101 Funktionen.
Zusaetzlich abgelegt unter `...\MetaQuotes\Terminal:7F3F8...\MQL4\Experts\`.

### Modulaufbau
| Klasse | Aufgabe |
|---|---|
| `CLogger` | Journal + CSV je Symbol/Magic |
| `CSymbolHelper` | Pip, Lotstufe, Tickwert, StopLevel |
| `CLadder` | Leiter-Formel, R:R-Umrechnung |
| `CState` | Speichern/Wiederherstellen ueber GlobalVariables |
| `CMarkt` | ATR, SL-/TP-Abstand, Kerzen-SL, **Lot-Rueckrechnung** |
| `CHandel` | OrderSend/Close mit Retry, ECN-Fallback, Teil-Schluss |
| `CStats` | Winrate, Profit Factor, Max DD, Sharpe, Monatsbericht |
| `CLeiterMaschine` | Defizit-Buchhaltung, Stufenwechsel, Zyklus-Ende |
| `CWaechter` | Schluss-Erkennung, Profit-Waechter, Overshoot, Schutzgrenzen |
| `CDashboard` | Panel 470x685 ab 20/20, Knoepfe, Rueckfragen |

### BEFUND AUS DER SIMULATION — Konstruktionsfehler gefunden und behoben

Die Nachbildung der Maschine deckte auf: **mit Puffer 0 endet JEDER
Ausgleichs-Durchgang bei exakt 0,00.** Der Waechter schliesst ja, sobald das
Defizit gedeckt ist — der Gewinn wird damit abgeschnitten.

| Puffer-Einstellung | Gewinn auf St.1 | St.2 | St.5 | St.9 |
|---|---|---|---|---|
| ohne Puffer | +17,22 | **0,00** | **0,00** | **0,00** |
| 10 % des Defizits | +17,22 | +0,86 | +6,99 | +17,21 |
| **3 - Zielgewinn (neu)** | **+17,22** | **+17,21** | **+17,20** | **+17,21** |

→ Neue Auswahlliste `ENUM_PUFFER` mit Option **3 = Zielgewinn der Leiter
(Stufe1 x R)**, ab Werk gesetzt. Damit ist der Gewinn je Durchgang konstant
**17,21** — genau das Feld „Win Profit" aus dem Sheet.

Zusaetzlich: `Startbetrag` ab Werk **8.6072** statt 8.61 — nur dieser Wert
reproduziert alle 10 Sheet-Stufen auf den Cent (mit 8.61 stimmen nur 2 von 10).

### Pruefungen
- Klammern geschweift/rund/eckig ausgeglichen, Endtiefe 0
- keine MQL5-only Aufrufe
- keine Mehrfach-Array-Deklarationen
- Leiter-Formel gegen alle 6 Sheet-Kennzahlen gegengerechnet: 6/6
- Defizit-Maschine simuliert: Zyklusgewinn konstant, Ruin-Fall exakt bei Kapital
- **Kompilat offen**: MetaEditor-CLI reicht bei laufender GUI-Instanz nur durch;
  F7 in MetaEditor noch noetig

### Offen fuer V.2
- Einstiegslogik (Automatik-Haken ist vorbereitet, tut noch nichts)
- BE-/Trailing-/Teilprofit-Stufen aus V.241 (Trennfuge `ProcessStages` steht)
- `HandelsModus = 2` sperrt heute nur die Knoepfe

## V.2 — 12.09.2026

**Datei:** `-WealthWarriors-EA-V.2-12.09.2026-.mq4` — 2.611 Zeilen, 119 Einstellungen.

### Behoben aus dem Compile-Lauf von V.1
| Meldung | Ursache | Fix |
|---|---|---|
| 2x `'ObjectsTotal' - ambiguous call` | `ObjectsTotal(0)` passt auf zwei Überladungen | `ObjectsTotal(0, -1, -1)` |
| 10x `possible use of uninitialized variable` | Monatsbericht-Arrays | `ArrayInitialize()` für alle fünf |

### Neu: Zyklus endet auch beim Teil-Schluss
Bisheriger Fehler: Der Durchgang endete erst, wenn **alles** geschlossen war.
Beim Teil-Schluss läuft der Rest weiter → die Leiter hing fest.

**Neue Regel — sie hängt am verbuchten Geld, nicht am Schließ-Vorgang:**
```
ist das Defizit gedeckt  UND  es läuft noch ein Rest
   -> Rest wird FREILÄUFER
   -> Durchgang gilt als beendet, Stufe zurück auf 1
```
Ein **Freiläufer** zählt weiter in Gesamt-P/L und Statistik, aber
**nicht** mehr in das Defizit oder den Stufenwechsel der Leiter — und er
blockiert den nächsten Durchgang nicht.

Warum an der Buchhaltung und nicht am Schließen: Bei Modus 3 (gedeckelt auf
z. B. 50 %) reicht **ein** Teil-Schluss oft nicht, um das Defizit zu decken.
Der Wächter muss dann weiterarbeiten. Nur das tatsächlich verbuchte Geld
weiß, wann es wirklich so weit ist.

Neue Schalter:
- `Waechter_ZyklusEndeBeiZiel` (Standard **an**)
- `Freilaeufer_ZaehltInsDefizit` (Standard **aus**)

### WICHTIGE ERKENNTNIS AUS DER SIMULATION
Bei `TP = 2 x ATR` (= das R, auf dem die Leiter rechnet) fällt das Ziel
**genau auf den TP**. Der Wächter muss dann die ganze Position schließen —
Modus 2 und 3 verhalten sich wie Modus 1, es bleibt **kein** Rest übrig.

Damit wirklich ein Teil weiterlaufen kann, muss der TP **größer** sein als
das R der Leiter:
```
Leiter auf 1:2  +  TP_AusRR = false  +  TP_Mult_Manuell = 3.0
```
Dann ist das Ziel bei 2 R gedeckt, der Rest läuft bis 3 R.

| Konfiguration | Teil-Schlüsse | Zyklus-PL | Rest im Markt |
|---|---|---|---|
| TP 2x, Modus 2 | 1 | +17,22 | 0,00 |
| TP 3x, Modus 2 | 1 | +17,22 | 0,00 |
| TP 3x, Modus 3 (50 %) | **3** | **+17,22** | **10,89** |

### Rundung
- `Startbetrag` zurück auf **8.61** (glatter Cent-Betrag)
- neu `Leiter_Dezimalen` (Standard 2) und `Leiter_MaxDriftPct` (Standard 5 %)
- Jede Stufe entsteht aus dem **ungerundeten** a1 — der Rundungsfehler pflanzt
  sich damit nicht von Stufe zu Stufe fort
- Gemessene Drift bei 8.61: **max. 0,046 %** — weit unter jeder Toleranz
- Drift steht im Dashboard, Warnung im Journal wenn über der Grenze

### Dashboard
- Alle Beschriftungen mit führendem Minus, wie im Manager: `-Waechter:`,
  `-Zyk-Ende:`, `|-Min-Lot:` (geprüft: 50 von 50)
- Wächter-Texte deutlicher: `1 - alles zu (Manager)` / `2 - Teil, Rest laeuft`
  / `3 - Teil max 50%, Rest laeuft`
- Neue Zeile: `-Freilaeufer:` und `|-Drift:`
- Höhe 685 → 700

## V.3 — 12.09.2026

**Datei:** `-WealthWarriors-EA-V.3-12.09.2026-.mq4` — 2.699 Zeilen, 121 Einstellungen.

### VERSIONS-REGEL (verbindlich)
**Alte Versionen bleiben liegen, nichts wird gelöscht.** Jede Änderung ergibt
eine **neue Datei** mit hochgezählter Version und Datum am Ende:
```
-WealthWarriors-EA-V.1-12.09.2026-.mq4    bleibt
-WealthWarriors-EA-V.2-12.09.2026-.mq4    bleibt
-WealthWarriors-EA-V.3-12.09.2026-.mq4    neu
```

### Neu: der Freiläufer trägt seine Stufe sichtbar mit
Anforderung: „die Stufe läuft halt trotzdem noch weiter, weil halt nur 'n Teil
geschlossen wurde" — der Rest gehört weiterhin zu Stufe 5, während die Leiter
schon wieder bei Stufe 1 steht. Das steht jetzt im Dashboard:

```
-Freilaeufer: 1 (St.5)      |-frei P/L:  +10.89
-Drift:       0.046 %       |-offen:     1 + 1 frei
```

Bei mehreren: `2 (St.5,St.7)`.

### Neu: Obergrenze für Freiläufer
Jeder Durchgang kann einen Freiläufer hinterlassen. Ohne Grenze summiert sich
das Risiko still an — deshalb:

| Einstellung | Standard | Wirkung |
|---|---|---|
| `Freilaeufer_MaxOffen` | **3** | höchstens so viele gleichzeitig (0 = unbegrenzt) |
| `Freilaeufer_AeltestenSchliessen` | **an** | Grenze erreicht → ältester wird geschlossen. Aus → es wird keiner mehr angelegt, der Rest bleibt Teil der Leiter |

### Geprüft
- Zeilenraster: 26 gezeichnete Zeilen = `ZeileStufenStart() = 26` ✅
- Panelhöhe 715 reicht für N=10 (letzter Knopf y=683) und N=15 (y=713) ✅
- Deklarations-Reihenfolge `Handel` (1097) → `Maschine` (1505) → `Panel` (2393) ✅
- Klammern ausgeglichen, keine MQL5-Aufrufe, keine Mehrfach-Arrays ✅

## V.4 — 12.09.2026 (Dashboard-Optik + Kapital-Automatik)

**Datei:** `-WealthWarriors-EA-V.4-12.09.2026-.mq4`

### Der Grund, warum Kapital 5000 nichts bewirkt hat
`LeiterQuelle` stand ab Werk auf **2 - aus Startbetrag**. Bei dieser Quelle rechnet
der EA aus `Startbetrag` (8,61) und ignoriert `Kapital` komplett — deshalb blieb
Stufe 1 bei 8,61 stehen.

**Behoben:** Ab Werk steht jetzt **1 - aus Kapital**. Jede Änderung an Kapital,
Stufenzahl oder R:R rechnet die ganze Leiter neu, genau wie im Google-Sheet.

| Neue Standardwerte | |
|---|---|
| `LeiterQuelle` | **1 - aus Kapital** |
| `Kapital` | 3.333 |
| `StufenAnzahl` | **13** (war 10) — erst damit ergibt sich die Sheet-Leiter 8,61 … |
| `ChanceRisiko` | 1:2 (200 %) |

Gegenprobe: Kapital 5.000, 8 Stufen, 1:6 → 342,62 / 399,73 / 466,35 / 544,07 /
634,75 / 740,54 / 863,97 / 1.007,96 — Summe genau 5.000.

### Eingabe-Reihenfolge im Abschnitt Risiko-Leiter (wie gewünscht)
1. `LeiterQuelle` 2. `Kapital` 3. `StufenAnzahl` 4. `ChanceRisiko`
5. `Startbetrag` 6. `Leiter_Dezimalen` 7. `Leiter_MaxDriftPct`

### Dashboard-Optik (nach Vorbild V.241)
| Punkt | Alt | Neu |
|---|---|---|
| Rahmen | grau `C'70,70,70'` | **`clrGold`** (wie `Dashboard_BorderColor` im Manager) |
| Beschriftungen | türkis | **weiß** — die Werte dahinter bleiben farbig |
| Zeilenhöhe | 15 | **13** (Manager V.241 nutzt 17) |
| Panelhöhe | 715 | 630 |
| Symbol + Magic | verstreut zwischen den Modi | **eigene Zeile direkt unter Equity/Free** |
| Spread | eigene Zeile | rechts neben `-Handel:` |

### Einheiten-Nachsatz im Manager-Stil `5.01-$`
Neuer Abschnitt **13b**:

| Einstellung | Standard |
|---|---|
| `Zeige_Einheit` | an |
| `Einheit_Geld` | `-$` (leer = Kontowährung, z. B. `-EUR`) |
| `Einheit_Prozent` | `-%` |
| `Einheit_Pips` | `-P` |

Betroffen: Balance, Equity, Free, alle Geldwerte, Winrate, Max DD, Drift, ATR, SL, TP, Spread.

### Magic Number
`232351` — W=23, W=23, E=5, A=1. Das sind **6 Stellen**, nicht 5; streng
fünfstellig wäre `23235` (ohne das A). Frei änderbar im Input.

### Geprüft
- Zeilenraster 26 = `ZeileStufenStart()` ✅
- Panelhöhe 630 reicht für N=10, 13 und 15 ✅
- Leiter mit Standardwerten = Sheet auf den Cent ✅

## V.5 — 12.09.2026 (Manager-Kennzahlen)

**Datei:** `-WealthWarriors-EA-V.5-12.09.2026-.mq4`

### Neuer Dashboard-Block `---- ZIEL ----`
Die sieben Kennzahlen aus dem Manager-Sheet, alle gegengerechnet:

```
---- ZIEL ------------------------------------------
-Capital Final:  3350.21-$   |-Account Gain:  0.52-%
-Win Profit:       17.21-$   |-Min. W/R:      7.69-%
-Stop Loss:      2666.40-$   |-Max Loss:         13
```

| Feld | Formel | Sheet | EA |
|---|---|---|---|
| Win Profit | `Stufe1 × R` | 17,21 | ✅ |
| Capital Final | `Kapital + Win Profit` | 3.350,21 | ✅ |
| Account Gain | `Win Profit / Kapital × 100` | 0,52 % | ✅ |
| Stop Loss | `Kapital × (1 − Pct/100)` | 2.666,40 | ✅ |
| Max Loss Limit | `N` | 13 | ✅ |
| Min. W/R | `100 / N` | „8 % W/R" | 7,69 % ✅ |

Gegenprobe mit seinem Test (3333 / **7** Stufen / 1:2):
Win Profit **207,20** · Account Gain **6,22 %** · Capital Final 3.540,20 —
exakt die Werte, die er genannt hat.

### Manager-Begriffe in den Eingaben
| Input | Neue Beschriftung |
|---|---|
| `Kapital` | **INITIAL CAPITAL** – Gesamtbetrag … |
| `StufenAnzahl` | **TOTAL TRADES** – zugleich **MAX LOSS LIMIT** … |
| `ChanceRisiko` | **PAYOUT %** – 1:2 entspricht 200 % Payout … |

### Kapital-Stop: Bezugsgröße wählbar
Neu `Schutz_KapitalStop_Basis`:
- **1 = Initial Capital der Leiter** (wie im Manager) ← Standard
- 2 = Kontostand beim Start des EA

Vorher hing der Stop immer am Kontostand — bei einem Konto, das nicht gleich
dem Leiter-Kapital ist, hätte das Dashboard eine andere Zahl gezeigt als der
Schutz tatsächlich benutzt.

### Journal beim Start
Schreibt die ZIEL-Kennzahlen jetzt mit hinein.

### Geprüft
- Raster 30 = `ZeileStufenStart()` ✅
- Panelhöhe 690 reicht für N=7, 10, 13, 15 ✅
- Deklarationsreihenfolge Leiter → Handel → Maschine → Panel ✅

### Nicht gebaut (nach Absprache)
`Session Performance` (Events Won / Events Lost) — der Statistik-Block hat mit
Trades, W/L und Winrate bereits die Entsprechung.

## V.6 — 12.09.2026 (Zeilenhöhe + Spread-Filter)

**Datei:** `-WealthWarriors-EA-V.6-12.09.2026-.mq4`

### Korrektur: Zeilenhöhe des Managers ist 14, nicht 17
Ich hatte in V.4 nur den Initialwert `int g_DB_LH=17;` gesehen. Der wird aber zur
Laufzeit überschrieben:
```
extern int Dashboard_RowHeight=14;   // War bis V.203 fest auf 17 verdrahtet
g_DB_LH = Dashboard_RowHeight;       // Zeile 15084
```
→ `Dashboard_Zeile` jetzt **14**, Panelhöhe 690 → 730.

### Neu: Spread-Filter mit Presets je Asset
Der Manager V.241 hat **keinen** Spread-*Filter*, nur eine Anzeige. Bis V.5 gab es
hier `MaxSpreadPoints` (ein einzelner Wert, ab Werk 0 = aus). Ersetzt durch
Abschnitt **07b**:

| # | Preset |
|---|---|
| 0 | Filter aus |
| **1** | **automatisch nach Symbolnamen** (BTC / XAU+GOLD / GBP) ← Standard |
| 2 | eigener Wert |
| 3 | Bitcoin |
| 4 | GBPUSD |
| 5 | Gold |

Jedes Preset hat **Wert + eigene Einheit** (Points oder Pips), weil die Größen
sonst nicht vergleichbar sind:

| Preset | Standard | Einheit | → Points |
|---|---|---|---|
| Bitcoin | 1618 | Points | 1618 |
| GBPUSD | 50 | Pips | 500 (5-stellig) |
| Gold | 33 | Pips | 33 (2-stellig) / 330 (3-stellig) |
| eigen | 30 | Pips | 300 |

Die Pip-Umrechnung macht die Gold-Einstellung broker-unabhängig — egal ob der
Broker XAUUSD mit 2 oder 3 Nachkommastellen quotiert, 33 Pips bleiben 0,33 $.

**Dashboard:** `-Spread: 12-P / 330` — aktueller Wert und geltende Grenze,
rot sobald darüber. Preset steht im Journal beim Start.

### Geprüft
- Raster 30 = `ZeileStufenStart()` ✅
- Panelhöhe 730 reicht bei Zeilenhöhe 14 für N=7, 10, 13, 15 ✅
- `MaxSpreadPoints` restlos ersetzt ✅

---

# ÄNDERUNGS-ÜBERSICHT V.2 → V.6

| Version | Kern |
|---|---|
| **V.2** | Compile-Fehler `ObjectsTotal` + 10 Warnungen behoben · Zyklus endet auch beim Teil-Schluss (Freiläufer) |
| **V.3** | Freiläufer zeigt seine Stufe (`1 (St.5)`) · Obergrenze `Freilaeufer_MaxOffen` |
| **V.4** | **Kapital rechnet die Leiter neu** (Quelle ab Werk `1 - aus Kapital`) · gelber Rahmen · weiße Labels · Einheiten `5.01-$` · Symbol+Magic in den Kopf · Zeilenhöhe 13 |
| **V.5** | ZIEL-Block: Capital Final, Account Gain, Win Profit, Stop Loss, Max Loss, Min. W/R · Manager-Begriffe in den Inputs · Kapital-Stop-Basis wählbar |
| **V.6** | Zeilenhöhe 14 (Manager-Wert) · Spread-Filter mit Asset-Presets |

**Der 8,61-Effekt, den du in V.2 siehst, ist in V.4 behoben.** Ursache war
`LeiterQuelle = 2 - aus Startbetrag`; bei dieser Quelle wird `Kapital` ignoriert.

## V.7 — 12.09.2026 (Mindestkapital + Layout-Korrekturen)

**Datei:** `-WealthWarriors-EA-V.7-12.09.2026-.mq4`

### NEU: Mindestkapital — die Zahl hinter „Initial Capital"
Die rote Notiz `(€) 32.17 min.` im Sheet ist die **geometrische Summe**. Weil
`Stufe1 = Kapital / G` gilt und Stufe 1 mindestens 1 Währungseinheit groß sein
muss (Erbe aus dem Binäroptions-Handel), folgt:

```
Mindestkapital = G x Mindest_Stufe1
```

Gegen beide Screenshots geprüft:

| Kapital | N | G | Stufe 1 | Sheet | EA |
|---|---|---|---|---|---|
| 30 € | 7 | 32,17 | **0,93** | rot | rot ✅ |
| 33 € | 7 | 32,17 | **1,03** | normal | normal ✅ |
| 3.333 € | 13 | **387,24** | 8,61 | „387.24 min." | ✅ |

Neuer Input `Mindest_Stufe1` (Standard 1.0, 0 = Prüfung aus).
Neue Dashboard-Zeile:
```
-Min.Kapital:  387.24-$   |-Stufe 1:  8.61-$
```
Beide Werte plus `|-Init.Cap.:` werden **rot**, wenn es nicht reicht — und die
Statuszeile schreibt:
`> ACHTUNG: Stufe 1 ist 0.93-$ - mindestens 32.17-$ Kapital noetig`

### Behoben: RESET klebte im BUY-Knopf
Rechenfehler: RESET saß **eine Textzeile** tiefer (14 px), die Knöpfe sind aber
**18 px** hoch → 4 px Überlappung. Genau im dritten Screenshot zu sehen.
Der Abstand richtet sich jetzt nach der Knopfhöhe (`Dashboard_KnopfAbst = 28`,
Untergrenze automatisch `Knopfhöhe + 2`).

### Behoben: Wert klebte an der Beschriftung
`-Freilaeufer:` ist 13 Zeichen lang und stieß bei Wert-Offset 78 direkt an.
- umbenannt in **`-Restoffen:`**
- Spaltenabstände jetzt einstellbar und großzügiger:

| Input | Alt | Neu |
|---|---|---|
| `Dashboard_WertX` | 78 (fest) | **105** |
| `Dashboard_Spalte2X` | 235 (fest) | **240** |
| `Dashboard_Wert2X` | 315 (fest) | **345** |

Längste Beschriftung `-Capital Final:` endet bei x=99 < 105 ✅

### Weitere Änderungen
| Punkt | Neu |
|---|---|
| Max. Stufen | 15 → **20** (4 Knopfreihen à 5), Stufe16–20 als Einzel-Overrides |
| Panelhöhe | **automatisch** (`Dashboard_AutoHoehe`) — 717 px bei N=7 bis 773 px bei N=20 |
| Pause-Knopf | Rückfrage `Frage_Pause`, ab Werk **aus** |
| Durchgangs-Zähler | `-Durchgang: 3 (4 Stufen durch)` — zählt abgeschlossene Stufen im laufenden Durchgang, wird mitgespeichert |
| SL-Text | `1.00 x ATR = 24.8-P` → `1.00xATR 24.8-P` (Platz für Spalte 2) |

### Geprüft
- Raster 31 = `ZeileStufenStart()` ✅
- Knopfabstand 28 ≥ Knopfhöhe 18 + 2 ✅
- Spaltenkollisionen für die längsten Labels/Werte durchgerechnet ✅
- Panelhöhe automatisch für N = 7, 13, 15, 20 ✅

## V.8 — 12.09.2026 (Knopfabstände symmetrisch)

**Datei:** `-WealthWarriors-EA-V.8-12.09.2026-.mq4`

### Die Ursache
Die Knopfreihen hingen am **Textzeilen-Raster**: `Y(z + reihe * 2)` = 2 Zeilen
à 14 px = **28 px Pitch**. Bei 18 px Knopfhöhe blieben senkrecht **10 px** Luft —
waagerecht dagegen nur **4 px**. Das ist der 2,5-fache Abstand, den du gesehen hast.

### Die Lösung
Die Knöpfe sind jetzt vom Textraster **entkoppelt** und werden in Pixeln gesetzt.
**Eine** Lücke bestimmt beide Richtungen:

| Input | Wert | Wirkung |
|---|---|---|
| `Dashboard_KnopfH` | 18 | Knopfhöhe |
| `Dashboard_KnopfLuecke` | **4** | Lücke **waagerecht UND senkrecht** |
| `Dashboard_KnopfSpalten` | 5 | Knöpfe je Reihe |

Reihen-Pitch = Knopfhöhe + Lücke = **22 px** (vorher 28).

| | vorher | jetzt |
|---|---|---|
| waagerecht | 4 px | 4 px |
| senkrecht | 10 px | **4 px** |
| Block bei 3 Reihen | 84 px | **66 px** |
| Block bei 4 Reihen | 112 px | **88 px** |

### Überlappungs-Test (alle Reihen)
```
Reihe 1: y 451..469 | naechste ab 473 | Luft 4 px  OK
Reihe 2: y 473..491 | naechste ab 495 | Luft 4 px  OK
Reihe 3: y 495..513 | naechste ab 517 | Luft 4 px  OK
Reihe 4: y 517..535 | naechste ab 539 | Luft 4 px  OK
Aktionsreihe -> RESET:               Luft 4 px  OK
```

### Panelhöhe (automatisch)
| N | Knopfreihen | Panel |
|---|---|---|
| 7 | 2 | 711 px |
| 13 | 3 | 725 px |
| 15 | 3 | 725 px |
| 20 | 4 | 753 px |

Die Spaltenzahl ist jetzt ebenfalls einstellbar — bei `Dashboard_KnopfSpalten = 4`
ergeben 20 Stufen fünf Reihen, bei 10 nur zwei.

## V.9 — 12.09.2026 (größte Version: Indikatoren, Kopfleiste, Stufen-Logik)

**Datei:** `-WealthWarriors-EA-V.9-12.09.2026-.mq4` — 3.676 Zeilen, **193 Einstellungen**, 19 Auswahllisten, 11 Klassen.

### 1. Neue Stop-Loss-Modi (Vorbild `EMA8-VWAP-Cross-Pro-V.25`)
| # | Modus |
|---|---|
| 1 | Vielfaches des ATR |
| 2 | feste Pips |
| 3 | letzte Gegenkerze |
| **4** | **Swing-Tief/Hoch der letzten N Kerzen** (`SL_Swing_Kerzen = 10`) |
| **5** | **Tief/Hoch der Einstiegskerze** |
| **6** | **Tief/Hoch einer Kerze aus einem ANDEREN Timeframe** — z. B. M15-Kerze beim M1-Einstieg |
| **7** | **der weiteste** aus Swing, Einstiegskerze und ATR |

Dazu `SL_Puffer_Pips` (2.0) als Zusatzabstand hinter der Struktur.
Rückfall-Kette: gewählter Modus → ATR → feste Pips. So steht nie eine Position ohne Stop.

### 2. Logische Stufe — der Fehlklick-Schutz
Zwei getrennte Größen: `g_logischeStufe` (die Leiter-Rechnung) und `g_aktStufe` (was gehandelt wird).

```
-Stufe:    8 / 15           |-Risiko:       147.06-$
-logisch:  3   ABWEICHUNG   |-dessen Ris.:   19.37-$
```

Rückfrage-Dropdown `Frage_Stufe`: 1 = nie · **2 = nur bei Abweichung** ← Standard · 3 = immer.
`Max_Stufensprung = 2` erzwingt die Frage immer bei größeren Sprüngen.

Text der Rückfrage:
```
Stufe 8 aktivieren?

Letzte Stufe:   2  (verloren, -13.40)
Logisch waere:  3  (Risiko 19.37)
Gewaehlt:       8  (Risiko 147.06)

Das ist 7.6x mehr Risiko als die logische Stufe.
```

**`StufenFolge` — beantwortet die offene A/B/C-Frage, Standard = C:**
| # | Verhalten |
|---|---|
| **1** | **Defizit entscheidet** — die Leiter sucht die Stufe, deren Gewinn das Defizit deckt. Ein Fehlklick repariert sich selbst ← Standard |
| 2 | der Hand folgen (von der gehandelten Stufe aus) |
| 3 | bei der eigenen Rechnung bleiben |

### 3. Letzte Stufe mit Ergebnis
`-Letzte St.:  2   VERLOREN` — grün/rot nach dem Vorzeichen.

### 4. Kopfleiste oben rechts (Manager-Vorbild)
`EMA  S  VW  ON  X  [-]` — jeder einzeln abschaltbar.

| Knopf | Funktion |
|---|---|
| EMA | EMA-Linie ein/aus |
| S | Kursskala festhalten (`CHART_SCALEFIX`) |
| VW | VWAP-Linie ein/aus |
| ON | Handel scharf/aus — blockiert den Einstieg |
| X | alles schließen (mit Rückfrage) |
| [-] | Panel einklappen → nur Titel + Kopfleiste, 29 px hoch |

Zustand aller Schalter überlebt den Neustart.

### 5. EMA- und VWAP-Linie (Modul `CIndikator`)
Einstellungen aus `EMA8-VWAP-Cross-Pro-V.25` übernommen:
- **EMA**: Periode 8, `MODE_EMA`, `PRICE_CLOSE`, **weiß**, Stärke 2, eigener Timeframe möglich, Trendfärbung optional (ab Werk aus)
- **VWAP**: Neustart täglich/wöchentlich/monatlich/Stunde/rollend, Kursquelle typisch/gewichtet/Median/Schluss/Eröffnung, DodgerBlue, Stärke 2
- `EMA_UeberVWAP = true` — EMA liegt über dem VWAP
- `Linien_Kerzen = 300` — gezeichnet wird nur bei **neuer Kerze** oder Knopfdruck, nicht jeden Takt

### 6. Kleinkram
| Punkt | Neu |
|---|---|
| `Text_Restoffen` | Beschriftung frei wählbar, ab Werk wieder **`-Freilaeufer:`** |
| `Farbe_KnopfRahmen` | getrennt vom Panel-Rahmen (beide ab Werk `clrGold`) |
| Zeilenhöhe | 14 → **13** |
| Panelhöhe | 677 px (N=7) bis 716 px (N=20) |

### Geprüft
- Raster 32 = `ZeileStufenStart()` ✅
- Klammern ausgeglichen, keine MQL5-Aufrufe ✅
- alle 39 neuen Externs und 7 neuen Globals aufgelöst ✅
- doppelter `Zustand.Stelle_Her()` in `OnInit` entfernt ✅

**Nicht kompiliert** — größte Version bisher, ~900 neue Zeilen.

## V.10 — 12.09.2026 (Stufen-Folge-Modi + LOGISCH-Knopf)

**Datei:** `-WealthWarriors-EA-V.10-12.09.2026-.mq4`

### Klarstellung zur Sprunggrenze
Missverständnis aufgelöst: **`Frage_Stufe = 2 (nur bei Abweichung)` ist der Standard**
und fragt bereits bei *jeder* Abweichung — auch bei logisch 3 → geklickt 4.

`Max_Stufensprung` ist **kein** „ab hier wird gefragt", sondern ein **Sicherheitsnetz**
für den Fall, dass jemand `Frage_Stufe = 1 (nie)` einstellt. Bei Modus 2 ist er wirkungslos.
Zusätzlich dient er ab V.10 als Deckel für Stufen-Folge 5.

### Drei zusätzliche Stufen-Folge-Modi
| # | Modus | Nach manuell Stufe 8 (logisch war 3), verloren |
|---|---|---|
| **1** | Defizit entscheidet ← Standard | Stufe, die das gewachsene Defizit deckt |
| 2 | der Hand folgen | 9 |
| 3 | bei der Rechnung bleiben | 4 |
| **4** | **Handwahl gilt EINMAL** | 4 — der Ausrutscher wird vergessen. **Achtung:** das Defizit bleibt stehen, wird aber nicht mehr über die Stufe gedeckt |
| **5** | **Deckel** | höchstens logisch + `Max_Stufensprung`. Greift schon **beim Klick**, damit gar nicht erst ein zu großer Einsatz in den Markt geht |
| **6** | **nur höher** | wie 1, aber die Stufe sinkt innerhalb eines Durchgangs nie |

### Knopf `-> 3` neben RESET
Setzt die Stufe auf die logische zurück. Die Beschriftung zeigt die Zielstufe,
und der Knopf **leuchtet gelb**, solange beide auseinanderlaufen.

### Neue Dashboard-Zeile
```
-Folge:  1 - Defizit      |-Rueckfrage:  2 - bei Abweichung
```

### Geprüft
- Raster 33 = `ZeileStufenStart()` ✅
- Klammern, MQL5-Aufrufe, Array-Deklarationen ✅
- `TOLOG` gezeichnet und behandelt ✅

## V.11 — 12.09.2026 (Fehlerbehebung aus dem Test)

**Datei:** `-WealthWarriors-EA-V.11-12.09.2026-.mq4`

### FEHLER 1 — die EMA malte durch das Dashboard
**Ursache:** Ich hatte zwei verschiedene Dinge in einen Schalter gepackt.
```
Segment(..., hinten);
  VWAP: hinten =  EMA_UeberVWAP = true   -> OBJPROP_BACK = true   OK
  EMA : hinten = !EMA_UeberVWAP = false  -> OBJPROP_BACK = false  FEHLER
```
`EMA_UeberVWAP` meint „EMA liegt über dem VWAP" (Reihenfolge der **beiden Linien**) —
ich hatte es als „EMA liegt im Vordergrund" (vor dem **Panel**) verwendet. Deshalb
war beim VWAP alles gut und nur die EMA malte durch.

**Behoben:** Beide Linien liegen jetzt **immer** hinten (`OBJPROP_BACK = true`).
Welche der beiden oben liegt, macht die **Zeichenfolge** — `ZeichneVWAP()` und
`ZeichneEMA()` sind getrennt und werden je nach `EMA_UeberVWAP` in der passenden
Reihenfolge gerufen. Beim Umschalten werden alle Segmente verworfen und neu
angelegt, damit die Reihenfolge auch dann stimmt.

### FEHLER 2 — Kopfknöpfe: Reihenfolge und Abstand
- Reihenfolge jetzt **`ON · EMA · VW · X · S · [-]`**
- Der Abstand zur Panelkante war **1 px** (`Y(0) - 3` = 17 bei Panelkante 16).
  Jetzt von der **Panelkante** gemessen: `Kopf_RandOben = 5`
- Eingeklappt: Panelhöhe = `Knopfhöhe + 2 × Rand` = 25 px → **5 px oben, 5 px unten, mittig**

### FEHLER 3 — keine Rückfragen an den Kopfknöpfen
Neu, alle ab Werk **an** (wie im Manager):
`Frage_Kopf_ON` · `Frage_Kopf_EMA` · `Frage_Kopf_VW` · `Frage_Kopf_S`
(`[-]` bleibt ohne Rückfrage.)

### FEHLER 4 — Statistik überlebte den Neustart nicht *(aus dem Screenshot gefunden)*
Im Bild stand `-Heute: 70.33-$` neben `-Trades: 0` und `-Letzte St.: 1 VERLOREN`
bei `-Soll: 0.00-$`. Ursache: `TAGPL` wurde gespeichert, die **Zähler nicht**.

Neu gespeichert: `ANZTR ANZW ANZL SUMG SUMV LTICK LSOLL LIST LLOTS LGEW`
(22 → 32 Zustandsfelder).

Zusätzlich: **„GEWONNEN/VERLOREN" erscheint erst, wenn wirklich ein Trade
geschlossen wurde.** `g_letzteStufe` wird schon beim *Eröffnen* gesetzt — daran
durfte der Status nicht hängen. Solange die Position läuft, steht dort `1   laeuft`.

### FEHLER 5 — Knopffarben
- BUY: blau → **grün** `C'0,130,60'`, weiße Schrift
- PAUSE: schwarze Schrift auf dunkelgrau war unlesbar → **weiß**, nur im
  Pause-Zustand (goldener Grund) bleibt sie schwarz

## TEIL 8 — *(ausstehend)*

---

## V.12 — SAMMLUNG (noch nicht gebaut)

Stand 12.09.2026. Der Nutzer testet V.10/V.11 und sammelt Aenderungen,
bevor die naechste Datei entsteht. Diese Liste ist der Bauauftrag.

### 1. ATR-Multiplikatoren getrennt
`SL_Mult` und `TP_Mult` wirken beide auf DENSELBEN ATR-Grundwert.
`SL_Mult = 3.0` ab Werk. Der frueher angedachte dritte `ATR_Multiplier`
entfaellt: `Basis * 2 * 1.5` ist dasselbe wie `Basis * 3.0`, also
rechnerisch ueberfluessig und nur eine zusaetzliche Fehlerquelle.

### 2. Echtes Chance-Risiko-Verhaeltnis + Warnmeldung
Neue Dashboard-Zeile `-R:R echt:` neben dem R:R der Leiter.
Herleitung je TP-Modus:

| TP-Modus | echtes R:R |
|---|---|
| 1 - aus dem R:R der Leiter | = Leiter-R:R, passt IMMER |
| 2 - Vielfaches der SL-Strecke | = `TP_Mult` |
| 3 - Vielfaches des ATR | = `TP_Mult / SL_Mult` |

Die Abweichung ist NICHT in jedem Waechter-Modus folgenreich:

| Waechter | Wirkung bei Leiter 1:2 und echtem 1:6.67 |
|---|---|
| 1 - alles zu | schliesst bei 2R, Leiter bekommt genau ihren Zielgewinn |
| 2 - Teil, Rest laeuft | Teil bei 2R raus, Rest laeuft als Freilaeufer weiter |
| 3 - Teil max 50% | wie 2, nur gedeckelt |
| **4 - nur fester TP** | **laeuft bis 6.67R durch, Gewinn weit ueber Plan** |
| 5 - Gesamtziel | schliesst beim Kontoziel, unabhaengig vom R |

Daher: Zeile IMMER sichtbar, gelb sobald die Werte auseinanderlaufen.
Rotes ACHTUNG nur im Waechter-Modus 4, wo es die Leiterrechnung
tatsaechlich trifft. Text sagt dazu, WAS passiert:

    -R:R Leiter: 1:2 (200%)   |-R:R echt: 1 : 6.67
    > ACHTUNG: Leiter ist auf 200% ausgelegt, eingestellt ist 1:6.67
      Waechter Modus 2 nimmt bei 2R heraus, der Rest laeuft als Freilaeufer

Beim Start zusaetzlich ins Journal. Schalter `Warnung_RR_Abweichung`,
ab Werk an.

### 3. Neue Werkseinstellung der Leiter
| Eingabe | V.11 | V.12 |
|---|---|---|
| `Kapital` (INITIAL CAPITAL) | 3333.0 | **1000.0** |
| `StufenAnzahl` (TOTAL TRADES) | 13 | **10** |
| `ChanceRisiko` (PAYOUT %) | `RR_2_0` | **`RR_3_0`** |

Ergibt: Faktor 1.3333, Teiler 50.27, Stufe 1 = 19.89,
Win Profit 59.67, Capital Final 1059.67, Account Gain 5.97%.
Stufen 19.89 / 26.52 / 35.36 / 47.15 / 62.87 / 83.82 / 111.76 /
149.02 / 198.69 / 264.92 = 1000.00 genau.
Mindestkapital bei `Mindest_Stufe1 = 1.0` nur 50.27, also unkritisch.

### 4. Knopfreihe mittig — 7 links / 7 rechts
Gemessen in V.11: Rahmen laeuft von `Dashboard_X - 6` = 14 bis 484.
`KnopfBreite() = (470 - 24)/5 - 4 = 85`, Reihe also 5*85 + 4*4 = 441 px,
Beginn bei 20, Ende bei 461 -> **links 6, rechts 23**.
Mit Breite 88 waere die Reihe 456 px -> **links 6, rechts 8**. Immer schief,
weil die Knoepfe stur bei `Dashboard_X` beginnen, der Rahmen aber 6 px
weiter links.

Loesung NICHT ueber ein Verschieben der Knopfreihe (dann stuende sie 1 px
neben der Textspalte), sondern ueber den Rahmen:

    Rahmen von 13 bis 483  (Dashboard_X - 7 statt - 6)
    Text  beginnt bei 20 -> links  7
    Knopf beginnt bei 20 -> rechts 7   (20 + 456 = 476, 483 - 476 = 7)

Damit liegen Rahmen, Textspalte und Knopfreihe auf einer Linie. Die
Kopfknoepfe oben rechts bekommen denselben Rand und stehen bündig
ueber dem CLOSE-Knopf (`rechts = X() + Breite - 2*Rand` statt `- 18`).

Allgemein, damit es bei jeder Breite und Spaltenzahl stimmt:

    Dashboard_Rand = 7                                  // neue Eingabe
    bw = (Breite - 2*Rand - (Spalten-1)*Luecke) / Spalten
    Restpixel der Ganzzahldivision auf die ersten Knoepfe verteilen

Bei 470 / 5 Spalten / 4 Luecke geht das ohne Rest auf: 88 px je Knopf.

### 5. Text Freilaeufer
`Text_Restoffen` nennt in der Beschreibung beide Begriffe, das Dashboard
zeigt nur `-Freilaeufer:`.

### 6. Rueckfragen
`Frage_Stufe = 3` (immer fragen), `Max_Stufensprung = 1`.

### 7. Abstand ueber und unter dem Knopfblock
`Dashboard_BlockAbstand` (ab Werk 6), symmetrisch oben und unten.

### 8. Zeit- und Zaehlerzeilen
EA-Start, Sitzung, On-Time, GV seit Start, GV Sitzung, Leitern-Zaehler.

### 9. Warnung bei unsauber beendeter Sitzung
Herzschlag alle 30 s in eine GlobalVariable, `OnDeinit` setzt das
Sauber-Kennzeichen. Fehlt es beim Start, kommt eine Meldung.

### 10. Break-Even
BE bei X R, Neutralzone, und im BE-Versatz sind Spread und Kommission
mit abgedeckt. Wird der Trade auf BE ausgestoppt, bleibt die Leiter auf
derselben Stufe stehen.

### 11. Kopfknopf [-] sitzt schief  *(Test V.11)*
MT4 zentriert die Beschriftung eines OBJ_BUTTON selbst und rundet dabei ab.
`Kopf_KnopfB = 32` ist gerade, das Klammerpaar zusammen ungerade breit -
links bleibt 1 px weniger als rechts. Bei "ON" oder "VW" faellt das nicht
auf, ein Klammerpaar ist aber ein Rahmen.
Fix: `Kopf_KnopfB = 33` (ungerade), dazu `Kopf_Text_Min` / `Kopf_Text_Max`
als Eingabe. Ausserdem bekommt die Kopfleiste denselben rechten Rand wie
der Knopfblock: sie endet bei 470, die Stufenknoepfe bei 461, der Rahmen
bei 484 - dreimal verschieden.

### 12. Knopfblock: oben 0 px, unten bis 19 px  *(Test V.11)*
Gemessen bei `Dashboard_Zeile = 13`, Knopf 18 hoch, Luecke 4,
Reihenabstand 22, `ZeileStufenStart() = 33`, `y0 = Y(33) - 3 = 446`:

    20 Stufen = 4 Reihen   Block 446..530   SEP5 bei Y(40) = 540  -> oben -3 | unten 10
    13 Stufen = 3 Reihen   Block 446..508   SEP5 bei Y(39) = 527  -> oben -3 | unten 19

Zwei Fehler in `ZeileNachStufen()`:
1. `px = StufenZeilen() * KnopfAbstand()` zaehlt EINE LUECKE ZU VIEL -
   hinter der letzten Reihe kommt keine mehr.
2. Danach wird auf ganze Textzeilen aufgerundet, und der gesamte
   Ueberschuss landet UNTEN. Oben ragt der Block sogar 3 px in SEP4.

Neu:

    BlockHoehe = Reihen*KnopfH + (Reihen-1)*Luecke     // echte Hoehe
    Noetig     = BlockHoehe + 2*Dashboard_BlockAbstand
    Reihen     = aufgerundet(Noetig / LH)
    Versatz    = Reihen*LH - Noetig

`Y(zeile)` zieht `Versatz` ab, sobald `zeile >= ZeileNachStufen()`.
Probe mit Abstand 6: 20 Stufen -> BlockHoehe 84, Noetig 96, 8 Zeilen =
104, Versatz 8 -> 6/6. 13 Stufen -> 62, 74, 6 Zeilen = 78, Versatz 4 ->
6/6. Exakt bei jeder Stufenzahl.

### 13. Mindestkapital-Meldung ist ABGESCHNITTEN  *(Test V.11)*
Im Panel steht `> ACHTUNG: Stufe 1 ist 0.50-$ - mindestens 6648.51-$
Kapital no` - das Wort `noetig` passt nicht mehr in die Panelbreite.
Kuerzer fassen loest beides auf einmal:

    > ACHTUNG: Stufe 1 = 0.50-$, mind. 6648.51-$ Kapital

Die Zahl selbst ist richtig: 20 Stufen bei 1:2 ergeben Teiler 6648.52,
3333 / 6648.52 = 0.50.

### 14. AutoModus-Beschreibungen unverstaendlich  *(Test V.11)*
`1 - Reset nach Gewinn (Verlust = Stufe +1)` war zu knapp. Neu:

    1 - Gewinn -> Stufe 1 | Verlust -> eine Stufe hoch (klassische Leiter)
    2 - stur 1,2,3...N durch, Ergebnis egal
    3 - Ausgleich: Stufe deckt das echte Defizit (empfohlen)
    4 - Anti-Martingale: Gewinn -> hoch, Verlust -> Stufe 1
    5 - feste Stufe, kein Wechsel

Der Unterschied 1 zu 3 gehoert in die Startmeldung: Modus 1 rechnet in
der Theorie (nach jedem Verlust genau eine Stufe hoeher), Modus 3 in
echtem Geld - er nimmt die Stufe, deren Gewinn das TATSAECHLICHE Minus
deckt, inklusive Spread, Slippage, Kommission und Swap. Kostet ein Stop
mehr als geplant, ueberspringt Modus 3 eine Stufe.

### 15. Startfenster nach dem Vorbild des Managers V.241
Mechanismus aus `ShowPopup()` (V241_base.mq4 Zeile 14960) uebernehmen:

- `ENUM_POPUP_STYLE`: 0 = blockierend (MessageBox, wegklicken) |
  1 = Alert (blockiert nicht)
- `Popup_LineBreak = "|"` wird zum Zeilenumbruch, dazu automatischer
  Umbruch nach Zeilenlaenge (`PopupWrap`)
- `IsTesting() || IsOptimization()` -> `Print` statt Fenster
- `PopupN_ShowOnTFChange`, erkannt an `UninitializeReason() ==
  REASON_CHARTCHANGE` - sonst kommt das Fenster bei jedem
  Timeframe-Wechsel erneut
- `Popup_RepeatBlockMin` als Wiederholungssperre ueber eine
  GlobalVariable

Drei Fenster:

| Nr | Stil | Inhalt |
|---|---|---|
| 1 | blockierend | nur die Version |
| 2 | Alert | die AKTUELLEN Einstellungen, ausgerechnet |
| 3 | Alert | was die Modi bedeuten (Punkt 14) |

Fenster 2 wird besser als beim Manager: der zeigt festen Text, hier wird
er aus den echten Werten gebaut - Kapital, Stufen, R:R, Faktor, Stufe 1,
Win Profit, Mindestkapital, Modi im Klartext, dazu die Warnungen.

WICHTIG, aus dem Manager gelernt: die Hilfetexte gehoeren IN DEN CODE,
nicht in ein `extern string`. MT4 legt jeden Eingabewert in seinem
Parameterblock ab, und bei rund 3000 Zeichen scheitert das - der EA
haengt sich an den Chart, initialisiert aber nicht durch und zeichnet
gar nichts. Genau daran hing die Manager-Version V.160.

### 16. Statistik und Geldzaehler laufen auseinander  *(aus Foto 3 gefunden)*
Im Panel stand `Trades: 0`, `W/L 0/0`, `Winrate 0.00-%`, `P-Factor 0.00`,
`Sharpe 0.00` - daneben aber `Heute: -1063.01-$` und `Gesamt: -1063.01-$`.

Im laufenden Betrieb ist das unmoeglich: `Maschine.VerbucheErgebnis(pl, frei)`
und `Stats.Merke(...)` stehen in Zeile 2100 und 2101 direkt untereinander,
sie werden immer zusammen aufgerufen.

Ursache ist der Versionssprung. `GESPL` und `TAGPL` liegen seit V.1 in
GlobalVariables, die Zaehler `ANZTR / ANZW / ANZL / SUMG / SUMV` erst seit
V.11 (dort von 22 auf 32 Zustandsfelder erweitert). V.11 findet also das
Geld aus den V.1- bis V.10-Laeufen wieder, die Zaehler nicht.

Fix: Feld `STATEVER` in den Zustand. Passt die gespeicherte Nummer nicht
zur laufenden Version, kommt eine Journalzeile und die Statistik wird
sauber neu begonnen statt halb geerbt. Sofortabhilfe fuer den Nutzer:
RESET.

### 17. Max DD misst das ganze Konto  *(aus Foto 3 gefunden)*
`PflegeDrawdown()` (Zeile 1580) rechnet mit `AccountEquity()`, also der
Equity des GESAMTEN Kontos. Auf dem Testkonto laeuft zugleich der
SLTP-Manager - die angezeigten 1817.53 sind damit nicht der Rueckgang der
Leiter, waehrend Trades, Winrate, P-Factor und Sharpe daneben nur eigene
Tickets zaehlen. Zwei Massstaebe in einem Block.

Fix: eigene Equity-Kurve fuehren = Startbalance + eigenes realisiertes +
eigenes schwebendes Ergebnis. Neue Eingabe `DD_Bezug`:
`1 - nur die Leiter` (ab Werk) | `2 - ganzes Konto`.

Nebenbefund: `g_tagPL` speist die Tagesverlust-Grenze (Zeile 2332). Sie
steht auf 10 % der Startbalance, bei 85530 also 8553 - die -1063 sind weit
weg. Auf einem kleinen Konto koennte sich der EA mit einer geerbten Zahl
direkt nach dem Neustart selbst pausieren. Darum eine Journalzeile, woher
der wiederhergestellte Tageswert stammt.

### 18. Jeder Knopf einzeln einstellbar
Aufbau so, dass die Eingabeliste nicht explodiert:
- GEMEINSAME Vorgabe bleibt (`Kopf_KnopfB = 33`, `Kopf_KnopfH`,
  `Dashboard_KnopfH`, `Dashboard_KnopfLuecke`)
- JE KNOPF dann `_Breite`, `_Hoehe`, `_Farbe` (bei Schaltern `_FarbeAn` /
  `_FarbeAus`), `_Textfarbe`, `_Rahmen`, `_Text`
- `0` bzw. `clrNONE` heisst "nimm die gemeinsame Vorgabe"

13 Knoepfe: Kopfleiste ON EMA VW X S [-], Aktionen BUY SELL MAN PAUSE
CLOSE RESET "-> N". Alle Kopfknoepfe ab Werk 33 breit - gleich breit und
die Beschriftung sitzt mittig (siehe Punkt 11).

Die STUFENKNOEPFE bleiben auf der gemeinsamen Einstellung: das ist ein
Raster mit 5 Spalten, einzelne Breiten wuerden die Spalten zerreissen.
Farben aktiv / inaktiv / gesperrt bleiben wie gehabt.

Folge fuer den Aufbau: die Aktionsreihe kann nicht mehr mit
`i * (Breite + Luecke)` gesetzt werden, sondern laeuft aufsummierend -
und die Mittigkeit aus Punkt 6 rechnet mit der ECHTEN Summe statt mit
`5 * Breite`.

### 19. Klarstellung: welches Defizit meint AutoModus 3?
Das des LAUFENDEN DURCHGANGS, nicht seit EA-Start.

    g_defizit    offener Verlust DIESES Durchgangs, immer positiv  -> "-Defizit:"
    g_zyklusPL   Netto-Ergebnis DIESES Durchgangs, auch negativ    -> "-Zyklus:"
    g_gesamtPL   realisiert seit EA-Start                          -> "-Gesamt:"

`g_defizit` wird in `BeendeDurchgang()` (Zeile 1877) auf 0 gesetzt,
zusammen mit Stufe 1. Unterschied zu `g_zyklusPL`: das Defizit wird bei
Null gekappt, ein ueberschiessender Gewinn zieht es auf 0 statt ins
Minus. Solange die Leiter im Rueckstand ist, sind beide betragsgleich.

Das Ergebnis eines FREILAEUFERS zaehlt nicht ins Defizit, ausser
`Freilaeufer_ZaehltInsDefizit = true`. Sonst verfaelscht ein alter Rest
den neuen Durchgang.

Gehoert so in das Einstellungsfenster (Punkt 15).

### 20. FEHLER: Teil-Schluss prueft das Mindest-Lot nicht
Vom Nutzer erkannt. Bei MinLot 0.01 muss die Position mindestens 0.02
sein, sonst laesst sich nichts abspalten - BEIDE Haelften muessen fuer
sich `>= MinLot` sein.

`TeilSchluss()` (Zeile 2246) prueft nur gegen 0 und gegen die volle
Groesse:

    double teil = Sym.NormLot(vollLots * anteil);
    if(teil <= 0.0) { ... }
    if(teil >= vollLots) ganz = true;

Nie gegen `MinLot()`, und der REST gar nicht. Solange MinLot und LotStep
gleich sind (0.01 / 0.01), geht es zufaellig gut: der Rest ist dann
automatisch ein Vielfaches von MinLot. Bei MinLot 0.1 und Step 0.01
bricht es:

    vollLots 0.15, Anteil 50%  ->  teil = 0.07   unter MinLot 0.1, Broker lehnt ab
                                   Rest = 0.08   ebenfalls unzulaessig

Fehler 131 (invalid trade volume), und der Waechter versucht es im
naechsten Takt wieder -> Endlosschleife.

Neu:

    1. Teilbar?       vollLots >= 2 * MinLot    sonst gar nicht versuchen
    2. teil rechnen   NormLot(vollLots * Anteil)
    3. zu klein       teil < MinLot             ->  teil = MinLot
    4. Rest zu klein  vollLots - teil < MinLot  ->  teil = NormLot(vollLots - MinLot)

Beide Korrekturen gehoeren ins Journal:
- nach oben (3): es wird MEHR geschlossen als noetig. Die Leiter bekommt
  mehr als geplant, der Freilaeufer weniger. Unkritisch.
- nach unten (4): es wird WENIGER geschlossen, das Defizit ist NICHT
  gedeckt, der Durchgang endet nicht. Dafuer neue Eingabe
  `Teil_RestZuKlein`: `1 - ganz schliessen` | `2 - Teil lassen,
  Waechter laeuft weiter`.

Dazu eine Startpruefung: liegt die Position von vornherein unter
2 * MinLot, funktionieren Waechter-Modus 2 und 3 UEBERHAUPT NIE und
fallen stillschweigend auf Modus 1 zurueck. Text fuer das
Einstellungsfenster:

    ACHTUNG: Waechter-Modus 2 gewaehlt, Stufe 1 ergibt aber nur 0.01 Lot.
    Teil-Schluss braucht mindestens 0.02 (2 x MinLot). Der Modus wirkt
    wie Modus 1, bis die Stufen gross genug sind.

Beim Nutzer real: 3333 Kapital auf 20 Stufen sind 0.50 fuer Stufe 1, bei
BTCUSD mit 3077 Punkten Stop liegt das Lot weit unter dem Mindest-Lot.

### 21. Anzeige kompakter schreiben
**a) Leerzeichen um den Bindestrich raus.** Rund vierzig Stellen
(`TxtHandel`, `TxtAuto`, `TxtTP`, `TxtFrage`, `TxtFolge`, `TxtPuffer`,
`TxtZyklusEnde`, `TxtMinLot`, `TxtSL`, `TxtLeiterQuelle`):

    1 - MANUELL          ->  1-MANUELL
    3 - Ausgleich        ->  3-Ausgleich
    2 - bei Abweichung   ->  2-bei Abweichung

Kommt in einen Helfer `ModTxt(int nr, string txt)`, damit es nicht
vierzig Mal einzeln dasteht. Trenner als Eingabe `Text_ModTrenner = "-"`.

**b) Puffer bekommt das Waehrungszeichen.** In `TxtPuffer()` (Zeile 2891)
steht `DoubleToString(...)` statt `Geld(...)`:

    3 - Ziel 176.48   ->   3-Ziel 176.48-$
    1 - 50.00         ->   1-50.00-$

Bei Modus 2 (Prozent-Puffer) bleibt es `-%`.

**c) Faktor kuerzer.** Zeile 3229 macht stur `DoubleToString(g_faktor, 4)`
= `1.5000`. Neu: `Dashboard_FaktorDez` einstellbar PLUS automatisches
Abschneiden der Nullen am Ende:

    1:2   Faktor 1.5000  ->  1.5
    1:3   Faktor 1.3333  ->  1.3333

So wird 1.5 kurz und 1.3333 behaelt seine Genauigkeit, ohne dass die
Stelle je nach R:R nachgestellt werden muss. Das Abschneiden gilt NUR
fuer den Faktor - Geldbetraege behalten ihre zwei Stellen.

**d) Win Profit mit Prozent.**

    -Win Profit: 59.67-$ (5.97-%)   |-Min. W/R: 5.00-%

Das ist dieselbe Zahl wie `-Account Gain:`
(`AccountGainPct() = Zielgewinn() / KapitalBasis() * 100`, Zeile 844).
Klarstellung fuer den Nutzer: es ist NICHT eine Stufe, sondern der Gewinn
einer komplett durchgelaufenen Leiter - was ein erfolgreicher Durchgang
aufs Kapital bringt. OFFEN: soll die eigene `-Account Gain:`-Zeile dann
raus? Der Platz waere frei.

---

## EINSCHAETZUNG V.11 -> V.12

Die LEITER-MATHEMATIK bleibt unangetastet: Stufenbetraege, Faktor,
Defizit-Buchhaltung, Stufenwechsel, Zyklus-Ende, Freilaeufer - Zeile fuer
Zeile identisch zu V.11.

Von den 21 Punkten aendern nur DREI das Verhalten am Markt:

| # | Punkt | Wirkung |
|---|---|---|
| 1 | `SL_Mult` / `TP_Mult` getrennt | SL und TP landen woanders -> anderes Lot. Echte Aenderung |
| 20 | Teil-Schluss prueft MinLot | Fehlerbehebung. Verhindert Fehler 131 und Endlosschleife |
| 10 | Break-Even | Neues Verhalten im Markt |

Alle uebrigen sind Anzeige, Aufbau, Texte, Werkseinstellungen,
Startfenster, Statistik - der EA handelt danach exakt wie vorher.

EMPFEHLUNG: Break-Even (Punkt 10) aus V.12 herausnehmen und zu V.13
machen. Ein BE-Stop ist weder ein voller Verlust noch ein Gewinn und
bricht damit die binaere +-1R/+2R-Rechnung der Leiter. So bleibt V.12
eine Version, in der Fehler und Anzeige getestet werden koennen, ohne
dass sich das Handelsverhalten mitverschiebt.

Zwei Nebenwirkungen:
- Werkseinstellungen aendern sich (1000 / 10 Stufen / 1:3,
  `Frage_Stufe = 3`, `Max_Stufensprung = 1`). V.12 ist fuer MT4 ein
  anderer EA, es gelten also die neuen Vorgaben, nicht die bisherigen
  Werte im Chart. OFFEN: sollen die Standards doch wie in V.11 bleiben?
- Die Statistik wird einmalig zurueckgesetzt (Punkt 16, `STATEVER`).
  Die -1063.01 verschwinden, dafuer stimmen Zaehler und Geld danach
  ueberein.

---

## BLATT-SCREENSHOT V3.0.12 - VOLLSTAENDIG NACHGERECHNET

Diesmal mit **Payout 300 %** (R = 3), also einer Kombination, die vorher
nie geprueft war. Kapital 3333, Total Trades 13, Win Trades 1.

| Blatt | Formel | Ergebnis |
|---|---|---|
| `(€) 123.28 min.` | `G = (f^13-1)/(f-1)`, f = 4/3 | 123.28 OK |
| Win Profit €81.11 | `a1 * R`, a1 = 3333/123.28 = 27.04 | 81.11 OK |
| Capital Final €3,414.11 | `K + WinProfit` | 3414.11 OK |
| Account Gain 2.43 % | `WinProfit / K * 100` | 2.43 OK |
| Stop Loss €2,666.40 | `K * (1 - 20%)` | 2666.40 OK |
| 8 % W/R | `WinTrades / TotalTrades * 100` | 7.69 OK |
| Sessions Required 1 | `aufgerundet(66.66 / 81.11)` | 1 OK |
| Daily Capital Final €3,399.66 | `K * 1.02` | 3399.66 OK |

`StopLossNiveau()` in V.11 rechnet bereits `basis * (1 - Pct/100)` -
stimmt also schon mit dem Blatt ueberein.

### Aufbau des Blatts (Reihenfolge fuer das Panel)

    CALCULATIONS    Initial Capital (+ "min."), Total Trades,
                    Win Trades (+ "% W/R"), Payout %, Currency
    SESSION TARGET  Capital Final, Account Gain, Win Profit,
                    Stop Loss (+ "20%"), Max Loss Limit
    SESSION PERF.   Events Won (+ %), Events Lost (+ %)
    DAILY GOALS     Profit Target, Daily Goal Format,
                    Sessions Required, Account Gain, Capital Final
    OPTIONS         Stop Loss Alert %, Session End Alert, Low Trade
                    Alert, Auto-Copy Balance, Auto-Log Session,
                    Auto-Count Session

### 22. ZIEL-Bereich neu, in der Reihenfolge des Blatts
Drei Bloecke statt einem. Mit den neuen Werkseinstellungen
1000 / 10 Stufen / 1:2 (a1 = 8.82, Win Profit 17.65):

    ---- LEITER -------------------------------
    -Init.Capital:   1000.00-$  |-Min.Kapital:   113.33-$
    -Total Trades:   10         |-Win Trades:    1
    -Payout:         200-%      |-Min. W/R:      10.00-%
    -Stufe 1:        8.82-$     |-Faktor:        1.5

    ---- SESSION TARGET -----------------------
    -Capital Final:  1017.65-$  |-Stop Loss:     800.00-$ (20-%)
    -Win Profit:     17.65-$  (1.76-%)
                                |-Max Loss:      10

    ---- DAILY GOALS (geschaetzt) -------------
    -Profit Target:  2.00-%     |-Sessions:      1
    -Account Gain:   2.00-%     |-Capital Final: 1020.00-$

Neue Eingaben:

    Gewinn_Trades  = 1                      // Win Trades aus dem Blatt
    Tagesziel_Art  = 1-Prozent | 2-Geld     // Daily Goal Format
    Tagesziel_Wert = 2.0

Rechnung:

    Zielbetrag  = Kapital * Ziel/100  (bzw. der Geldbetrag direkt)
    Sessions    = aufgerundet(Zielbetrag / Win Profit)
    AccountGain = Zielbetrag / Kapital * 100
    CapFinal    = Kapital + Zielbetrag

Das Blatt schreibt bei DAILY GOALS "est.": der Account Gain dort ist
einfach das Ziel, NICHT `Sessions * Session-Gewinn`. Genauso rechnen,
sonst weicht es vom Blatt ab.

`Gewinn_Trades` AENDERT DIE LEITER NICHT. Stufe 1 haengt nur an Kapital,
Stufen und Payout. Der Wert multipliziert nur Win Profit und Min. W/R.
Ob ein Durchgang bei zwei Gewinnen erst spaeter endet, waere eine
Verhaltensaenderung - bleibt draussen, solange der Wert auf 1 steht.
OFFEN fuer V.13.

Dazu aus dem Blatt in den STATISTIK-Block:

    -Events Won:   1  (14-%)   |-Events Lost:  6  (86-%)

### 23. Account Gain und Win Profit in EINE Zeile
`AccountGainPct() = Zielgewinn() / Kapital * 100` - Account Gain IST Win
Profit, nur in Prozent statt in Geld. Beides sind PLANWERTE, keiner von
beiden bewegt sich beim Handeln; sie aendern sich nur bei Kapital,
Stufen oder Payout. Was laeuft, sind `-Zyklus:`, `-Defizit:`, `-Gesamt:`.

Entschieden: beide in eine Zeile, die eigene `-Account Gain:`-Zeile im
SESSION-TARGET-Block faellt weg.

    -Win Profit:  17.65-$  (1.76-%)

### 24. RICHTIGSTELLUNG: Break-Even, Trailing, Teilprofit sind NICHT drin
Der Nutzer nahm an, diese seien vom Manager uebernommen. Sie wurden
bewusst weggelassen, weil sie die binaere +-1R/+2R-Rechnung brechen -
seine eigene Aussage damals: "eigentlich macht die Breakeven- und
Teilprofitlogik gar keinen Sinn".

Was V.11 hat, ist der TEIL-SCHLUSS DES WAECHTERS (Modus 2 und 3). Der
stammt nicht vom Manager, sondern ist die Deckungsmechanik der Leiter:
es wird so viel herausgenommen, wie das Defizit deckt, der Rest wird
Freilaeufer.

Entscheidung: Break-Even kommt NEU in V.12, ab Werk AUS. Trailing in
V.13 - es kaempft gegen den festen TP und ergibt nur in Waechter-Modus 4
Sinn.

### 25. Werkseinstellung endgueltig
| Eingabe | V.12 |
|---|---|
| `Kapital` | 1000.0 |
| `StufenAnzahl` | 10 |
| `ChanceRisiko` | `RR_2_0` (1:2, 200 %) |

Ergibt: Faktor 1.5, Teiler 113.33, Stufe 1 = 8.82, Win Profit 17.65,
Capital Final 1017.65, Account Gain 1.76 %, Min. W/R 10.00 %.
Ersetzt die Angabe in Punkt 3 (dort stand 1:3).

### 26. Nur die eigene Magic Number
Bestaetigt. Oeffnen, Schliessen, Aendern und Zaehlen fassen schon in V.11
ausschliesslich eigene Tickets an. Die einzige Ausnahme ist Punkt 17:
`PflegeDrawdown()` misst ueber `AccountEquity()` das ganze Konto und
sieht damit den parallel laufenden SLTP-Manager. Wird auf die eigene
Kurve umgestellt, `DD_Bezug = 1-nur die Leiter` ab Werk.

---

## V.12 — 12.09.2026 (GEBAUT)

`-WealthWarriors-EA-V.12-12.09.2026-.mq4`, 4642 Zeilen, 295 Eingaben.
Break-Even ist NICHT enthalten - auf Wunsch des Nutzers erst V.13.

### Geprueft (Werkzeug, nicht kompiliert)
- Klammern: geschweift 443/443, rund 2566/2566, eckig 238/238, Endtiefe 0
- keine MQL5-only Aufrufe, keine Mehrfach-Array-Deklarationen
- entfernte Bezeichner `TP_AusRR`, `TP_Mult_Manuell`, `SL_ATR_Mult`,
  `Dashboard_X - 6`: keine Reste
- 89 verschiedene Objektnamen, keine Doppelung (ausser TITLE, gewollt)
- Geometrie nachgerechnet: siehe unten

### Geometrie, mit dem Simulationsskript belegt

    Rahmen 13..483   Knopfbreite 88   Reihe 456 px
    Knopfreihe 20..476   ->  links 7 | rechts 7
    Text beginnt bei 20  ->  links 7
    Kopfleiste endet 476 ->  rechts 7

    10 Stufen: 2 Reihen, Block 455..495, SEP 501  ->  oben 6 | unten 6
    13 Stufen: 3 Reihen, Block 455..517, SEP 523  ->  oben 6 | unten 6
    20 Stufen: 4 Reihen, Block 455..539, SEP 545  ->  oben 6 | unten 6

Rahmen, Textspalte, Stufenknoepfe und Kopfleiste liegen erstmals auf
denselben Kanten. V.11 hatte drei verschiedene: 470, 461, 484.

### Am Markt geaendert - genau eine Sache
Punkt 20, der Teil-Schluss prueft das Mindest-Lot. Alles andere ist
Anzeige, Aufbau, Text, Werkseinstellung, Startfenster, Statistik.
`SL_Mult` blieb bewusst auf 1.0 wie in V.11, damit SL, Lot und Verhalten
sich NICHT mitverschieben - sonst waeren Anzeige- und Verhaltensfehler
im Test nicht auseinanderzuhalten.

### Waehrend des Baus zusaetzlich gefunden und behoben

**Hoechststand und Rueckgang aus verschiedenen Quellen.**
Punkt 17 stellt `PflegeDrawdown()` auf die eigene Kurve um. Dabei waere
ein neuer Fehler entstanden: `g_peakEquity` wurde an drei Stellen aus
`AccountEquity()` gefuellt (CState, OnInit, RESET). Der EA haette dann
eine Kontoequity von 85530 mit einer Leiterkurve von 1000 verglichen und
sofort 84530 Rueckgang gemeldet. Loesung: EINE Quelle `Stats.DDBasis()`,
und der Hoechststand wird erst in OnInit gesetzt - in CState ist das
Handelsmodul noch nicht da, die eigene Kurve also nicht lesbar.

**Lot-Warnung haette nie ausgeloest.**
`BerechneLot(betrag, &slDist, &meldung)` gibt bei `slDist = 0` sofort 0
zurueck. Die Pruefung "Teil-Schluss braucht 2 x MinLot" bekam zunaechst
eine 0 uebergeben und waere immer stumm geblieben. Jetzt wird die echte
SL-Strecke uebergeben.

**Sichtbarkeiten.** `Key()` in CState und die `Txt*()` in CDashboard sind
privat; Herzschlag, Sauber-Kennzeichen und die Startfenster brauchen sie
von aussen. Dafuer `KeyP()` und die `Txt*P()` im oeffentlichen Teil.

### Offen fuer V.13
- Break-Even bei X R, Neutralzone, Spread- und Kommissionsdeckung im
  BE-Versatz; bei BE-Stop bleibt die Leiter auf derselben Stufe
- Trailing - kaempft gegen den festen TP, sinnvoll nur in Waechter-Modus 4
- `Gewinn_Trades > 1` auch im Zyklus-Ende wirksam machen (heute reine
  Planzahl, aendert die Leiter nicht)
- NICHT kompiliert: der Nutzer kompiliert selbst in MetaEditor

---

## V.13 — 12.09.2026 (FEHLERBEHEBUNG zu V.12)

### Der Fehler: feste Zeilennummern
`ZeileStufenStart()` lieferte fest 33, `ZeileAktionen()` fest
`ZeileNachStufen() + 12`. Das stimmte in V.11 genau, weil dort 33
Textzeilen ueber und 11 unter dem Knopfblock standen.

In V.12 kamen oben VIER Zeilen dazu (R:R echt, Win Trades, DAILY GOALS
mit zwei Zeilen) und unten DREI (Events Won/Lost, EA-Start/On-Time,
Sitzung/Leitern) - die Zahlen wurden nicht mitgezogen:

    V.11   Zeilen ueber dem Block: 33   eingetragen: 33   OK
           Zeilen unter dem Block: 11   eingetragen: 12   OK
    V.12   Zeilen ueber dem Block: 37   eingetragen: 33   UEBERLAPPUNG
           Zeilen unter dem Block: 14   eingetragen: 12   UEBERLAPPUNG

Folge im Test: der DAILY-GOALS-Block lag auf den Stufenknoepfen, die
Statuszeile auf BUY.

### Die Loesung: das Panel zaehlt selbst
`Zeichne()` merkt sich beim Durchlauf, bei welcher Zeile der Knopfblock
beginnt (`m_zStufen = z`) und bei welcher die Aktionsknoepfe stehen
(`m_zAktion = z`). `ZeileStufenStart()` und `ZeileAktionen()` geben nur
noch diese gemessenen Werte zurueck. Damit kann keine zusaetzliche
Textzeile mehr etwas ueberschreiben, egal wieviele dazukommen.

Dazu in `Baue()` der Aufruf `BaueKnoepfe()` VOR `Zeichne()` entfernt -
er haette mit den Zeilennummern des vorigen Durchlaufs gearbeitet.
`Zeichne()` legt die Knoepfe ohnehin am Ende selbst an, dann stehen
beide Nummern fest.

### Zweiter, kleinerer Fund
`ya = Y(ZeileAktionen()) - 3` liess die Statuszeile 1 px in die Knoepfe
ragen, sobald unter dem Block mehr Zeilen stehen. Die Aktionsreihe
haengt jetzt am selben `Dashboard_BlockAbstand` wie der Stufenblock,
ebenso `UnterKante()`.

### Abstand kleiner
`Dashboard_BlockAbstand` von 6 auf 3 - auf Wunsch ungefaehr soviel, wie
zwischen zwei Knoepfen Luft ist.

### Nachgerechnet

    gemessen oben 37 (Vorgabe 37)   unten 14

    10 Stufen: Block 504..544  SEP 547 (oben 3|unten 3)  Knoepfe ab 732  OK
    13 Stufen: Block 504..566  SEP 569 (oben 3|unten 3)  Knoepfe ab 754  OK
    20 Stufen: Block 504..588  SEP 591 (oben 3|unten 3)  Knoepfe ab 776  OK

Klammern 444/444, 2567/2567, 238/238, Endtiefe 0. Keine MQL5-Aufrufe,
keine Mehrfach-Array-Deklarationen. NICHT kompiliert.

### Lehre fuer die naechsten Versionen
Feste Zeilennummern im Panel sind eine Falle: sie brechen lautlos,
sobald irgendwo eine Zeile dazukommt. Das Pruefskript `zeilen.py` zaehlt
die `z++` im Quelltext und vergleicht sie mit den eingetragenen Zahlen -
bei jeder Panel-Aenderung laufen lassen.

### Break-Even
Wandert damit von V.13 auf V.14.

---

## V.14 — 12.09.2026 (Leerzeichen raus)

Auf V.13 aufgesetzt, enthaelt also die Behebung der Zeilenueberlappung.

### 1. Auswahllisten im Eingabefenster
94 Eintraege von `// 1 - Text` auf `// 1-Text` umgestellt. Das Dashboard
war schon in V.12 umgestellt - mit Leerzeichen standen die Texte nur
noch in den Aufzaehlungen, also dort, wo MT4 die Auswahllisten zeigt.
Die BESCHREIBUNGEN der Eingaben (`// [LEITER] 1 = aus dem Kapital ...`)
bleiben unangetastet, dort ist " - " Fliesstext.

### 2. Durchgang ohne feste Leerzeichen
Bis V.13:

    Paar("DGA", "-Durchgang:", ... "   (" ... " Stufen durch)")

Drei feste Leerzeichen. Bei zweistelligen Durchgaengen rutschte die
Klammer dadurch weiter nach rechts. Jetzt derselbe Trenner wie ueberall:

    5-(2 Stufen durch)        10-(9 Stufen durch)

### 3. Die restlichen Stellen im Panel
Alle auf `Text_ModTrenner` umgestellt, damit EIN Schalter das Aussehen
bestimmt:

| Zeile | vorher | nachher |
|---|---|---|
| Handel | `1-MANUELL  [AUS]` | `1-MANUELL-[AUS]` |
| ATR | `2312.5-P  (M5,14)` | `2312.5-P-(M5,14)` |
| logisch | `5   ABWEICHUNG` | `5-ABWEICHUNG` |
| Letzte St. | `5   laeuft` | `5-laeuft` |
| Letzte St. | `5   GEWONNEN` | `5-GEWONNEN` |
| Events Won | `3  (43-%)` | `3-(43-%)` |
| Max DD | `120.00-$  2.1-%` | `120.00-$-2.1-%` |
| Stop Loss | `800.00-$ (20-%)` | `800.00-$-(20-%)` |

Wer die Luft zurueck will, setzt `Text_ModTrenner` auf " - " - dann
aendern sich alle Stellen zugleich.

Klammern 444/444, 2567/2567, 238/238, Endtiefe 0. NICHT kompiliert.

---

## V.15 — 12.09.2026 (Vorzeichen, offene Lots, laufender Rueckgang)

### 1. Neuer Schalter `Zeige_Vorzeichen` (ab Werk an)
Zwei neue Helfer `GeldV()` und `ProzV()` setzen ein "+" vor positive
Werte. Sie gelten fuer alles, was ein ERGEBNIS, ein ZIEL oder ein
RISIKO ist - dort sagt das Vorzeichen etwas:

    Risiko, dessen Ris.   -8.82-$     (was die Stufe kostet)
    Defizit               -456.17-$   (eine Schuld)
    Ziel                  +473.81-$
    Schwebend, Zyklus     +/-
    frei-P/L              +/-
    Win Profit            +17.64-$-(+1.76-%)
    Profit Target         +2.00-%
    Account Gain (Tag)    +2.00-%
    Soll, Ist, Abweichung +/-
    Max DD, Akt. DD       -120.00-$--2.1-%
    Heute, Gesamt, Sitzung +/-

BEWUSST OHNE Vorzeichen bleiben BESTAENDE, da waere es sinnlos:
Balance, Equity, Free, Initial Capital, Min.Kapital, Stufe 1, Summe,
Capital Final, Stop Loss, Hoechststand.

Risiko und Defizit werden zugleich NEGATIV dargestellt. Das folgt der
Linie, die `-Soll:` schon seit V.5 hat (`Geld(-g_letztSoll)`): was Geld
kostet, steht mit Minus da.

### 2. Schwebend zeigt jetzt auch die Lots
Neue Funktion `CHandel::OffeneLots()`. Die Zeile lautet

    -Schwebend:  0.01/-50.00-$

statt nur `-50.00-$`.

### 3. Laufender Rueckgang
Bis V.14 stand nur MAX DD im Panel - der sagt, wie schlimm es EINMAL
war, nicht wie es GERADE steht. Neu in CStats:

    AktDrawdown()     = Hoechststand - aktueller Stand (nie negativ)
    AktDrawdownPct()  = derselbe Wert in Prozent

Neue Zeile im Statistik-Block:

    -Akt. DD:  -30.00-$--0.5-%   |-Hoechststand:  1017.65-$

### 4. Engere Texte
| Zeile | vorher | nachher |
|---|---|---|
| frei P/L | `-frei P/L:` | `-frei-P/L:` |
| offen | `1 + 0 frei` | `1+0-frei` |

### 5. Panelhoehe laeuft mit
`Baue()` setzt die Hoehe des Rahmens, BEVOR `Zeichne()` die Zeilen
gemessen hat. Mit der neuen Zeile waere der Rahmen 13 px zu kurz
geblieben. `Zeichne()` fuehrt die Hoehe jetzt am Ende nach - damit
stimmt sie auch bei jeder kuenftigen neuen Zeile von selbst.

### Nachgerechnet
    gemessen oben 37   unten 15
    10 Stufen: Block 504..544  SEP 547 (oben 3|unten 3)  Knoepfe ab 745  OK
    13 Stufen: Block 504..566  SEP 569 (oben 3|unten 3)  Knoepfe ab 767  OK
    20 Stufen: Block 504..588  SEP 591 (oben 3|unten 3)  Knoepfe ab 789  OK

Klammern 450/450, 2606/2606, 238/238, Endtiefe 0. NICHT kompiliert.

---

## V.16 — 12.09.2026 (Soll/Ist verstaendlich und richtig)

### Was die drei Zeilen bedeuten
`g_letztSoll` ist der BETRAG DER STUFE (positiv, z.B. 8.82),
`g_letztIst` das echte Ergebnis inklusive Spread, Slippage, Kommission
und Swap.

Zweck: das Defizit wird in ECHTEM Geld gefuehrt. Kostet ein Stop mehr
als gerechnet, verschiebt das die naechste Stufe. Diese Zeilen zeigen,
ob der Broker die Leiter teurer macht, als sie geplant war.

### FEHLER: bei einem Gewinn war der Vergleich sinnlos
Bis V.15 galt `abw = g_letztIst + g_letztSoll` - also IMMER gegen den
geplanten VERLUST. Bei einem glatten Treffer stand dann:

    Soll -8.82   Ist +17.64   Abweichung +26.46

Die 26.46 sagen nichts. Der Plan haengt vom Ausgang ab:

    Verlust -> die Stufe DARF g_letztSoll kosten       -> -8.82
    Gewinn  -> sie SOLL g_letztSoll * R bringen        -> +17.64

Neu:

    double soll = (g_letztGewonnen ? g_letztSoll * g_rWert : -g_letztSoll);
    double abw  = g_letztIst - soll;

Probe in beide Richtungen:

    Fall                           Plan   Ergebnis  Abweichung
    Stop zieht wie geplant        -8.82      -8.82        0.00
    Slippage beim Stop            -8.82     -10.00       -1.18
    Stop guenstiger               -8.82      -7.00       +1.82
    Treffer wie geplant          +17.64     +17.64        0.00
    Waechter nimmt frueher       +17.64     +12.00       -5.64
    Treffer mit Ueberschuss      +17.64     +19.00       +1.36

Die Formel `abw = Ergebnis - Plan` entspricht genau der Erwartung des
Nutzers: Soll -2000, Ist -1000 ergibt +1000.

HINWEIS: bei Waechter-Modus 2 und 3 nimmt der EA absichtlich frueher
heraus, sobald das Defizit gedeckt ist. Eine negative Abweichung ist
dort also KEIN Fehler, sondern die Deckungsmechanik.

### Beschriftungen deutlicher, und einstellbar
| bis V.15 | ab V.16 | Eingabe |
|---|---|---|
| `-Soll:` | `-Plan:` | `Text_Plan` |
| `-Ist:` | `-Ergebnis:` | `Text_Ergebnis` |
| `-Abweichung:` | `-Abweichung:` | `Text_Abweichung` |

Klammern 450/450, 2607/2607, 238/238, Endtiefe 0. NICHT kompiliert.

---

## V.17 — 12.09.2026 (Spread-Warteschlange, Automatik-Einstieg)

### Ausgangslage
Der Automatik-Modus hat bis V.16 GAR NICHTS eroeffnet - er sperrte nur
die Knoepfe. `OeffneStufe()` wurde ausschliesslich vom BUY/SELL-Knopf
aufgerufen. Die zweite Idee des Nutzers ist damit das fehlende Stueck,
das die Automatik ueberhaupt erst zur Automatik macht.

### 1. Warteschlange beim Spread
Bis V.16 wurde ein Knopfdruck bei zu hohem Spread verworfen: bestaetigen,
nichts passiert. Neu:

    extern bool Warte_Spread_An  = true;   // vormerken statt verwerfen
    extern int  Warte_Spread_Sek = 120;    // laengstens so lange, 0 = ohne Grenze

`DarfEinsteigen(grund, nurSpread)` meldet jetzt mit, ob ALLES andere
passt und einzig der Spread im Weg ist. Nur dann wird vorgemerkt - bei
gesperrtem Handel oder laufender Position waere Warten sinnlos.

`PruefeWarteschlange()` laeuft in jedem Takt:
- Zeitgrenze erreicht -> verworfen, mit Journalzeile
- weiter nur der Spread -> weiter warten
- etwas ANDERES dazugekommen -> verworfen, mit Grund
- alles frei -> Order geht auf

Ein zweiter Druck auf BUY oder SELL nimmt die Vormerkung zurueck. Die
Vormerkung ueberlebt den Neustart BEWUSST NICHT: eine Order, die vor
Stunden gewollt war, soll nicht ungefragt beim Hochfahren losgehen.

### 2. Automatik-Einstieg mit Richtung
    enum ENUM_RICHTUNG
      1 - nur Long
      2 - nur Short
      3 - abwechselnd: jeder neue Trade auf die andere Seite
      4 - Seite nur nach einem VERLUST wechseln

    extern ENUM_RICHTUNG Auto_Richtung    = RI_LONG;
    extern int           Auto_WarteKerzen = 1;        // 0 = sofort | 1 = naechste Kerze | N
    extern ENUM_ATR_TF   Auto_Kerzen_TF   = ATF_CHART;

`SetzeKerzenSperre()` merkt sich die Kerze beim Schluss eines Trades und
beim Umschalten auf AUTOMATIK. `KerzenOffen()` sagt, wieviele noch
fehlen; erst bei 0 steigt der EA ein.

SICHERHEIT: `PruefeAutomatik()` haengt an DREI Schaltern - Modus auf
AUTOMATIK, Handel ueber den ON-Knopf an, keine Pause. `HandelsModus`
steht ab Werk auf MANUELL, von selbst passiert also nichts. Der Aufruf
steht ganz am Ende von `OnTick`, damit Buchhaltung und Schutzgrenzen
zuerst laufen - sonst koennte der EA in eine gerade gezogene Notbremse
hinein eine neue Position eroeffnen.

`g_letzteRichtung` wird im Zustand gesichert, sonst finge der
Wechselmodus nach jedem Neustart wieder bei Long an.

### 3. Neue Panelzeile
    -Richtung:  3-abwechselnd   |-naechster:  SELL-in-2-Kerzen

Im Handmodus steht rechts ein Strich. Bei einer Vormerkung steht dort
`BUY-wartet-34s` in Gelb.

### Geprueft
Klammern 472/472, 2727/2727, 238/238, Endtiefe 0. Keine MQL5-Aufrufe.
Alle neuen Funktionen stehen VOR CDashboard (Zeile 3245) und vor OnTick.
Layout gemessen: oben 38, unten 15 - keine Ueberlappung bei 10, 13
oder 20 Stufen. NICHT kompiliert.

### Offen fuer V.18
Break-Even (steht seit V.12 auf der Liste).

---

## V.18 — 12.09.2026 (Kommentarfeld, weitere Automatik-Richtungen)

### 1. Kommentar frei zusammenbaubar
    extern string OrderKommentar      = "WW";
    extern bool   Kommentar_Version   = true;   // -> WW18
    extern bool   Kommentar_Stufe     = true;   // -> -S5
    extern bool   Kommentar_Durchgang = true;   // -> -D3
    extern bool   Kommentar_Magic     = false;  // -> -M232351

`CHandel::BaueKommentar(stufe)` setzt ihn zusammen und kuerzt auf 31.

Laengen geprueft:

    ab Werk                            WW18-S5-D3             10 Zeichen
    mit Magic                          WW18-S5-D3-M232351     18 Zeichen
    Grenzfall Stufe 20 / Durchgang 99  WW18-S20-D99-M232351   20 Zeichen
    langer Vorsatz                     WealthWarriors18-...   30 Zeichen

MT4 nimmt hoechstens 31 Zeichen an. Beim Schliessen haengt der Broker
noch `[sl]` bzw. `[tp]` an - bei zu langem Text faellt der eigene Teil
hinten weg. Der Nutzer hatte damit recht.

DESHALB WICHTIG: der EA erkennt seine Tickets NICHT am Kommentar,
sondern ausschliesslich an der Magic Number (7 Stellen im Quelltext).
Der Kommentar ist reine Lesehilfe im Terminal-Fenster - ein vom Broker
veraenderter Kommentar bringt die Leiter also nicht durcheinander.

### 2. Vier weitere Automatik-Richtungen
    5 - Seite erst nach N Verlusten IN FOLGE wechseln (Auto_WechselNach)
    6 - Richtung der letzten geschlossenen Kerze (gruen = Long)
    7 - gegen die letzte Kerze (Rueckkehr zum Mittel)
    8 - Kurs ueber der EMA = Long, darunter = Short

Modus 5 nutzt `g_verlusteSerie`, das die Leiter ohnehin fuehrt und bei
jedem Gewinn auf null setzt. Modus 8 rechnet die EMA direkt ueber
`iMA()`, damit es auch stimmt, wenn die Linie gar nicht gezeichnet ist.

VWAP als Richtungsgeber fehlt noch: `CIndikator` rechnet ihn nur beim
Zeichnen, der Wert waere bei abgeschalteter Linie veraltet. Dafuer
braeuchte es eine eigene Berechnung auf Abruf.

Klammern 475/475, 2760/2760, 238/238, Endtiefe 0. NICHT kompiliert.

---

## OFFEN: die beiden grossen Punkte

### A) Mehrere Leitern gleichzeitig (Slots)
Heute blockiert `DarfEinsteigen()` mit "es laeuft bereits eine
Leiter-Position". Das ist KEIN Versehen: der gesamte Zustand ist auf
EINE Leiter gebaut.

Betroffen waeren:
- `g_aktStufe`, `g_logischeStufe`, `g_defizit`, `g_durchgang`,
  `g_durchgAbg`, `g_zyklusPL`, `g_zyklusTrades`, `g_verlusteSerie`,
  `g_zyklusHatteVerlust` - neun Werte, die zu Feldern werden muessen
- 7 Stellen mit `OrderMagicNumber() != Magic`
- `CState`: ein eigener Schluesselsatz je Slot
- `CLeiterMaschine` und `CWaechter`: Defizit und Ziel je Slot
- Dashboard: Auswahl des Slots, Anzeige je Slot
- BUY/SELL: in welchen Slot?

Sauberster Weg, vom Nutzer selbst vorgeschlagen: **Magic + Slotnummer**.
Slot 0 = 232351, Slot 1 = 232352 und so weiter. Dann trennt MT4 die
Leitern selbst, und die Slotnummer ergibt sich aus
`OrderMagicNumber() - Magic`.

EINSCHAETZUNG: das ist der groesste Eingriff seit V.1 und gehoert in
eine eigene Version, in der sonst NICHTS geaendert wird. Halbherzig
gemacht, verrechnet sich die Defizit-Buchhaltung lautlos - und die
fuehrt echtes Geld.

### B) Einstieg ueber Stop-Orders am Pivot
Der EA schickt heute ausschliesslich Marktorders (`OrderSend` mit
OP_BUY/OP_SELL). Fuer Pivot-Einstiege braeuchte es:
- Erkennung von Pivot-Hoch und -Tief (`iHighest`/`iLowest`, wie die
  schon vorhandene Swing-Suche fuer den SL)
- OP_BUYSTOP / OP_SELLSTOP mit Lot aus dem Stufenbetrag
- Verwaltung schwebender Auftraege: Gueltigkeit, Nachziehen bei neuem
  Pivot, Loeschen bei Zyklus-Ende, Wiederherstellung nach Neustart
- `SammleOffene()` und der Waechter muessen zwischen schwebend und
  ausgefuehrt unterscheiden

Ebenfalls eine eigene Version wert.

---

## V.19 — 12.09.2026 (Richtungen nach VWAP, Kreuzung und Pivot)

    9  - Kurs ueber dem VWAP = Long, darunter = Short
    10 - EMA gegen VWAP: EMA darueber = Long. Nur FRISCHE Kreuzungen
    11 - Pivot-Ausbruch: Schluss ueber dem letzten Pivot-Hoch = Long,
         unter dem Tief = Short

    extern int Auto_CrossMaxKerzen = 3;   // NUR Richtung 10
    extern int Auto_PivotKerzen    = 20;  // NUR Richtung 11

### Wichtig: Werte auch ohne gezeichnete Linie
`CIndikator::Berechne()` lief bis V.18 NUR aus dem Zeichnen heraus. Bei
abgeschalteter EMA- oder VWAP-Linie waeren die Reihen leer oder
veraltet - die Modi 9 und 10 haetten danebengegriffen. Neu:
`SorgeFuerWerte()` rechnet einmal je Kerze nach, unabhaengig davon, ob
der Nutzer die Linien sehen will.

### Signal statt Dauerzustand
`AutoSignalOK()` als zusaetzliches Tor vor dem Einstieg:
- Modus 10: `CrossAlter()` zaehlt zurueck, bis EMA und VWAP die Seite
  tauschen. Ist die Kreuzung aelter als `Auto_CrossMaxKerzen`, wird
  nicht eingestiegen. Ohne das wuerde der EA bei jedem faelligen Takt
  einsteigen, auch wenn die Kreuzung Stunden her ist.
- Modus 11: ohne echten Ausbruch wird gewartet. Liegt der Schluss
  zwischen Pivot-Tief und -Hoch, passiert nichts.

Der Grund steht in der Statuszeile: "Automatik wartet: Kreuzung 7
Kerzen her, erlaubt sind 3".

### Pivot
`PivotWerte()` nutzt `iHighest`/`iLowest` ueber die letzten N
ABGESCHLOSSENEN Kerzen - dieselbe Technik wie die Swing-Suche fuer den
Stop-Loss seit V.9.

Klammern 490/490, 2828/2828, 238/238, Endtiefe 0. Alle neuen Funktionen
stehen nach `CIndikator Indi;` (3144) und vor CDashboard (3437).
NICHT kompiliert.

### Antwort auf die Frage nach der Zahl der Leitern
`WW_MAX_SLOTS = 10` ist meine Setzung, keine Grenze von MT4. Zehn
Leitern auf einem Symbol sind bereits sehr viel Risiko nebeneinander.

Der beschriebene Anwendungsfall - Slot 1 Long, Slot 2 Short als Hedge,
beide unabhaengig ab Stufe 1 - ist genau der Zweck. Jedes Ticket traegt
seine Slot-Magic, der EA weiss beim Schliessen also immer, zu welcher
Leiter und welcher Stufe es gehoert. Der zweite Fall (Nachlegen, wenn
der erste auf Break-Even steht) ist dieselbe Mechanik.

---

## V.20 — 12.09.2026 (Einstieg ueber Stop-Orders am Pivot)

Der EA schickte bis V.19 ausschliesslich Marktorders. Jetzt gibt es
einen zweiten Weg: ein schwebender Auftrag knapp ueber dem letzten
Pivot-Hoch oder unter dem Tief, der erst beim Ausbruch ausloest.

    extern ENUM_ENTRY_ART   Einstieg_Art        = EA_MARKT;  // 1 = Markt | 2 = Pivot-Stop
    extern ENUM_PIVOT_SEITE Pivot_Seite         = PS_BEIDE;  // beide | nach Richtung | Long | Short
    extern int              Pivot_Kerzen        = 20;
    extern ENUM_ATR_TF      Pivot_TF            = ATF_CHART;
    extern double           Pivot_Abstand       = 2.0;       // Pips ueber/unter dem Pivot
    extern int              Pivot_GueltigKerzen = 10;        // 0 = unbegrenzt
    extern bool             Pivot_Nachziehen    = true;
    extern bool             Pivot_LoeschenBeimEnde = true;
    extern bool             Pivot_Linien        = true;

### Warum SL und TP vom AUFTRAGSPREIS gerechnet werden
`EroeffneStop()` legt SL und TP schon beim Aufgeben fest, gemessen vom
Auftragspreis - nicht vom Kurs im Moment des Aufgebens. Sonst saesse der
Stop nach dem Ausloesen an der falschen Stelle und das Risiko der Stufe
waere verfehlt. Genau daran haengt aber die ganze Leiter-Rechnung.

### Gueltigkeit verwaltet der EA selbst
Kein Verfallsdatum in der Order - viele Konten lehnen das ab.
`Pivot_GueltigKerzen` wird ueber `iBarShift` gegen die Kerze des
Aufgebens geprueft.

### Der erste Treffer loescht den anderen
MT4 behaelt beim Ausloesen die Ticketnummer: aus OP_BUYSTOP wird OP_BUY
unter derselben Nummer. Deshalb wird `Maschine.MerkeTicket()` schon beim
AUFGEBEN gerufen - die Stufe steht damit fest, bevor der Auftrag zur
Position wird, und `UebernimmNeue()` ueberspringt das Ticket korrekt
(`TicketStufe(tk) > 0`).

`PivotPruefeAusloesung()` erkennt den Wechsel, loescht den Gegenauftrag
und setzt `g_letzteRichtung` - damit stimmt auch der Wechselmodus.

### Aufgeraeumt wird bei
- Stufe abgeschlossen (der alte Auftrag traegt noch deren Lot und
  Stop-Abstand - er muss neu gerechnet werden)
- laufender Leiter-Position
- RESET, Knopf CLOSE, zweitem Druck auf BUY/SELL
- `OnDeinit` NUR bei REASON_REMOVE und REASON_CHARTCLOSE. Bei einem
  Wechsel der Zeiteinheit bleiben die Auftraege stehen, sonst waere nach
  jedem Umschalten alles weg.

### Anzeige
    -Einstieg:  2-Pivot beide   |-Pivot:  H1.23450/T1.23000-BS liegt

Dazu zwei gepunktete Linien im Chart (`PVH`, `PVT`). Sie stehen in der
Ausnahmeliste von `RaeumeInhalt()`, ueberleben also das Einklappen.

### Gefundener Fehler beim Bauen
`PruefeAutomatik()` setzt `g_pvWunsch`, steht aber VOR dem Pivot-Modul.
MQL4 kennt keine Vorwaertsverweise auf Variablen - die Zustaende sind
deshalb in den globalen Block nach oben gewandert. Mit einem Skript
geprueft, das Deklaration gegen erste echte Nutzung stellt (Kommentare
ausgenommen): alle sauber.

### Geprueft
Klammern 543/543, 3127/3127, 238/238, Endtiefe 0. Layout gemessen:
oben 39, unten 15, keine Ueberlappung bei 10, 13 oder 20 Stufen.
NICHT kompiliert.

### Offen
- Slots (mehrere Leitern gleichzeitig) - der Plan steht in V.19
- Break-Even
- VWAP als Richtungsgeber ohne gezeichnete Linie ist seit V.19 moeglich

---

## V.21 — SAMMLUNG (noch nicht gebaut)

Der Nutzer hat ausdruecklich gesagt: erst sammeln, dann gemeinsam
durchgehen. NICHT bauen, bis er es sagt.

### 1. Anzeige, WAS gerade geplant oder hinterlegt ist
Heute sagt die Statuszeile nur, DASS gewartet wird. Der Nutzer will
sehen, WAS passieren wuerde: Seite, Einstiegskurs, Stop, Ziel.

Neue Zeile:

    -Auftrag:  BUYSTOP-4101.0-(St.3)   |-SL/TP:  4050.0/4200.0

Gefuellt in drei Faellen:
- ein schwebender Pivot-Auftrag liegt -> die ECHTEN Werte der Order
- eine Spread-Vormerkung laeuft -> die Werte, mit denen eroeffnet wuerde
- Automatik ist scharf und wartet auf Kerzen oder Signal -> die Werte,
  die beim naechsten Einstieg gelten wuerden

Steht nichts an: Strich. Die vorhandenen Zeilen `-SL:` und `-TP:` zeigen
weiter die STRECKE in Pips - die neue Zeile zeigt die KURSE.

Dazu die Statuszeile ausfuehrlicher, etwa:

    > Automatik wartet: Spread 1782 ueber Grenze 1618 | BUY vorgemerkt seit 34s

### 2. Pivot-Abstand in BEIDE Richtungen
Heute liegt der Auftrag immer AUSSERHALB des Pivots:

    BUYSTOP  = Pivot-Hoch + Pivot_Abstand
    SELLSTOP = Pivot-Tief - Pivot_Abstand

Der Nutzer will auch GENAU AUF dem Pivot oder DAVOR einsteigen koennen.
Sein Beispiel: Kurs 4000, Pivot-Hoch 4100. Der BUYSTOP soll wahlweise
bei 4099, 4100 oder 4101 liegen duerfen.

Rechnerisch geht das heute schon - ein NEGATIVER `Pivot_Abstand`
verschiebt beide Seiten symmetrisch nach innen:

    a = +2  ->  BUYSTOP 4100+2 = 4102   SELLSTOP 3900-2 = 3898   (aussen)
    a =  0  ->  BUYSTOP 4100          SELLSTOP 3900             (genau)
    a = -2  ->  BUYSTOP 4098          SELLSTOP 3902             (innen)

Es ist aber nirgends erklaert. Deshalb neu:

    enum ENUM_PIVOT_LAGE
      1 - genau auf dem Pivot
      2 - darueber hinaus (Ausbruch bestaetigt)
      3 - davor (frueher Einstieg, innerhalb der Spanne)

    extern ENUM_PIVOT_LAGE Pivot_Lage = 2;
    extern double Pivot_Abstand = 2.0;   // wirkt bei Lage 2 und 3

Bei Lage 1 wird `Pivot_Abstand` ignoriert. Der Broker-Mindestabstand
(`StopLevel`) wird weiter geprueft - liegt der Auftrag zu nah am Kurs,
wird er nicht aufgegeben und der Grund steht im Journal.

### 3. Einstieg erst beim N-ten Durchbruch
Der Nutzer will den Wiedereinstieg nach einem Fehlausbruch. Sein
Beispiel: Kurs 4000, Pivot 4100. Kurs geht auf 4105, faellt zurueck auf
4099, geht wieder ueber 4100 - ERST DANN soll eingestiegen werden.

    extern int Pivot_Durchbrueche = 1;   // 1 = sofort (wie V.20)
                                         // 2 = erst beim zweiten Durchbruch

Zaehlweise, je Seite getrennt:
- Zustand merken: liegt der Kurs ueber dem Pivot-Hoch oder darunter?
- Ein Durchbruch zaehlt beim WECHSEL von darunter nach darueber
  (bzw. von darueber nach darunter beim Tief)
- Der Zaehler wird zurueckgesetzt, sobald sich das Pivot selbst
  aendert - sonst zaehlt er Durchbrueche eines alten Niveaus mit

Der Auftrag wird erst aufgegeben, wenn `Zaehler >= Pivot_Durchbrueche - 1`
ist. Der letzte, entscheidende Durchbruch loest dann die Stop-Order aus.

OFFENE FRAGE an den Nutzer: zaehlt ein Durchbruch ueber den KERZENSCHLUSS
oder schon ueber den Docht (High/Low)? Der Docht reagiert schneller,
zaehlt aber jede Spitze mit. Vorschlag: einstellbar, ab Werk
Kerzenschluss.

Anzeige dazu:

    -Status:  wartet auf 2. Durchbruch (1 von 2)

### Bestaetigt
Die Frage des Nutzers nach der Zahl der Leitern: `Slots_Anzahl` wird
eine ganz normale Eingabe, wie "Maximal Trades" in seinem ORB-EA.
`WW_MAX_SLOTS = 10` ist nur die Obergrenze des Feldes im Quelltext, also
wie weit sich die Eingabe hochstellen laesst. Ab Werk 1.

### Weiter offen
- Slots (Plan steht bei V.19)
- Break-Even

### 4. Bloecke einzeln zuklappen  *(Wunsch des Nutzers)*
An jeder Trennlinie ein kleiner Schalter, der den Block darunter
zuklappt. Geht gut - das Panel zaehlt seine Zeilen seit V.13 selbst,
also rutscht alles darunter von allein hoch, samt Knopfblock,
Aktionsreihe und Rahmenhoehe.

Acht Bloecke:

    0  Kopf            Date, Broker, Balance, Equity, Symbol/Magic
    1  Modi            Handel, Auto, Waechter, Zyk-Ende, Richtung, Einstieg
    2  Markt           ATR, SL, TP, R:R, R:R echt
    3  LEITER          Quelle bis Drift/offen
    4  SESSION TARGET
    5  DAILY GOALS
    6  Letzter Trade   Letzte St., Plan, Ergebnis, Abweichung
    7  STATISTIK

### Wie das Ausblenden technisch geht
NICHT loeschen und neu anlegen - das kostet bei jedem Auf- und
Zuklappen hunderte Objekte. MT4 hat dafuer `OBJPROP_TIMEFRAMES`:

    ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);   // unsichtbar
    ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);  // sichtbar

`Lab()` setzt das je nach Zustand des laufenden Blocks. Die Objekte
bleiben also bestehen und werden nur aus- und wieder eingeblendet.

### Wie die Zeilen uebersprungen werden
Heute steht am Ende jeder Zeile `z++`. Neu:

    void Vor(int &z) { if(m_sichtbar) z++; }

und im Zeichnen `Paar(...); Vor(z);` statt `Paar(...); z++;`. Ist der
Block zugeklappt, bleibt z stehen - alle seine Zeilen landen
uebereinander auf derselben (unsichtbaren) Position, und die naechste
Trennlinie rueckt direkt unter die vorige.

Rund vierzig Stellen, mechanisch ersetzbar. Trennlinien zaehlen IMMER
mit, die bleiben ja stehen.

### Der Schalter
Ein kleiner Knopf am RECHTEN Ende jeder Trennlinie, Name `Z0` bis `Z7`,
Beschriftung `-` wenn offen, `+` wenn zu. In `OnChartEvent` wird jeder
Name mit dem Vorsatz `WW_Z` als Umschalter behandelt.

Eine OBJ_LABEL-Trennlinie ist in MT4 nicht anklickbar, es muss also ein
OBJ_BUTTON sein - darum der Knopf daneben und nicht die Linie selbst.

### Zustand
`g_zuBlock[8]` als Bitmaske in einer GlobalVariable (`ZUBLK`), damit die
Aufteilung einen Neustart ueberlebt. Dazu acht Eingaben
`Block_Kopf_Zu`, `Block_Modi_Zu` und so weiter fuer den Anfangszustand.

### Noch offen dabei
Soll auch der STUFENBLOCK selbst zuklappbar sein? Bei 20 Stufen sind
das vier Knopfreihen. Technisch etwas mehr Arbeit, weil `BlockHoehe()`
und `BlockZeilen()` dann 0 liefern muessen und die Knoepfe mit
ausgeblendet werden. Frage an den Nutzer.

---

## V.21 — 12.09.2026 (GEBAUT: Pivot-Lage, Durchbrueche, Auftragsanzeige, Bloecke)

### 1. Pivot-Lage
    enum ENUM_PIVOT_LAGE  1-genau auf dem Pivot | 2-darueber | 3-davor
    extern ENUM_PIVOT_LAGE Pivot_Lage = PL_DARUEBER;

`PivotPreis(niveau, oben)` rechnet daraus den Auftragspreis. Lage 2 legt
ihn nach AUSSEN (Ausbruch bestaetigt), Lage 3 nach INNEN in die Spanne
hinein - loest frueher aus, auch bei einem Anlauf, der das Pivot gar
nicht erreicht. Bei Lage 1 wird `Pivot_Abstand` nicht beachtet.

### 2. Einstieg erst beim N-ten Durchbruch
    extern int Pivot_Durchbrueche  = 1;          // 1 = sofort
    extern ENUM_DB_MESSUNG Pivot_DB_Messung = DB_SCHLUSS;

`PivotZaehleDurchbrueche()` zaehlt beim WECHSEL von darunter nach
darueber, je Seite getrennt, EINMAL JE KERZE (bei jedem Takt zu zaehlen
wuerde dieselbe Kerze mehrfach werten). Gemessen am Kerzenschluss oder
am Docht - Docht reagiert schneller, zaehlt aber jede Spitze mit.

Der Zaehler faengt von vorn an, sobald sich das Pivot-Niveau selbst
aendert; sonst zaehlte er Durchbrueche eines ueberholten Niveaus mit.

`DurchbruchReif(oben)` gibt die Seite erst frei, wenn
`Zaehler >= Pivot_Durchbrueche - 1` - der letzte Durchbruch loest die
Stop-Order dann aus.

### 3. Auftragsanzeige
    -Auftrag:  B4101.0/S3899.0   |-SL/TP:  4050.0/4200.0

Vier Faelle: schwebende Pivot-Auftraege (die ECHTEN Werte der Order),
Spread-Vormerkung, laufender Durchbruchszaehler, oder was beim naechsten
Einstieg gaelte. Die Zeilen `-SL:` und `-TP:` zeigen weiter die STRECKE
in Pips, die neue Zeile die KURSE.

### 4. Bloecke zuklappen
Neun Bloecke mit Schalter an ihrer Trennlinie:

    0 Kopf  1 Modi  2 Markt  3 LEITER  4 SESSION TARGET
    5 DAILY GOALS   6 Stufenknoepfe    7 Letzter Trade   8 STATISTIK

Zeilen je Block, aus dem Quelltext gezaehlt:

    {0: 5, 1: 7, 2: 4, 3: 12, 4: 2, 5: 2, 6: 0, 7: 3, 8: 8}
    dazu 11 Trennlinien und die Statuszeile = 54 Zeilen insgesamt
    oben 39 | unten 15 - deckt sich mit den Vorgaben im Erzeuger

**Technik:** kein Loeschen und Neuanlegen, sondern `OBJPROP_TIMEFRAMES`
auf `OBJ_NO_PERIODS`. Die Objekte bleiben bestehen und werden nur
ausgeblendet. `Lab()` und `Btn()` setzen das nach `m_sichtbar`.

**Zeilen ueberspringen:** 42 Inhaltszeilen von `z++` auf `Vor(z)`
umgestellt; `void Vor(int &z) { if(m_sichtbar) z++; }`. Die 11
Trennlinien und die Statuszeile behalten `z++`, die bleiben stehen.

**Der Schalter** ist ein OBJ_BUTTON rechts an der Trennlinie - ein
OBJ_LABEL ist in MT4 nicht anklickbar. Namen `Z0` bis `Z8`, in
`OnChartEvent` an GENAU ZWEI ZEICHEN erkannt, damit `ZYK`, `ZIE` und
`ZPL` nicht hineinfallen. Geprueft: kein Namenskonflikt.

**Zustand** als Bitmaske in `ZUBLK`, ueberlebt den Neustart. Neun
Eingaben in Abschnitt 13i legen den Anfangszustand fest.

### Layout in allen Kombinationen nachgerechnet
    alles offen        Panel 20..855   Block 530..614  Knoepfe 815  OK
    Kopf zu            Panel 20..790   Block 465..549  Knoepfe 750  OK
    Kopf+Modi+Markt zu Panel 20..647   Block 322..406  Knoepfe 607  OK
    LEITER zu          Panel 20..699   Block 374..458  Knoepfe 659  OK
    Stufen zu          Panel 20..771   Block 530..530  Knoepfe 731  OK
    alles zu           Panel 20..212   Block 114..114  Knoepfe 172  OK

Von 855 auf 212 Pixel. Keine Ueberlappung in keiner Kombination.

Klammern 566/566, 3306/3306, 264/264, Endtiefe 0. NICHT kompiliert.

### Weiter offen
- Slots (Plan bei V.19)
- Break-Even

---

## V.22 — 12.09.2026 (Abpraller am Pivot, Durchbruch feiner, klarere Namen)

### 1. Lage umbenannt
`darueber`/`davor` war fuer die Short-Seite irrefuehrend. Neu:

    1 - genau auf dem Pivot
    2 - HINTER dem Pivot   beim Hoch darueber, beim Tief darunter
    3 - VOR dem Pivot      beim Hoch darunter, beim Tief darueber

Die Rechnung war schon richtig, nur die Woerter nicht.

### 2. Dritter Einstiegsweg: ABPRALLER
    1 - Marktorder
    2 - AUSBRUCH   BUYSTOP ueber dem Hoch,  SELLSTOP unter dem Tief
    3 - ABPRALLER  BUYLIMIT am TIEF,        SELLLIMIT am HOCH

Ueber Kreuz: beim Abpraller liegt die Kaufseite am Tief. Fuer den
Handel INNERHALB der Spanne, wenn der Kurs am Pivot dreht statt
durchzubrechen.

Probe (Kurs 4000, Hoch 4100, Tief 3900, Abstand 2):

    AUSBRUCH
      Lage 1  BUYSTOP  4100.0   SELLSTOP  3900.0
      Lage 2  BUYSTOP  4102.0   SELLSTOP  3898.0
      Lage 3  BUYSTOP  4098.0   SELLSTOP  3902.0
    ABPRALLER
      Lage 1  BUYLIMIT 3900.0   SELLLIMIT 4100.0
      Lage 2  BUYLIMIT 3898.0   SELLLIMIT 4102.0
      Lage 3  BUYLIMIT 3902.0   SELLLIMIT 4098.0

Alle zwoelf liegen auf der richtigen Seite des Kurses, sind also
gueltige Auftragsarten.

`EroeffneStop()` beherrscht jetzt alle vier schwebenden Arten. Die
Pruefung des Broker-Mindestabstands DREHT SICH dabei um: bei STOP liegt
der Auftrag jenseits des Kurses, bei LIMIT diesseits. SL und TP haengen
neu an `IstKaufTyp()` statt an `== OP_BUYSTOP`.

Der Durchbruchszaehler folgt dem Pivot, AN DEM der Auftrag liegt: beim
Ausbruch zaehlt die Kaufseite am Hoch, beim Abpraller am Tief.

### 3. Durchbruch in drei Stufen messbar
    1 - Docht     Hoch bzw. Tief reicht. Schnell, zaehlt jede Spitze
    2 - Schluss   der Schlusskurs muss jenseits liegen (ab Werk)
    3 - Koerper   Eroeffnung UND Schluss jenseits - der ganze
                  Kerzenkoerper. Strengste Lesart

Modus 3 nimmt `MathMin(open, close)` fuer die Oberseite und
`MathMax(open, close)` fuer die Unterseite - so muss wirklich der ganze
Koerper jenseits liegen.

### 4. Schalter an den Trennlinien
`Block_KnopfB` von 15 auf 22. Laenglicher als vorher, schmaler als die
Kopfknoepfe (33).

Klammern 569/569, 3343/3343, 264/264, Endtiefe 0. Keine EA_PIVOT-Reste.
NICHT kompiliert.

---

## V.23 — 12.09.2026 (BEHEBT den Compilerfehler aus V.15 bis V.22)

### Der Fehler
    'OffeneLots' - function already defined and has body    Zeile 1827
    see previous declaration of function 'OffeneLots'       Zeile 1769

`CHandel` hatte `OffeneLots()` BEREITS. In V.15 wurde sie ein zweites
Mal eingefuegt, weil vorher nicht geprueft wurde, ob es sie schon gibt.
Beide Rumpfe sind identisch - die zweite war schlicht ueberfluessig.

Betroffen: **V.15 bis V.22, alle acht.** V.14 ist die letzte Fassung,
die sich uebersetzen laesst. Geprueft:

    V.14  1 Definition  ok
    V.15  2             kompiliert NICHT
    ...
    V.22  2             kompiliert NICHT

Nebenwirkung des Einfuegens: der Kommentar
"den Gewinn eines Freilaeufers nicht mitrechnen" gehoerte zu
`FloatingPL_Leiter()` und war von der eingeschobenen Funktion getrennt
worden. Mit dem Entfernen steht er wieder richtig.

### Warum die Werkzeuge das nicht gefunden haben
`check.py` prueft Klammern, MQL5-Aufrufe und Mehrfach-Array-
Deklarationen - aber nie, ob eine Funktion zweimal definiert ist. Genau
das ist der Fehler, den ein Patch-Skript am ehesten erzeugt: es fuegt
ein, ohne zu wissen, was schon da ist.

Neu: `dublett.py` findet Funktionen, die zweimal MIT RUMPF definiert
sind, je Klasse getrennt und nach Parameterzahl unterschieden
(Ueberladungen bleiben erlaubt). Steuerworte wie `if` und `for` sind
ausgenommen, sonst melden sie sich als Falschtreffer. `check.py` ruft
es ab jetzt automatisch mit auf.

Dazu einmalig gegen doppelte globale Variablen geprueft: keine.

### Ausserdem in V.23
Beschreibungen der Durchbruchsmessung geschaerft, weil der Nutzer sie
zu Recht missverstanden hat:

    1 - Docht reicht: Hoch bzw. Tief war kurz jenseits, egal wo die
        Kerze schliesst
    2 - Kerze SCHLIESST jenseits. Sie darf davor geoeffnet haben -
        gaengige Praxis, ab Werk
    3 - GANZE Kerze jenseits: Eroeffnung UND Schluss. Die
        Ausbruchskerze selbst zaehlt dann meist nicht

Und bei `Pivot_Durchbrueche` steht jetzt dabei, dass bei 1 gar nicht
gezaehlt wird und `Pivot_DB_Messung` dann wirkungslos ist.

Klammern 567/567, 3331/3331, 264/264. Keine Dubletten. NICHT kompiliert
(der Nutzer kompiliert selbst).

---

## V.24 — 12.09.2026 (Ausloesung: beruehren oder Kerzenschluss)

### Was gefehlt hat
Bis V.23 kannte der Pivot-Einstieg nur EINEN Ausloeser: der Auftrag
liegt am Pivot und loest aus, sobald der Kurs ihn BERUEHRT - mitten in
der Kerze. Der Nutzer wollte etwas anderes: warten, bis eine Kerze
jenseits SCHLIESST, und dann zur naechsten Kerze einsteigen.

`Pivot_Durchbrueche` konnte das nicht leisten. Es sagt, WIE OFT
durchbrochen werden muss, nicht WANN der Einstieg faellt.

    extern ENUM_PIVOT_AUSL Pivot_Ausloesung = PA_SCHLUSS;
      1 - BERUEHREN     Auftrag liegt am Pivot, loest mitten in der Kerze aus
      2 - KERZENSCHLUSS kein Auftrag im Markt; erst wenn eine Kerze
                        jenseits geschlossen hat, Einstieg zur
                        naechsten Kerze zum Marktpreis   (ab Werk)

Probe am Beispiel des Nutzers (Pivot-Hoch 3900, Kurs kommt von 3800):

    Nr   Open  Close    Low   High  1 BERUEHREN                2 KERZENSCHLUSS
    1    3800   3850   3795   3860  -                          -
    2    3850   3950   3845   3960  EINSTIEG mitten in Kerze   -
    3    3950   3970   3940   3980  -                          EINSTIEG zum Open

Genau der gewuenschte Ablauf: Kerze 2 schliesst ueber dem Pivot, der
Einstieg faellt auf Kerze 3.

### Warum das von selbst zur richtigen Kerze fuehrt
`PivotZaehleDurchbrueche()` laeuft EINMAL JE KERZE und bewertet die
gerade GESCHLOSSENE (Index 1). Steht der Zaehler auf dem Ziel, ist die
laufende Kerze bereits die naechste - der Einstieg faellt also
zwangslaeufig auf die Kerze nach dem Durchbruch. Es braucht keinen
eigenen Zeitvergleich.

### Zwei Reifepruefungen statt einer
    DurchbruchReif()  n-1 Durchbrueche - der letzte loest den
                      liegenden Auftrag SELBST aus
    SchlussReif()     n Durchbrueche - hier gibt es keinen Auftrag,
                      der Durchbruch IST die Bestaetigung

### Beide Seiten gleichzeitig bestaetigt
Zuerst gewann willkuerlich die Verkaufsseite, nur weil ihre Abfrage
weiter unten stand. Jetzt merkt sich `g_dbLetzteOben`, welche Seite
ZULETZT durchbrochen wurde, und die gilt.

### Nach dem Einstieg
`DurchbruchZuruecksetzen()` leert die Zaehler - sonst ginge nach dem
naechsten Zyklus sofort wieder eine Order auf, ohne neuen Durchbruch.

Klammern 574/574, 3364/3364, 264/264. Keine Dubletten. NICHT kompiliert.

---

## V.25 — 12.09.2026 (Anteil der Kerze jenseits des Pivots)

Idee des Nutzers: ein Durchbruch soll nur zaehlen, wenn ein
Mindestanteil der Kerze WIRKLICH jenseits liegt.

    extern double Pivot_DB_MinProzent = 30.0;  // 0 = aus | 100 = ganze Kerze
    extern double Pivot_DB_MinPips    = 0.0;   // absolute Untergrenze, 0 = aus

`AnteilJenseits()` misst am KOERPER (Eroeffnung bis Schluss), nur in der
Docht-Messart an der ganzen Spanne.

    Pivot 3900 - wieviel Prozent des Koerpers liegt darueber?

    Kerze                          Open  Close   Anteil   30% / 50% / 100%
    dein Beispiel                  3890   3910    50.0%   ja  ja  --
    knapp drueber geschlossen      3890   3903    23.1%   --  --  --
    Ausbruch von weit unten        3800   3905     4.8%   --  --  --
    ganz ueber dem Pivot           3905   3925   100.0%   ja  ja  ja
    winzige Kerze knapp drueber    3899   3901    50.0%   ja  ja  --

Die Rechnung des Nutzers stimmt auf den Punkt: bei Eroeffnung 3890 und
50 % Anforderung muss die Kerze bei 3910 oder hoeher schliessen.

    Close 3908 -> 44.4%  zaehlt nicht
    Close 3910 -> 50.0%  zaehlt
    Close 3912 -> 54.5%  zaehlt

### Zwei Eigenheiten, die der Nutzer kennen muss
**100 % ist dasselbe wie Messart 3.** Der Prozentwert verallgemeinert
sie also - Messart 3 ist der Sonderfall "ganze Kerze jenseits".

**Der Prozentwert misst die Kerze an SICH SELBST.** Eine winzige Kerze
knapp ueber dem Pivot (3899 auf 3901) kommt mit 50 % durch, waehrend
eine grosse Ausbruchskerze von 3800 auf 3905 mit 4.8 % scheitert. Das
ist gewollt - gemessen wird Ueberzeugung, nicht Strecke. Wem das zu
wenig ist, setzt `Pivot_DB_MinPips` als absolute Untergrenze dazu.

### Werkseinstellung
30 % wie vom Nutzer gewuenscht. Das macht Einstiege seltener als in
V.24, wo faktisch 0 galt.

Klammern 579/579, 3387/3387, 264/264. Keine Dubletten. NICHT kompiliert.

---

## V.26 — 12.09.2026 (Prozentfilter ab Werk aus)

Auf Wunsch: ab Werk genuegt der SCHLUSSKURS jenseits des Pivots, ohne
Prozentanforderung.

    Pivot_DB_MinProzent  30.0  ->  0.0

Sonst unveraendert. Der Filter bleibt vorhanden und laesst sich jederzeit
zuschalten.

### Werkseinstellung des Pivot-Einstiegs, vollstaendig
    Einstieg_Art        = 1  Marktorder (Pivot also ganz aus)
    Pivot_Ausloesung    = 2  nach Kerzenschluss
    Pivot_Durchbrueche  = 1  der erste Durchbruch zaehlt
    Pivot_DB_Messung    = 2  Kerze schliesst jenseits
    Pivot_DB_MinProzent = 0  aus
    Pivot_DB_MinPips    = 0  aus

Wer den Pivot-Einstieg will, stellt NUR `Einstieg_Art` auf 2 (Ausbruch)
oder 3 (Abpraller) - der Rest passt dann schon.

Klammern in Ordnung, keine Dubletten. NICHT kompiliert.

---

## V.27 — 12.09.2026 (Schalter der ersten Trennlinie lag unter dem Kopfknopf)

### Der Fehler
Vom Nutzer im Bild gemeldet. Nachgemessen:

    Kopfknoepfe   x 443..476   y 21..36     ([-] ganz rechts)
    Schalter Z0   x 454..476   y 32..43
                               Ueberlappung 32..36

Die Kopfleiste ist HOEHER als eine Textzeile: 5 px Rand plus 15 px
Knopf reichen bis y 36, waehrend Zeile 1 schon bei y 33 beginnt. Die
erste Trennlinie stand fest auf Zeile 1 - ihr Schalter landete damit
unter dem Einklapp-Knopf.

### Die Loesung
Keine feste Zahl, sondern gerechnet. `ZeileNachKopf()` sucht die erste
Zeile, deren Schalter unterhalb der Kopfleiste liegt; `KopfHoehe()`
nimmt dabei den HOECHSTEN Kopfknopf, denn seit V.21 darf jeder eigene
Masse haben.

    Lab("TITLE", ...);
    z = ZeileNachKopf();     // statt z++

Damit stimmt es auch, wenn die Kopfknoepfe spaeter groesser eingestellt
werden. Probe:

    Kopfknoepfe                  Kopfleiste y   Schalter Z0 y   Ergebnis
    ab Werk 15 hoch, Rand 5      21..36         45..56          OK (Zeile 2)
    kleinere Knoepfe 11          21..32         45..56          OK (Zeile 2)
    groessere Knoepfe 20         21..41         45..56          OK (Zeile 2)
    Rand 10 statt 5              26..41         45..56          OK (Zeile 2)
    sehr gross 28, Rand 8        24..52         58..69          OK (Zeile 3)

Das Panel wird dadurch um eine Textzeile hoeher. Alles darunter rutscht
von selbst mit, weil die Zeilen seit V.13 gemessen werden.

Klammern 581/581, 3398/3398, 273/273. Keine Dubletten. NICHT kompiliert.

---

## V.28 — 12.09.2026 (Rueckgang zeigte keinen Prozentwert)

Vom Nutzer im Test gemeldet: Max DD und Akt. DD zeigen den Geldbetrag,
aber der Prozentwert steht auf 0. ZWEI Ursachen, beide echt.

### Fehler 1: der Prozentwert bezog sich auf den KONTOSTAND
`g_maxDDPct` und `AktDrawdownPct()` teilten durch `g_peakEquity` - also
durch den Kontostand. Bei 1000 Leiterkapital auf einem Konto mit 84242
ergibt das:

    Max DD   445.00  / 84242 =  0.528%  ->  mit 1 Stelle angezeigt: 0.5
             445.00  /  1000 = 44.500%  ->  richtig waere: 44.5
    Akt. DD   18.00  / 84242 =  0.021%  ->  angezeigt: 0.0
              18.00  /  1000 =  1.800%  ->  richtig waere: 1.8

Neu: `DDNenner()` nimmt bei `DD_Bezug = 1 (Leiter)` das LEITERKAPITAL,
bei `2 (Konto)` weiter den Hoechststand. 445 von 1000 sind 44.5 % - und
das ist die Zahl, die interessiert.

### Fehler 2: `g_maxDDPct` wurde nie gesichert
`MAXDD` stand im Zustand, `MAXDDPCT` nicht. Nach jedem Neustart war der
Geldbetrag wieder da, der Prozentwert aber auf null - und er wurde erst
bei einem NEUEN Hoechstwert wieder gefuellt. Jetzt mitgesichert, auch in
der Loesch-Liste von RESET.

### Dazu
Beide Zeilen zeigen jetzt ZWEI Nachkommastellen statt einer. Mit einer
verschwand alles unter 0.05 % zu "0.0".

Klammern 582/582, 3407/3407, 273/273. Keine Dubletten. NICHT kompiliert.

---

## SAMMLUNG für die nächste Version — Break-Even

Vom Nutzer am 13.09.2026 praezisiert. NICHT bauen, bis er es sagt.

### Was er will
Der Standard bleibt wie er ist: fix 1:2, TP aus dem R:R der Leiter,
kein Break-Even, kein Trailing. Break-Even soll ZUSAETZLICH einstellbar
sein, nicht ab Werk an.

    extern bool   BE_An      = false;   // ab Werk AUS
    extern double BE_AbR     = 1.0;     // ab wieviel R der Stop nachgezogen wird
    extern double BE_VersatzR= 0.0;     // wohin: 0 = Einstieg, 0.1 = leicht im Plus
    extern bool   BE_KostenDecken = true; // Spread und Kommission mit einrechnen

### Die entscheidende Regel
Wird ein Trade auf BE ausgestoppt, ist der Verlust ungefaehr NULL. Das
Defizit waechst also nicht - und dann darf die Leiter auch NICHT eine
Stufe hochgehen, sondern muss auf derselben bleiben. Diese Regel hat
der Nutzer selbst vorgeschlagen, und sie ist richtig: die Stufe steigt,
um einen Verlust auszugleichen. Ohne Verlust gibt es nichts
auszugleichen.

Technisch: `RueckeWeiter()` bekommt einen dritten Fall neben Gewinn und
Verlust - "BE-Stop, Stufe bleibt". Erkennbar daran, dass das Ergebnis
betragsmaessig unter einer kleinen Schwelle liegt (z.B. 10 % des
Stufenbetrags), nachdem der Stop auf BE stand.

### Abwaegung 1R gegen 1.5R, die dem Nutzer genannt wurde
    1.0 R  frueher sicher, dafuer oefter auf BE ausgestoppt,
           der Durchgang zieht sich laenger hin
    1.5 R  seltener ausgestoppt, dafuer laenger der volle
           Stufenbetrag im Risiko

### Klarstellung zur Freilaeufer-Schwelle
Der Nutzer hat zu Recht eingewandt: eine Schwelle (`Waechter_AbFaktor`)
ist WIRKUNGSLOS, solange der TP auf dem R:R der Leiter steht. Der TP
zieht dann bei 2R und schliesst alles, bevor die Schwelle bei 3R
ueberhaupt greift.

MERKSATZ: **Ohne einen TP, der WEITER liegt als das R:R der Leiter,
gibt es keinen Freilaeufer** - unabhaengig davon, ob ueber Deckel
(Modus 3) oder ueber eine Schwelle gearbeitet wird. Das ist die
notwendige Bedingung, alles andere ist nachgelagert.

### Weiter offen
- Slots (mehrere Leitern gleichzeitig, Plan bei V.19)
- Waechter_AbFaktor als Alternative zum Deckel in Modus 3

---

## V.29 — 13.09.2026 (SLOTS: mehrere Leitern gleichzeitig)

Der groesste Eingriff seit V.1.

### Der entscheidende Entwurf: EIN- UND AUSLAGERN statt Felder
Der Stand einer Leiter liegt in rund dreissig globalen Variablen. Diese
alle zu Feldern umzubauen haette Leiter-Maschine, Waechter, Dashboard
und Knopflogik zugleich betroffen - und ein falscher Index haette die
Defizit-Buchhaltung lautlos verrechnet.

Stattdessen: `struct WWSlotStand` haelt den Stand JE Slot,
`SlotSichern()` und `SlotLaden()` schaufeln ihn in die globalen
Variablen und zurueck. Die gesamte bestehende Logik bleibt damit
ZEILE FUER ZEILE unveraendert - sie arbeitet weiter auf "der" Leiter,
und davor wird die richtige hineingeladen.

    void OnTick()
      {
       Waechter.PruefeTagesWechsel();   // kontoweit, einmal
       Stats.PflegeDrawdown();
       for(int s = 0; s < SlotsAktiv(); s++)
         { SlotWechsel(s); TickSlot(); }
       SlotWechsel(g_slotAnzeige);
      }

`TickSlot()` ist der unveraenderte Rumpf des alten `OnTick()`.

### Trennung ueber die Magic
`SlotMagic(i) = Magic + i`. Slot 1 behaelt die eingestellte Magic, damit
ein bestehender Chart mit einem Slot unveraendert weiterlaeuft. Alle
sechs Ticketfilter und alle drei `OrderSend` nutzen jetzt `g_magicAkt`.

Der Zustandsschluessel haengt ebenfalls daran - jede Leiter bekommt
damit von selbst ihren eigenen Satz GlobalVariables, ohne dass am
Speichern etwas geaendert werden musste. Die kontoweiten Groessen
stehen dadurch in jedem Satz; gelesen werden sie beim Start aus Slot 1
(`if(g_slotAkt != 0) return;` in `Stelle_Her()`).

### Kapital
    Slots_KapitalTeilen = true   (ab Werk)

    1 Slot,  teilen -> je 1000.00 | Stufe 1  8.82 | GESAMTRISIKO 1000.00
    2 Slots, teilen -> je  500.00 | Stufe 1  4.41 | GESAMTRISIKO 1000.00
    3 Slots, teilen -> je  333.33 | Stufe 1  2.94 | GESAMTRISIKO 1000.00
    3 Slots, voll   -> je 1000.00 | Stufe 1  8.82 | GESAMTRISIKO 3000.00

Mit einem Slot aendert sich damit NICHTS gegenueber V.28. Das Erhoehen
der Slotzahl vervielfacht das Risiko nicht - das muss man ausdruecklich
abschalten.

### Richtungssperre je Slot
`Slot1_Richtung` bis `Slot10_Richtung`: beide | nur Long | nur Short.
Damit laesst sich der Hedge-Fall sauber trennen. Die Sperre wirkt an
drei Stellen: bei der Slotwahl der Knoepfe, in `PruefeAutomatik()` und
bei der Seitenwahl der Pivot-Auftraege.

### Anzeige
    -Slot:     2/3-nur Short   |-Leitern:  1:L3 2:S1* 3:-1

Aufbau je Slot: Nummer, Sperre (L/S/-), Stufe. Ein Stern heisst: in
dieser Leiter steht ein Defizit offen. Dazu ein Knopf `S2/3` in der
unteren Reihe, der die im Einzelnen gezeigte Leiter umschaltet. Er
erscheint nur, wenn es mehr als einen Slot gibt.

### Zwei eigene Fehler beim Bauen gefunden
**Die Slotwahl erreichte den letzten Slot nie.** Die Schleife lief
`anz` Mal, der angezeigte Slot belegte aber einen Durchgang - bei drei
Slots wurde Slot 3 nie geprueft. Jetzt `anz+1` Durchgaenge. Probe:

    anz 3  angezeigt 1  -> geprueft [1, 0, 2]   alle
    anz 10 angezeigt 5  -> geprueft [5, 0, 1, 2, 3, 4, 6, 7, 8, 9]   alle

**Die Ticketliste blieb beim falschen Slot.** `SlotIstFrei()` ruft
`SammleOffene()`, das die Liste des GEPRUEFTEN Slots fuellt. Nach dem
Zuruecksetzen wird jetzt neu gesammelt.

### Geprueft
Klammern 616/616, 3592/3592, 385/385. Keine Dubletten. Kein
Vorwaertsverweis: alle elf neuen Bezeichner werden erst nach ihrer
Deklaration benutzt. NICHT kompiliert.

### Offen
Break-Even (Spezifikation steht), Waechter_AbFaktor.

---

## GESAMTLISTE OFFEN — Stand 13.09.2026 (NICHT bauen, bis der Nutzer es sagt)

Zusammengefuehrt aus allen Sammlungen. V.29 (Slots) ist geliefert, aber
vom Nutzer noch nicht getestet (seine Fotos zeigen V.26 und V.28).
V.30 existiert nur als UNVERAENDERTE Kopie von V.29, nicht im
Experts-Ordner.

### A. Dashboard

**A1 - Schalter des Kopfblocks (aus den Fotos V.26 / V.28)**
V.26: Trennlinie direkt unter der Ueberschrift - gut -, aber ihr
Schalter lag auf der Linie und damit unter dem [-]-Knopf.
V.28: die GANZE Trennlinie eine Zeile tiefer geschoben - dadurch eine
leere Zeile zwischen Ueberschrift und Linie, so hoch wie ein Schalter.
Wunsch: Trennlinie wieder wie V.26, nur den SCHALTER eine Zeile tiefer,
rechts in die Date/Time-Zeile neben die Uhrzeit.
OFFENE FRAGE: ist Block 0 zugeklappt, verschwindet die Date/Time-Zeile
und die naechste Trennlinie rueckt genau in diese Zeile - dann laegen
Schalter 0 und Schalter 1 aufeinander. Vorschlag: bei zugeklapptem
Block 0 bleibt eine Zeile nur fuer seinen Schalter stehen.

**A2 - unterer Bereich zuklappbar (Block 9)**
Die Aktionsknoepfe (BUY SELL MAN PAUSE CLOSE, RESET, -> N, S1/2) an der
Trennlinie ueber der Statuszeile. Vorschlag: Statuszeile bleibt
sichtbar, damit Warnungen wie "PAUSE: Tagesverlust" nicht verschwinden.

**A3 - Striche bis an den Schalter**
55 Zeichen enden bei x 405, der Schalter beginnt bei 454: 49 px Luecke,
im Foto deutlich. 61 Zeichen enden bei 447.

**A4 - On-Time gross:** "0h 0m" -> "0H 0M"

**A5 - Beschriftungen mit Bindestrich:** "-Max DD:" -> "-Max-DD:",
"-Akt. DD:" -> "-Akt-DD:"

**A6 - Zeitversatz PC gegen Server** neben "-Time:" anzeigen.

**A7 - Werte laufen in die zweite Spalte (aus Foto V.28 nachgemessen)**
    -Einstieg:  2-Ausbruch/Schluss beide   ueberlappt "|-Pivot:"     33 px
    -Richtung:  11-Pivot-Ausbruch 20       ueberlappt                  5 px
    -Auftrag:   BUY-geplant-77283.31       ueberlappt                  5 px
    |-SL/TP:    77260.61/77328.70          stoesst an den Rahmen       1 px
Spalte 1 hat 135 px = rund 19 Zeichen. Loesung: kuerzere Texte
(z.B. "2-Ausbr./Schl. beide") oder breitere Spalte.

**A8 - FEHLER: "-Letzte St.:" mischt zwei Trades (aus Foto V.28)**
`g_letzteStufe` wird beim EROEFFNEN gesetzt (Zeile 3431), Plan und
Ergebnis erst beim SCHLIESSEN. Im Foto: "1-GEWONNEN", Plan +893.40 -
das ist der Betrag von Stufe 5 bei 10000 Kapital. Die Zeile zeigt also
die Stufe des LAUFENDEN Trades mit dem Ergebnis des VORIGEN.
Loesung: eigene Variable fuer die Stufe des zuletzt GESCHLOSSENEN Trades.

### B. Handel

**B1 - SL gegen versehentliches Verschieben.** Wird SL (und TP?) im
Chart von Hand gezogen, setzt der EA ihn zurueck. Schalter an/aus. Muss
mit Break-Even zusammenpassen: dessen eigene Verschiebung ist erlaubt.

**B2 - Break-Even** (Spezifikation vom 13.09. weiter oben): ab Werk aus,
BE_AbR 1.0 oder 1.5, Versatz, Kostendeckung. BE-Stop -> Stufe bleibt.

**B3 - Waechter_AbFaktor** (Freilaeufer-Schwelle), optional. Wirkt NUR
mit einem TP, der weiter liegt als das R:R der Leiter.

**B4 - Trailing**, spaeter. Sinnvoll nur in Waechter-Modus 4.

**B5 - Gewinn_Trades > 1** auch im Zyklus-Ende wirksam machen.

### C. Sprache

**C1 - Englische Fassung.**
EINSCHRAENKUNG: die Texte der Auswahllisten im Eingabefenster sind in
MQL4 beim Kompilieren fest - sie lassen sich NICHT zur Laufzeit
umschalten. Dashboard, Startfenster und Journal koennen ueber eine
Eingabe umschalten. Ein komplett englisches Eingabefenster braucht eine
eigene .mq4-Datei.
OFFENE FRAGE: nur Umschalter fuers Panel, eigene englische Datei, oder
beides?

---

## V.30 — BAUPLAN (Stand 13.09.2026, NICHT bauen, bis der Nutzer "bau" sagt)

Entscheidungen aus der letzten Nachricht, ersetzt die Gesamtliste davor
wo sie sich widerspricht.

### Aus dem Manager V.241 nachgelesen

**Zeitversatz** (`ClockDiffText()`, V241_base.mq4 Z. 13169):
    dm = round((TimeCurrent() - TimeLocal()) / 60)     // Minuten, Server minus PC
    Text = "(" + Vorzeichen + Stunden + "h" + [Minuten zweistellig, nur wenn nicht glatt] + ")"
Optionen: anzeigen ja/nein, bei 0 ausblenden, erst ab N Minuten.
ACHTUNG fuer uns: der Schalter von Block 0 sitzt kuenftig in der
Date/Time-Zeile. "04:00 (+1h)" endet bei x 442, Schalter ab 454 - passt.
Deshalb KOMPAKT ohne Beschriftung.

**SL-Rueckholung** (`StrictSL_Enforce`, Z. 7880 ff.):
- merkt je Ticket den zuletzt VOM EA geschriebenen SL und den besten je
  erreichten SL
- weicht der Broker-SL um mehr als die Toleranz (mind. 2 Pips) davon ab,
  hat ein MENSCH ihn verschoben
- AUFWEITEN wird zurueckgeholt, ENGER ziehen nicht (Ratsche)
- ein GELOESCHTER SL (0) gilt nicht als Handeingriff: der EA setzt ihn neu
- schreibt der EA selbst einen neuen SL (spaeter Break-Even), wird der
  gemerkte Wert mitgezogen - sonst holte er ihn gleich wieder zurueck

**TP-Erzwingung** (`StrictMode_Active`, Z. 8041):
    erwartet = Einstieg +- TP-Strecke;  weicht der TP > 1 Pip ab -> zuruecksetzen

### Uebertragung auf die Leiter
Der EA muss die Stufe NICHT aus dem TP erraten: `MerkeTicket()` merkt
sich schon heute je Ticket Stufe, Sollrisiko, Lots und Durchgang. Dazu
kommen der SL- und der TP-KURS beim Eroeffnen. Grund: der ATR aendert
sich laufend, aus dem aktuellen ATR neu gerechnet wuerde der Stop
wandern. Beim Teil-Schluss ("from #alt") erbt das neue Ticket beide
Kurse, genau wie heute Stufe und Soll.

### Bauplan V.30

**Dashboard**
1.  Trennlinie 0 wieder direkt unter die Ueberschrift (wie V.26), die
    Leerzeile aus V.27/V.28 entfaellt. Schalter 0 eine Zeile tiefer,
    rechts in die Date/Time-Zeile. Bei zugeklapptem Block 0 bleibt eine
    Zeile nur fuer den Schalter stehen (sonst laege er auf Schalter 1).
2.  Block 9: Statuszeile UND Aktionsknoepfe zuklappbar, Schalter an der
    Trennlinie unter STATISTIK. (Nutzer will ausdruecklich beides weg.)
3.  Schalter der KNOPF-Bereiche - Stufenknoepfe (Block 6, unter Account
    Gain) und unterer Bereich (Block 9) - zugeklappt BLAU, damit sie sich
    von den Text-Schaltern abheben. Eigene Farbeingabe.
4.  Striche bis an den Schalter: 55 -> 61 Zeichen.
5.  On-Time "0h 0m" -> "0H 0M".
6.  "-Max DD:" -> "-Max-DD:", "-Akt. DD:" -> "-Akt-DD:".
7.  Zeitversatz PC/Server neben "-Time:", nach Manager-Vorbild, kompakt.
8.  FEHLER Werte laufen in Spalte 2: Texte kuerzen
    ("2-Ausbruch/Schluss beide" -> "2-Ausbr./Schl. beide" usw.).
9.  FEHLER "-Letzte St.:" mischte laufenden und geschlossenen Trade:
    eigene Variable fuer die Stufe des zuletzt GESCHLOSSENEN Trades,
    je Slot (in WWSlotStand) und gesichert.

**Handel**
10. SL-Schutz nach Manager: Aufweiten wird zurueckgeholt, geloeschter SL
    neu gesetzt, Toleranz einstellbar. Ab Werk AN (wie im Manager).
11. TP-Schutz nach Manager: verschobener TP wird zurueckgesetzt. Ab Werk AN.
    Wer den TP bewusst weiter ziehen will, schaltet ihn ab.

**Texte**
12. Englisch: KEINE komplette Uebersetzung. Nur die Abschnitts-
    Ueberschriften der Eingaben (Note_...) und die Kennungen [LEITER]
    usw. englisch, dazu die Blocktitel LEITER -> LADDER,
    STATISTIK -> STATISTICS. Die Beschreibungen bleiben deutsch.
13. Neue Startfenster, einzeln abschaltbar:
    - "Dashboard erklaert": jede Zeile - Letzte St., Plan, Ergebnis,
      Abweichung, Richtung, naechster, Einstieg, Pivot, Auftrag, SL/TP,
      Slot, Leitern, Max-/Akt-DD, Events, On-Time, Zeitversatz
    - "So stellst du es ein": Leiter von Hand, Automatik, Pivot-Einstieg,
      Slots/Hedge, Freilaeufer (weiter TP + Waechter-Modus 3)

### NICHT in V.30 (bleibt offen)
- Break-Even (Spezifikation steht). Der SL-Schutz aus Punkt 10 ist schon
  so gebaut, dass Break-Even spaeter seinen gemerkten Wert mitzieht.
- Freilaeufer-Schwelle (Waechter_AbFaktor)
- Trailing - am sinnvollsten fuer den FREILAEUFER, nicht fuer die Leiter
- Gewinn_Trades > 1 im Session-Ende

### Nachtrag V.30-Plan — Befunde aus dem Kompilieren von V.29

Der Nutzer hat V.29 kompiliert: **0 Fehler, 1 Warnung**
`too many initializers`, Zeile 1705.

**14. Warnung: Loeschliste zu klein (eigener Fehler aus V.28)**
`CState::Loesche()` hat `string namen[32]`, seit V.28 `MAXDDPCT` dazukam
stehen dort 33 Eintraege. Der Compiler verwirft den letzten: `LGEW`.
Folge im Betrieb: keine - RESET ruft danach `Zustand.Speichere()`, das
`LGEW` aus dem zurueckgesetzten `g_letztGewonnen = false` neu schreibt.
Trotzdem unsauber. Loesung: Feld ohne feste Groesse, Schleife ueber
`ArraySize(namen)` - dann kann die Zahl nie wieder auseinanderlaufen.

**15. FEHLER: RESET setzt bei mehreren Slots nur den angezeigten zurueck**
Beim Nachsehen der Warnung gefunden, steckt in V.29:

    for(sr ...) { SlotWechsel(sr); PivotAufraeumen(...); SlotLeeren(sr); }
    SlotWechsel(merkR);

`SlotLeeren(sr)` leert nur das FELD `g_slot[sr]`, die globalen Variablen
halten noch den alten Stand. Der naechste `SlotWechsel` ruft
`SlotSichern(sr)` und schreibt den alten Stand zurueck ins Feld - das
Leeren ist damit fuer jeden Slot sofort wieder aufgehoben. Ausserdem
laufen `Zustand.Loesche()` und `Speichere()` nur fuer den angezeigten
Slot, die GlobalVariables der anderen bleiben stehen.
Folge: bei `Slots_Anzahl > 1` behalten alle anderen Leitern Stufe,
Defizit und Durchgang. Bei EINEM Slot kein Effekt, die Schleife laeuft
dann gar nicht.
Loesung: nach `SlotLeeren(sr)` sofort `SlotLaden(sr)`, dann fuer diesen
Slot `Zustand.Loesche()` und `Zustand.Speichere()`.

### Nachtrag V.30-Plan — Befunde aus dem Test von V.29 mit mehreren Leitern

Test des Nutzers: `Slots_Anzahl` 2, dann 5, `Slots_KapitalTeilen = false`
(jede Leiter volles Kapital - bei 5 Leitern also 5000 im Risiko).
Long offen, zweiter Long ging, Short wurde mit "es laeuft bereits eine
Leiter-Position" abgelehnt. Mit 5 Leitern ging der Short.

**16. FEHLER: die Ticketliste wandert nicht mit dem Slot**
`g_offeneTickets` / `g_offeneAnz` stehen NICHT in `WWSlotStand` - in V.29
als "wird ohnehin neu gesammelt" eingestuft. Aber `SlotWechsel()` sammelt
nicht neu. Im Kaufknopf:

    ziel = SlotFuerEinstieg(...)   // endet mit SammleOffene() fuer den ANGEZEIGTEN Slot
    SlotWechsel(ziel);             // laedt den Stand von ziel - Liste bleibt die alte
    ... Rueckfrage ...
    EinstiegAnfordern -> DarfEinsteigen -> Handel.LeiterAnzahl()   // zaehlt die ALTE Liste

Hat die angezeigte Leiter eine offene Position, wird der Einstieg in eine
FREIE Leiter mit "es laeuft bereits eine Leiter-Position" abgelehnt.
Dieselbe Luecke am Ende von `OnTick()`: nach der Schleife liegt die Liste
des LETZTEN Slots, `SlotWechsel(g_slotAnzeige)` sammelt nicht neu - die
Zeile "-offen:" der angezeigten Leiter kann dadurch falsch zaehlen.
Loesung: Ticketliste mit in `WWSlotStand`, dann KANN sie nicht mehr
auseinanderlaufen - auch nicht an einer Stelle, die man uebersieht.
Behelf zum Testen: vor BUY/SELL mit dem Knopf S1/5 auf eine Leiter OHNE
offene Position umschalten.

**17. ENTWURFSLUECKE: welche Leiter bekommt den naechsten Trade?**
Frage des Nutzers: vier Leitern offen auf Stufe 1, 3, 5, 7 - zwei werden
ausgestoppt. Welche Leiter nimmt den naechsten Einstieg?
Heute: die ANGEZEIGTE, falls frei, sonst die mit der niedrigsten Nummer.
Stufe und Defizit spielen keine Rolle. Das ist Zufall: das Ergebnis
haengt davon ab, welche Leiter man gerade ansieht - und nach jedem
Einstieg springt die Anzeige auf die neue Leiter.
Vorschlag, neue Eingabe `Slot_Wahl`:
  1 - Leiter mit offenem Defizit zuerst, niedrigste Stufe zuerst (EMPFEHLUNG)
  2 - Leiter mit offenem Defizit zuerst, hoechste Stufe zuerst
  3 - freie Leiter ohne Defizit zuerst, also neue Leiter starten
  4 - feste Reihenfolge 1, 2, 3 ...
Begruendung der Empfehlung: Defizit zuerst haelt die Zahl der Leitern
KLEIN, die gleichzeitig im Minus stehen - eine neue Leiter wird erst
begonnen, wenn keine verschuldete frei ist. Unter mehreren die niedrigste
Stufe zuerst: kleinerer Einsatz, am schnellsten wieder glatt.
OFFEN: Entscheidung des Nutzers.

**18. Klarstellung fuer den Nutzer: jede Leiter merkt sich ihre eigene Stufe**
Das ist gewollt und der Kern der Slots. Wird der Long in Leiter 1
ausgestoppt, geht Leiter 1 auf Stufe 2; der Short in Leiter 2 bleibt
davon unberuehrt. "Dashboard zeigt immer Stufe 1": der Detailblock zeigt
nur die ANGEZEIGTE Leiter, und die springt nach jedem Einstieg auf die
gerade eroeffnete - meist eine frische auf Stufe 1.

**19. Wunsch: Rueckfrage nennt die Leiter**
    Kauf bestaetigen - Leiter 3 (laeuft seit 14:22) - Stufe 1/10 ...
Dafuer neu je Slot: Startzeit des laufenden Durchgangs.

**20. Wunsch: Block "AKTIVE LEITERN"**
Eigene Trennlinie mit Titel, darunter EINE Zeile je Leiter, z.B.
    -Leiter 1:  St.3/10-Long      |-offen:  0.03/-12.40-$
    -Leiter 2:  St.1/10-Short     |-offen:  0.01/+4.10-$
    -Leiter 3:  frei              |-Defizit: -44.67-$
Zuklappbar wie die anderen Bloecke. Ersetzt die knappe Zeile "-Leitern:".

### Nachtrag V.30-Plan — Leiter-Knoepfe (Idee des Nutzers) und Automatik-Befund

**21. WICHTIGER FEHLER in V.29: Automatik oeffnet ALLE freien Leitern zugleich**
Aus dem Code bestaetigt:
- `TickSlot()` endet mit `PruefeWarteschlange(); PruefeAutomatik();
  PivotPflege();` und laeuft in `OnTick()` fuer JEDE Leiter.
- `PruefeAutomatik()` prueft nur die GELADENE Leiter - es gibt keine
  Grenze ueber alle Leitern.
- Die Kerzensperre beim Umschalten auf AUTOMATIK (Z. 6655) wird im
  MODE-Knopf gesetzt, dort ist nur die ANGEZEIGTE Leiter geladen. Alle
  anderen haben `g_autoAbKerze = 0` und duerfen sofort.
Folge: Automatik an bei 5 Leitern -> im naechsten Takt bis zu FUENF
Einstiege gleichzeitig, meist in dieselbe Richtung. Mit
`Slots_KapitalTeilen = false` fuenfmal Stufe 1 auf einmal. Im Pivot-Modus
legt jede freie Leiter ihre eigenen Stop-Auftraege an dasselbe Pivot.
BIS ZUR BEHEBUNG: Automatik NICHT mit Slots_Anzahl > 1 testen.
Loesung: neue Eingabe `Auto_MaxLeitern` (wieviele Leitern die Automatik
gleichzeitig offen haben darf, ab Werk 1), die Kerzensperre fuer ALLE
Leitern setzen, und eine Regel, welche Leiter die Automatik nimmt
(siehe Punkt 17).

**22. Leiter-Knoepfe ueber den Stufenknoepfen (Idee des Nutzers)**
Eine Reihe kleiner Knoepfe direkt ueber den Stufenknoepfen, so viele wie
Leitern aktiviert sind: `L1 L2 L3 ...`
- Klick waehlt die Leiter. Stufenknoepfe und Detailblock zeigen dann
  diese Leiter, BUY/SELL eroeffnen AUF IHR.
- Farbe zeigt den Zustand:
    ausgewaehlt            hervorgehoben
    Position offen         gruen
    ausgestoppt, Defizit   ROT, mit Stufe
    frei, kein Defizit     grau
- Beschriftung `L2:4` = Leiter 2, Stufe 4. Nach einem Stop auf Stufe 3
  steht die Leiter auf 4 - gezeigt wird die Stufe, auf der der NAECHSTE
  Trade laeuft. (Nutzer hatte "3" genannt; Vorschlag 4, Rueckfrage.)
- Hat die gewaehlte Leiter schon eine offene Position: klare Meldung
  "Leiter 2 hat schon eine offene Position" statt "es laeuft bereits eine
  Leiter-Position". Richtungssperre: "Leiter 1 handelt nur Long".
- Ersetzt den Umschalter S1/5 und die automatische Leiterwahl beim
  Kaufknopf. Die Anzeige springt nach dem Einstieg nicht mehr weg.
- Gehoert zum Stufenblock (Block 6) und klappt mit ihm zu.
Folge fuer Punkt 17: im HANDBETRIEB ist die Frage "welche Leiter?" damit
beantwortet - die gewaehlte. Fuer die AUTOMATIK bleibt eine Regel noetig.
Frage an den Nutzer: Block "AKTIVE LEITERN" (Punkt 20) trotzdem, oder
reichen die Knoepfe?

### Nachtrag V.30-Plan — Entscheidungen des Nutzers (13.09.2026)

**Bestaetigt**
- Block "AKTIVE LEITERN" (Punkt 20): JA, auf jeden Fall. Je Leiter zu
  sehen: Nummer, Long oder Short, Stufe, Lots, Gewinn.
- Knopfbeschriftung nach einem Stop (Punkt 22): die Stufe, auf der der
  NAECHSTE Trade laeuft. Stop auf Stufe 3 -> Knopf zeigt 4.
- Automatik-Regel (Punkt 17): Leiter mit offenem Defizit zuerst, darunter
  die niedrigste Stufe zuerst.
- Noch KEINE Version bauen, erst auf ausdrueckliches "bau". Der Nutzer
  schickt vorher Bilder von V.26 und V.29 zur Kopfzeile.

**23. Zeilen im Block AKTIVE LEITERN**
Eine Leiter wechselt ihre Richtung von Trade zu Trade (erst Long, dann
Short ...) - angezeigt wird die Richtung der OFFENEN Position.
Spalte 1 fasst rund 19 Zeichen, deshalb so:
    ---- AKTIVE LEITERN -----------------------
    -Leiter 1:  Long-St.3/10-0.03   |-P/L:      -12.40-$
    -Leiter 2:  Short-St.1/10-0.01  |-P/L:      +4.10-$
    -Leiter 3:  frei-St.4/10        |-Defizit:  -44.67-$
    -Leiter 4:  frei-St.1/10        |-          -

**24. Einstiegs-Einstellungen JE LEITER (Wunsch des Nutzers)**
Jede Leiter soll eigene Einstiegsregeln bekommen koennen: eine nur Long,
eine nur Short, eine Pingpong, eine Pivot-Ausbruch usw.
Vorschlag:
    LeiterN_Richtung  0 = wie die gemeinsame Einstellung | 1..11 = die
                      Richtungen der Automatik (nur Long, nur Short,
                      abwechselnd, ... Pivot-Ausbruch)
    LeiterN_Einstieg  0 = wie gemeinsam | 1 Markt | 2 Ausbruch | 3 Abpraller
Die PARAMETER der Modi (Pivot_Kerzen, Auto_WarteKerzen, Auto_WechselNach
...) bleiben gemeinsam - sonst waeren es zehnmal Dutzende Eingaben.
ZUSAMMENLEGEN mit `SlotN_Richtung` aus V.29: steht eine Leiter auf
Richtung 1 (nur Long) oder 2 (nur Short), sperrt das zugleich den
BUY- bzw. SELL-Knopf fuer diese Leiter. Alle anderen Richtungen erlauben
von Hand beide Seiten. Damit gibt es EINE Einstellung je Leiter statt
zwei, die sich widersprechen koennten.
Zusammenspiel mit der Automatik: jede Leiter prueft ihr eigenes Signal;
unter denen mit Signal gilt Defizit zuerst / niedrigste Stufe zuerst,
begrenzt durch `Auto_MaxLeitern`.

**Frage 4 dem Nutzer einfacher erklaert** - er hatte sie nicht verstanden:
(a) freie Zeile beim zugeklappten Kopfblock, (b) roter Schalter bei Pause.
Antwort steht noch aus.

### Nachtrag V.30-Plan — Bilder V.11 / V.26 / V.28 zur Kopfzeile (13.09.2026)

Punkt 1 des Plans ist damit vom Nutzer bestaetigt:
    V.11  Ueberschrift, Trennlinie direkt darunter, Date/Time - noch
          ohne Schalter. Kompakt, so soll es aussehen.
    V.26  gleiche Lage wie V.11, aber der Schalter von Block 0 sitzt AUF
          der Trennlinie und stoesst an den [-]-Kopfknopf.
    V.28  (wie V.27/V.29) die ganze Trennlinie eine Zeile tiefer -
          Schalter frei, aber eine Leerzeile unter der Ueberschrift.
ZIEL: Lage wie V.11/V.26, nur der Schalter von Block 0 eine Zeile tiefer
in die Date/Time-Zeile. Rechnung: Schalter bei y 45..56, Kopfknoepfe
enden bei 36 - frei. Uhrzeit mit Versatz "23:58 (+1h)" endet bei x 442,
Schalter ab 454 - frei.

Ergaenzung zu Punkt 8 (Werte zu lang), aus dem V.28-Bild:
    |-Pivot:  H77360.70/T77292.85   19 Zeichen, Spalte 2 beginnt bei 365
                                    -> endet bei 498, Rahmen bei 483:
                                    15 px UEBER den Rahmen hinaus
Spalte 2 fasst rund 16 Zeichen. Bei BTCUSD mit fuenfstelligen Kursen
passen zwei Kurse mit Nachkommastellen nicht nebeneinander. Loesung:
Kurse im Pivot-Feld ohne "H"/"T"-Vorsatz oder mit weniger Stellen, bzw.
Hoch und Tief auf zwei Felder verteilen.

### Nachtrag V.30-Plan — Panel breiter, Sessions, Profit heute/gestern (13.09.2026)

**25. Dashboard breiter (Wunsch des Nutzers)**
Regel des Nutzers: der Abstand Beschriftung -> Wert bleibt in BEIDEN
Spalten gleich. `Dashboard_WertX` (105) bleibt; `Dashboard_Spalte2X` und
`Dashboard_Wert2X` ruecken um denselben Betrag nach rechts; das Panel wird
breiter. Nachgerechnet (Consolas 8pt ~7 px/Zeichen, laengster Wert in
Spalte 2 = "H77360.70/T77292.85", 19 Zeichen, 7 px Luft zum Rahmen):

    Breite  +Breite  Sp.2 um  Sp.1 fasst  Sp.2 fasst  Knopfraender
    470     heute             18          15
    500     +30      +8       19          19          7/7
    510     +40      +18      20          19          7/7
    520     +50      +28      22          19          7/7
    530     +60      +38      23          19          7/7
    540     +70      +48      25          19          7/7

Breiten als Vielfaches von 10 halten die Knopfreihe exakt mittig (7/7).
EMPFEHLUNG: 520 (+50). Auch mit 540 passen einige Texte in Spalte 1 nicht
(26 bis 32 Zeichen) - ein paar Texte werden deshalb ohnehin gekuerzt:
    24  2-Ausbruch/Schluss beide          -> 2-Ausbr./Schluss beide
    25  3-Abpraller/Schluss beide         -> 3-Abpr./Schluss beide
    32  2-Ausbruch/Schluss nach Richtung  -> 2-Ausbr./Schl./Richt.
    26  10-EMA/VWAP-Kreuzung max 3        -> 10-EMA/VWAP-Kreuz. 3
    26  5-Wechsel nach 2 Verlusten        -> 5-Wechsel nach 2 Verl.
    31  Durchbruch 1 von 2-nach Schluss   -> Durchbr. 1/2-Schluss
OFFEN: Breite waehlen.

**26. Klarstellung "-Sessions:" in DAILY GOALS**
PLANWERT: wieviele volle Leiter-Durchgaenge fuer das Tagesziel noetig
waeren (Tagesziel / Win Profit, aufgerundet). Zaehlt NICHT, was passiert
ist. Aendert sich nur mit Kapital, Stufen, Payout oder Tagesziel.

**27. Profit heute / gestern - wie im Manager V.241**
Manager (`CalculateHistoricalProfits()`, Z. 7508; `CountDailyTrades()`,
Z. 7421): liest die ORDER-HISTORY, nur geschlossene BUY/SELL, gefiltert
ueber `MagicAllowed()` (eine Magic oder Liste), Summe aus OrderProfit +
Swap + Commission, eingeteilt nach Schlusszeit:
    heute (ab Server-Mitternacht), gestern, die 7 Tage davor einzeln,
    Woche (ab Montag), Monat, Jahr, dazu Tages- und Monatsschnitt.
Vorteil gegenueber unserem heutigen "-Heute:" (g_tagPL, vom EA selbst
hochgezaehlt): ueberlebt Neustart und RESET, zaehlt genau das, was der
Broker gebucht hat, haengt an keiner eigenen Buchhaltung.
Fuer uns: dieselbe Rechnung, gefiltert auf die EIGENEN Magics
(Magic .. Magic + Slots_Anzahl - 1) und das eigene Symbol.
Vorschlag Anzeige im Block DAILY GOALS - Plan UND Ist nebeneinander:
    -Heute:        +12.40-$-(62-%)   |-Sessions heute:  1 von 2
    -Gestern:      -4.10-$           |-Woche:           +30.20-$
"62-%" = Anteil am Tagesziel. "1 von 2" = heute beendete Durchgaenge
gegen die noetigen - dafuer ein neuer Tageszaehler, bei jedem
Zyklus-Ende hochgezaehlt, beim Tageswechsel null, ueber alle Leitern.
Das bisherige "-Heute:" im STATISTIK-Block wird durch den History-Wert
ersetzt - sonst stuenden zwei verschiedene "Heute" im Panel.
ACHTUNG Magic-Bereich: wird Slots_Anzahl spaeter VERKLEINERT, fallen
alte Trades der weggefallenen Leitern aus der Zaehlung. Den festen
Bereich Magic..Magic+9 zu zaehlen wuerde das vermeiden, koennte aber
fremde EAs mit diesen Magics mitzaehlen.

### Nachtrag V.30-Plan — ENTSCHEIDUNGEN vor dem Bau (13.09.2026)

Der Nutzer schickt noch ein Bild vom unteren Bereich. DANACH V.30 mit
allen Aenderungen bauen und anschliessend die Aenderungsliste liefern.

**25 NEU GEFASST - Breite: KEINE Texte kuerzen**
Ersetzt die Kuerzungsliste aus Punkt 25 und den Kuerzungsteil von Punkt 8.
Regel des Nutzers - jede Zeile hat vier Teile, z.B.
    "-ATR:"  "2448.2-P-(M5,14)"  "|-Chart:"  "M1"
- Abstand Beschriftung -> Wert bleibt in BEIDEN Spalten (105 px).
- Die Luecke zwischen WERT 1 und BESCHRIFTUNG 2 wird groesser.
- Die Luecke zwischen WERT 2 und dem RECHTEN RAND wird im selben
  Verhaeltnis groesser.
- Das Panel wird so breit, wie die LAENGSTEN Texte es verlangen.
Beim Bau: laengste Werte aus dem Code bestimmen, auch die erzeugten mit
groesstem Parameter (z.B. "3-Abpraller/Schluss nach Richtung" 33 Zeichen,
"Durchbruch 10 von 10-nach Schluss" 33, Pivot-Kurse 19). Grobe
Schaetzung: rund ein Drittel breiter, um 610 statt 470. Breite auf ein
Vielfaches von 10 runden (Knopfreihe bleibt 7/7), den Rundungsrest halb
auf beide Luecken verteilen. Trennstriche aus der Breite rechnen, nicht
fest - sonst entsteht die Luecke zum Schalter wieder.

**Magic-Bereich fuer Profit heute/gestern:** nur die AKTIVEN Leitern
(Magic .. Magic + Slots_Anzahl - 1). Vom Nutzer so bestaetigt.

**Selbst entschieden (reine Layout-/Sicherheitsdetails, Nutzer fand die
Fragen zu technisch):**
- Kopfblock zugeklappt: eine Zeile bleibt fuer seinen Schalter frei,
  damit zwei Schalter nicht aufeinander liegen.
- Unterer Bereich zugeklappt und EA pausiert: dessen Schalter wird rot.
- EINE Einstellung je Leiter (`LeiterN_Richtung`, `LeiterN_Einstieg`);
  `SlotN_Richtung` aus V.29 entfaellt, "nur Long"/"nur Short" sperrt den
  Gegenknopf.

**SL-Schutz:** Nutzer fragt erneut danach - ist bereits Punkt 10/11 des
Plans (StrictSL und TP-Erzwingung aus dem Manager V.241).

### V.30 — BAU ANGEHALTEN (13.09.2026), neue Punkte vom Test mit V.29

Stand der Datei V.30: Etappe A eingespielt und geprueft (Klammern,
Dubletten sauber). Etappen B (Einstellung je Leiter) und C (SL/TP-Schutz)
liegen als p30b.py / p30c.py bereit, NICHT eingespielt. V.30 ist nicht im
Experts-Ordner. Weiterbauen erst auf Wort des Nutzers.

**28. Test: Trade auf Stufe 4, SL von Hand bis kurz vor den TP nachgezogen,
dort im Plus ausgestoppt (+89). Leiter ging NICHT auf Stufe 1.**
Aus dem Code (`VerbucheErgebnis` + `RueckeWeiter`, AutoModus 3 Ausgleich):
- Gewinn wird vom Defizit abgezogen, Defizit nie unter 0.
- Defizit danach 0 -> Durchgang fertig -> Stufe 1. (Gewinn >= GESAMTES
  Defizit.)
- Defizit danach > 0 -> `g_aktStufe++`, dann setzt StufenFolge 1 (Defizit)
  die Stufe, deren Gewinn das Restdefizit deckt. KEIN Zurueck auf 1.
Beispiel bei 10000 Kapital: Stufen 1-3 verloren = 419.14 Defizit, +89 ->
330.14 bleiben offen -> Leiter laeuft weiter.
Das Defizit ist die SUMME aller Verluste des Durchgangs, nicht nur der
letzte Verlust.

Wunsch des Nutzers: im Plus AUSGESTOPPT -> zurueck auf Stufe 1. Im Minus
ausgestoppt (SL unter dem Einstieg) -> Stufe weiter erhoehen wie bisher.
Gilt fuer den Fall, dass SL-Verschieben von Hand erlaubt ist.
Seine Bedingung: Gewinn groesser als "der letzte Verlust".
OFFENE ENTSCHEIDUNG - was passiert mit dem RESTDEFIZIT? Vorschlag Eingabe
`PlusStop_Regel`:
  1 - wie bisher: Restdefizit bleibt, Leiter laeuft weiter
  2 - zurueck auf Stufe 1, Restdefizit ABSCHREIBEN (Durchgang endet; der
      Verlust bleibt in Gesamt/Heute/Statistik, die Leiter holt ihn aber
      nicht mehr zurueck)
  3 - wie 2, aber nur wenn der Gewinn den LETZTEN Verlust uebersteigt,
      sonst wie 1
Ohne Abschreiben geht "Stufe 1" nicht: bei offenem Defizit setzt die
Stufenfolge die Leiter sofort wieder hoch.
Erkennen "am SL geschlossen": Schlusskurs liegt innerhalb weniger Pips am
SL des geschlossenen Tickets, Ergebnis > 0.

**29. SL-Schutz - Standard laut Nutzer: von Hand verschieben GESPERRT**
Klarstellung: im Manager V.241 (StrictSL) wird nur WEITER WEG Ziehen
zurueckgeholt, ENGER Ziehen bleibt erlaubt - dort haette der Nutzer
seinen SL also trotzdem nachziehen koennen. Der Nutzer will ab Werk JEDE
Handaenderung zurueckgesetzt. Vorschlag statt eines Schalters:
  `SL_Hand`  1 - gesperrt, jede Aenderung wird zurueckgesetzt (ab Werk)
             2 - nur enger erlaubt, wie der Manager
             3 - frei, der EA laesst den SL in Ruhe
In V.29 gibt es den Schutz noch gar nicht - darum ging das Verschieben.
p30c.py muss dafuer angepasst werden (heute: Variante 2).

**30. "-Zyklus:" zeigt nach dem Gewinn nichts / 0**
`BeendeDurchgang()` setzt `g_zyklusPL = 0.0` - das Ergebnis des gerade
BEENDETEN Durchgangs steht nirgends mehr. Wurde der Durchgang NICHT
beendet (Restdefizit), haette dort ein Minus stehen muessen (-330.14).
Nachschauen: Journal-Zeile "Durchgang N beendet. Ergebnis ...".
Wunsch: Ergebnis des letzten beendeten Durchgangs im LEITER-Block zeigen,
z.B. "-Zyklus fertig:  +89.00-$". Je Leiter (in WWSlotStand), gesichert.

**31. SCHWERER FEHLER in V.29: bei mehreren Leitern werden Schliessungen
NICHT verbucht**
Gefunden ueber die Protokolldatei WW_EA_BTCUSD_232351333.csv (V.29-Test):
nach 23:34 mehrere EROEFFNET-Zeilen (u.a. Stufe 6, 1.74 Lot - der Trade,
den der Nutzer im Plus ausgestoppt hat), aber KEINE einzige Zeile
"GESCHLOSSEN". Deshalb stand bei "-Zyklus:" nichts, und die Leiter ging
nicht auf Stufe 1 - die Schliessung kam in der Buchhaltung nie an.
Ursache, aus dem Code bestaetigt:
- `g_bekannt[64]` / `g_bekanntAnz` (Z. 2947) sind GLOBAL, nicht in
  `WWSlotStand`.
- `MerkeStand()` ueberschreibt die Liste mit den Tickets der GELADENEN
  Leiter; `IstOffen()` prueft nur deren `g_offeneTickets`.
- In der Slot-Schleife haelt `g_bekannt` beim Pruefen von Leiter s immer
  die Tickets der VORIGEN Leiter. Schliesst ein Ticket von Leiter s, steht
  es nie in der gerade geprueften Liste -> wird nie verbucht. Nur
  Schliessungen der LETZTEN Leiter werden erkannt - und dann in Leiter 1
  gebucht, also in der FALSCHEN Leiter.
- Mit Slots_Anzahl = 1 laeuft alles richtig (die Schleife hat nur einen
  Durchgang).
Folge: bei mehreren Leitern stimmen Defizit, Stufe und Zyklus nicht mehr.
Mit V.29 NICHT mit mehr als einer Leiter handeln.
Loesung fuer V.30: `g_bekannt` und `g_bekanntAnz` in `WWSlotStand`
aufnehmen (ein- und auslagern wie die Ticketliste in Etappe A),
Deklaration vor die Slot-Funktionen ziehen. Nach dem Einspielen von V.30
einmal RESET, weil die Leitern aus dem V.29-Test verrechnet sind.

Nebenbefund aus den Protokollen (V.29):
- 23:34:13 und 23:37:15 direkt nach dem Neustart "Einstieg abgelehnt: es
  laeuft bereits eine Leiter-Position" - bestaetigt Punkt 16.
- 23:46:55 / 00:10:54 "Stufe 5 gewaehlt" / "Stufe 6 gewaehlt": die Stufen
  wurden VON HAND gewaehlt, das Stufe-6-Oeffnen war also gewollt.
- Die Protokollzeile GESCHLOSSEN rechnet die Abweichung noch nach der
  alten Formel (Ist + Soll): bei einem Gewinn stand z.B. "Abweichung
  835.08". V.16 hat nur das Dashboard korrigiert. In V.30 mit ziehen.

### Nachtrag V.30-Plan — Entscheidungen zu 28-30 und neue Wuensche (13.09.2026)

**Korrektur zum Manager V.241 (Punkt 29)** - der Nutzer hatte recht:
Der Manager hat ZWEI Funktionen am SL.
- `StrictSL_Enforce` (ab Werk an): nur WEITER WEG wird zurueckgeholt,
  enger ziehen bleibt (Ratsche).
- `RRP_Active` "Stopp-Halter" (PIN-Knopf, ab Werk aus, Z. 696 / 8205 ff.):
  `if(curSL<=0 || MathAbs(curSL-rrpWant) > rrpTol) finalSL = rrpWant;`
  haelt den Stopp in BEIDE Richtungen auf seiner Linie. Laesst los bei
  `RRP_ReleaseRR` (1.5 R) bzw. sobald der Stopp den Einstieg erreicht.
Fuer uns: `SL_Hand` 1 = wie der Stopp-Halter, aber ohne Loslassen (es
gibt noch kein Break-Even) - JEDE Handaenderung wird zurueckgesetzt.
Ab Werk 1. Stufen 2 (nur enger, wie StrictSL) und 3 (frei) bleiben.

**32. PlusStop_Regel - entschieden, ab Werk 1**
  1 - GLEICHE STUFE: Restdefizit bleibt offen, die Leiter macht auf
      derselben Stufe weiter (NICHT hoch, NICHT neu nach Defizit gerechnet)
  2 - zurueck auf Stufe 1, Restdefizit abschreiben
  3 - wie 2, aber nur wenn der Gewinn den LETZTEN Einzelverlust
      uebersteigt (egal wie gross das Gesamtdefizit ist), sonst wie 1
Greift in AutoModus 3 (Ausgleich), wenn eine Position im Plus schliesst
(am SL oder von Hand) und das Defizit danach noch > 0 ist.
Umsetzung: in `RueckeWeiter` Fall `warGewinn && g_defizit > 0` -> Stufe
halten und die Stufenfolge-Neuberechnung (SF_DEFIZIT / SF_NUR_HOEHER)
fuer diesen Fall ueberspringen. Fuer Regel 3 neu je Leiter
`g_letzterVerlust` (in WWSlotStand, gesichert). Abschreiben = Durchgang
beenden, Journal "Restdefizit X abgeschrieben".
Rechnung dazu: ein TP-Treffer auf derselben Stufe deckt den Rest sicher,
weil die Stufe fuer das GANZE Defizit gerechnet war und der Rest kleiner ist.

**33. Zyklus-Anzeige (ersetzt Punkt 30)**
"-Zyklus:" (laufender Durchgang) bleibt. Neue Zeile darunter:
    -Zyklus letzt:  +50.00-$        |-Zyklen ges.:  +150.00-$
letzt = Ergebnis des zuletzt BEENDETEN Durchgangs, ges. = Summe aller
beendeten Durchgaenge. Je Leiter (WWSlotStand), gesichert, RESET = 0.

**34. Umschalter statt Leiter-Knoepfe (ersetzt Punkt 22)**
Der Nutzer bevorzugt den Durchschalt-Knopf aus V.29. L1..Ln entfaellt.
- Beschriftung S1/5 -> L1/5, weil "S4" kuenftig die STUFE meint.
- BUY/SELL eroeffnen auf der ANGEZEIGTEN Leiter, die Anzeige springt
  nicht mehr weg. Belegt: "Leiter 2 hat schon eine offene Position -
  mit L2/5 weiterschalten". Sperre: "Leiter 1 handelt nur Long".
- Die Automatik waehlt weiter nach Defizit zuerst / niedrigste Stufe.

**35. "-Schwebend:" mit Stufe**
    -Schwebend:  S4-0.03/-12.40-$
Ohne offene Leiter-Position ohne S-Vorsatz.

**36. "-Leiter:" im LEITER-Block, direkt ueber "-Stufe:"**
    -Leiter:  2 / 5-nur Long        |-seit:  14:22
Richtungsteil = eigene Einstellung der Leiter (nur Long / nur Short /
beide). "seit" = Start des laufenden Durchgangs, frei = "-". Die Kopfzeile
"-Slot: / -Leitern:" aus V.29 entfaellt (ersetzt durch diese Zeile und
den Block AKTIVE LEITERN).

Der Nutzer will jetzt die Gesamtliste. Bauen erst auf ausdrueckliches Wort.

### Nachtrag V.30-Plan — Rueckfrage beim Knopf "-> N" (14.09.2026)

**37. FEHLENDE RUECKFRAGE: Knopf "-> N" (TOLOG) neben RESET**
Test des Nutzers mit V.29: Stufe von Hand gewaehlt, aus Versehen auf den
Knopf "-> 1" geklickt - die Stufe sprang OHNE Rueckfrage auf 1 zurueck.
Aus dem Code bestaetigt: Stufenknoepfe fragen (Frage_Stufe, ab Werk 3
immer), RESET fragt (Frage_Reset), aber der Zweig `knopf == "TOLOG"`
setzt `g_aktStufe = g_logischeStufe` direkt.
Loesung: neue Eingabe `Frage_Logisch = true` ([RUECKFRAGE]). Fenster:
    Leiter 2 - zurueck auf Stufe 1?
    Aktiv jetzt:       Stufe 6  (von Hand gewaehlt, Risiko 105.00)
    Zuletzt gespielt:  Stufe 5  VERLOREN  -52.40
    Defizit offen:     -210.33
    Logisch waere:     Stufe 1  (Risiko 8.82)
    Das Defizit bleibt offen - nur die Stufe wird umgestellt.

**38. Dieselben Angaben in ALLEN Stufen-Rueckfragen**
Stufenknopf, "-> N" und RESET zeigen einheitlich: Leiter, aktive Stufe
(mit "von Hand" wenn abweichend), zuletzt gespielte Stufe mit Ergebnis
und Betrag, offenes Defizit. RESET dazu, dass Defizit und Statistik
verloren gehen.

**39. Anzeige "zuletzt / vorher" im LEITER-Block, direkt unter "-logisch:"**
    -zuletzt:  5-VERLOREN-(-52.40-$)     |-vorher:  6-von Hand
zuletzt = Stufe des letzten GESCHLOSSENEN Trades mit Ergebnis und Betrag,
gruen/rot. vorher = die Stufe, die vor der letzten Handaenderung aktiv
war (Stufenknopf, "-> N", RESET) - damit man nach einem Fehlklick sieht,
wohin man zurueck muss. "-" wenn es keine gibt. Je Leiter
(WWSlotStand), gesichert. Neuer Protokolleintrag bei jeder Handaenderung
"Stufe von Hand: 6 -> 1 (Knopf -> 1)".
Nutzer hat noch nicht "bau" gesagt.

### Nachtrag V.30-Plan — Kapital aus dem Konto (14.09.2026)

**40. Neue Auswahl `Kapital_Quelle` (Idee des Nutzers)**
Statt immer eine Zahl bei `Kapital` einzutragen:
    1 - use account balance  = das Kapital ist der KONTOSTAND
    2 - use fixed capital    = die Zahl aus `Kapital` wie bisher (ab Werk,
                               damit sich fuer bestehende Einstellungen nichts aendert)
Dazu `Kapital_KontoPct` = 100: welcher Anteil vom Kontostand genommen wird.
100 = das ganze Konto, wie vom Nutzer gewuenscht.
Gilt nur bei LeiterQuelle 1 (aus dem Kapital rechnen).

Wichtige Regeln dabei:
- BALANCE, nicht Equity: Equity schwankt mit jeder offenen Position, die
  Leiter wuerde mitten im Trade neu rechnen.
- EINGEFROREN je Durchgang: der Kontostand wird beim START eines
  Durchgangs uebernommen und bleibt fest, bis der Durchgang fertig ist.
  Grund: nach einem Verlust ist der Kontostand kleiner - neu gerechnet
  wuerden ALLE Stufen kleiner, die naechste Stufe deckte das Defizit
  nicht mehr und die Leiter waere kaputt. Je Leiter in WWSlotStand,
  gesichert.
- Mehrere Leitern: bei Quelle 1 wird der Kontostand IMMER aufgeteilt,
  auch wenn Slots_KapitalTeilen = false - sonst riskierten 5 Leitern das
  Fuenffache des Kontos.
- Der Kontostand enthaelt auch Ergebnisse von Hand-Trades und anderen
  EAs - die Leiter waechst und schrumpft damit mit.
- Mindestkapital-Pruefung wie bisher, nur gegen den uebernommenen Wert.
- Dashboard "-Initial Capital:" traegt die Quelle mit: "1000.00-$-(Konto)"
  bzw. "(fest)". Startfenster und "So stellst du es ein" erklaeren es.
Nutzer hat noch nicht "bau" gesagt.

**40a. Aufteilen bei Kontostand - ENTSCHEIDUNG DES NUTZERS (ersetzt die
Regel "bei Quelle 1 wird IMMER aufgeteilt")**
Der Schalter `Slots_KapitalTeilen` (ab Werk true) gilt auch bei Quelle 1:
    true  -> jede Leiter bekommt Kontostand x Pct / Anzahl Leitern
             (4 Leitern, 1000 Konto, 100 % -> je 250)
    false -> jede Leiter rechnet mit dem GANZEN Kontostand
             (4 Leitern -> je 1000, zusammen 4000 im Risiko)
Kein Zwang, stattdessen eine WARNUNG. Bedingung allgemein gefasst:
alle Leitern zusammen riskieren mehr als der Kontostand
(Leiter.KapitalGesamt() > AccountBalance()). Faengt damit auch einen zu
hoch eingetragenen festen Betrag.
Text:
    ACHTUNG: Alle 4 Leitern rechnen mit demselben Kontostand 1000.00.
    Zusammen stehen 4000.00 im Risiko - mit diesen Einsaetzen ist
    eigentlich nur EINE Leiter gedeckt.
    Abhilfe: Slots_KapitalTeilen = true oder weniger Leitern.
Wo:
- in der Kauf-/Verkauf-Rueckfrage oben als Warnung
- ist die Rueckfrage abgeschaltet: Statuszeile rot + Journal
- in der Rueckfrage beim Umschalten auf AUTOMATIK
- im Startfenster
- Dashboard: Wert "-Initial Capital:" rot
Jede Leiter uebernimmt ihren Anteil beim Start IHRES Durchgangs. Die
Mindestkapital-Pruefung laeuft je Leiter gegen deren Anteil.

### Nachtrag V.30-Plan — Kapital je Leiter, Leiter-Hoechstzahl, EMA-Saetze (14.09.2026)

**41. Kapital je Leiter sichtbar (Wunsch des Nutzers)**
"Start" = das Kapital, mit dem die Leiter rechnet (ihr Anteil, beim Start
ihres Durchgangs eingefroren). Ungeteilt + Kontostand = der Kontostand
beim Start, z.B. Leiter 1 10000, Leiter 2 9500.
Ziel = Start + Win Profit dieser Leiter. Jetzt = Start + Zyklus-Ergebnis
+ Schwebend.
LEITER-Block (angezeigte Leiter):
    -Startkapital:  10000.00-$             |-Ziel:      10150.00-$-(+1.50-%)
    -Stand jetzt:   9870.40-$-(-1.30-%)    |-bis Ziel:  +279.60-$
AKTIVE LEITERN, je Leiter zusaetzlich rechts:
    -Leiter 1:  Long-St.3/10-0.03/-12.40-$   |-Start/Ziel:  10000.00/10150.00

**42. Meldung "hoechstens X Leitern" (ergaenzt 40a)**
    ungeteilt: maxL = floor(Kontostand / Kapital je Leiter)
               (Kontostand 100 % -> 1; fest 3000 bei 10000 Konto -> 3)
    geteilt:   maxL = floor(Kapital / Mindestkapital)  (Anteil je Leiter
               darf nicht unter das Mindestkapital fallen)
Text: "Du hast 5 Leitern aktiviert. Mit 10000.00 Kapital gehen hoechstens
3 Leitern - bitte Slots_Anzahl auf 3 reduzieren." Nur Warnung, kein
Zwang. Selbe Stellen wie 40a (Startfenster, BUY/SELL, AUTOMATIK, Status,
Dashboard rot).

**43. EMA-Saetze und Lage der Linien**
Manager V.241 nachgelesen: MA01..MA10 (je Periode, Art, Preis,
DynamicColor gruen ueber/rot unter dem Kurs, Farbe, Breite, Hintergrund
-1/0/1), Voreinstellung 5/8/13 mit #EF5350 / #4169E1 / #9370DB,
Vwap_Background, Ebenen (Layer_Nr_MA/VWAP: "was zuletzt angelegt wird,
liegt oben"), MA_DrawOrder (langsamste hinten), MA_DashboardOnTop (Panel
nach neuen Linien-Objekten neu aufbauen, sonst malen die Linien durch).
Signalpfeile 5/8/13 gibt es dort auch (nur Anzeige) - NICHT uebernommen,
Nutzer nicht danach gefragt.
Neue Eingabe `EMA_Satz` (EMA_An bleibt Hauptschalter):
    1 - EMA 8 weiss, wie bisher (ab Werk)
    2 - 5/8/13: rot #EF5350, blau #4169E1, lila #9370DB (Manager)
    3 - 21/50/200: gelb, grau, orange (Nutzer)
    4 - Fibonacci 5/8/13/21/34/55/89/144/233/377 (10 Linien)
        5/8/13 wie Satz 2, 21 gelb, 55 grau, 233 orange (wie Satz 3),
        34 tuerkis, 89 gruen, 144 braun, 377 rosa (selbst gewaehlt).
        Nutzer nannte 5 8 13 21 55 89 144 + zwei weitere - die 34 fehlte,
        gehoert aber zur Reihe; mit ihr sind es genau 10 Linien.
    5 - eigene: EMA1..EMA10 je Periode (0 = aus) und Farbe
Gemeinsam fuer alle Linien: EMA_Methode, EMA_Preis, EMA_Zeit, EMA_Breite.
`EMA_Farbmodus`: 1 feste Farben (ab Werk) | 2 nach Kurslage (Kurs darueber
gruen, darunter rot, wie Manager) | 3 nach Richtung (steigt/faellt, das
bisherige EMA_TrendFarbe).
HANDELS-EMA bleibt `EMA_Periode` (8) fuer Richtung, Kreuzung, EMA-SL. Ist
sie nicht im Satz (Satz 3), wird sie zusaetzlich weiss gezeichnet,
abschaltbar (`EMA_HandelZeigen`).
Lage: `EMA_VorKerzen = true`, `VWAP_VorKerzen = true`, `EMA_UeberVWAP`
bleibt true. Zeichenfolge: VWAP zuerst, dann die EMAs langsamste zuerst,
schnellste zuletzt. Neue Segmente am rechten Rand entstehen in derselben
Folge. Liegen Linien VOR den Kerzen, wird das Panel nach jedem neu
angelegten Linien-Objekt neu aufgebaut (wie MA_DashboardOnTop) - sonst
kaeme der V.10-Fehler zurueck.
Hinweis Objekte: Linien_Kerzen 300 x 11 Linien = 3300 Chart-Objekte.
Nutzer: "bau erst, wenn ich sage bau". Gesamtliste seit V.29 geliefert.

### Nachtrag V.30-Plan — RESET, Leiter-Knoepfe, Rueckfragen, Signale, Overshoot (14.09.2026)

**44. RESET getrennt (Wunsch des Nutzers)**
- `RESET`     = NUR die angezeigte Leiter: Stufe 1, Defizit 0, Durchgang,
                Zyklus, Zyklen letzt/ges., vorher, ihre Pivot-Auftraege.
                Statistik und Kontowerte (Gesamt, Heute, Max-DD, Trades,
                Trefferquote) bleiben.
- `RESET ALL` = alle Leitern UND die Statistik (das, was RESET in V.29 tat).
Beide mit Rueckfrage, die sagt, WAS zurueckgesetzt wird. Offene Positionen
bleiben immer unberuehrt. Zweite Knopfreihe: RESET | RESET ALL | -> N | Leiter 1/5.

**45. Leiter-Knoepfe UND Umschalter (ersetzt 34: beides)**
- Neue Knopfreihe ueber den Stufenknoepfen, ein Knopf je aktiver Leiter:
  `L1-S4` = Leiter 1, Stufe auf der sie laeuft bzw. als naechstes laeuft.
  Farben: gewaehlt hervorgehoben, Position offen gruen, Defizit rot,
  frei grau. Klick = diese Leiter anzeigen (Stufenknoepfe, LEITER-Block,
  Ziel von BUY/SELL). Nur bei mehr als einer Leiter, klappt mit dem
  Stufenblock zu.
- Der Umschalter unten bleibt, Beschriftung `Leiter 1/5` (= Leiter 1 von 5),
  eigener breiterer Knopf.

**46. ALLE Knoepfe mit Rueckfrage (Code durchgesehen)**
Ohne Rueckfrage waren: Schalter Z0-Z9, [-] Minimieren, SLOT-Umschalter,
"-> N". PAUSE hat eine, ab Werk aber aus.
Neu: Frage_Zuklappen, Frage_Minimieren, Frage_Leiter (Leiter-Knoepfe und
Umschalter), Frage_Logisch, Frage_ResetAlle, Frage_Kopf_SIG. Frage_Pause
ab Werk AN. Alle ab Werk AN, wie vom Nutzer gewuenscht. Hinweis an den
Nutzer: bei den Zuklapp-Schaltern koennte das nerven - abschaltbar.

**47. EMA-Knopf im Kopf schaltet auch den Satz**
MessageBox mit MB_YESNOCANCEL:
    Linien sind an:  JA = naechster Satz ("2-5/8/13 -> 3-21/50/200"),
                     NEIN = EMAs ausschalten, ABBRECHEN = nichts
    Linien sind aus: "EMAs einschalten? (Satz 2-5/8/13)" JA/NEIN
Ohne Rueckfrage (Frage_Kopf_EMA aus): Klick = naechster Satz, nach dem
letzten aus, dann wieder Satz 1. Gewaehlter Satz wird gespeichert wie die
anderen Knopfstaende. Saetze wie Punkt 43 (1 EMA 8 weiss, 2 5/8/13,
3 21/50/200, 4 Fibonacci, 5 eigene). Nutzer sagte "vier dann vierhundert g"
- als Fibonacci verstanden, wie zuvor festgelegt.

**48. Signalpfeile 5/8/13 aus dem Manager (Wunsch, ab Werk AUS)**
Uebernommen: Abschnitt 54 (Kreuzung schnelle/langsame Linie, Trendfilter
dritte Linie, Schluss ueber allen drei, Regelsatz 0/1, Durchschlagskerze,
Filter: Uhrzeit, Mindestkoerper, Wartezeit, Mindestabstand, erstes je Tag,
Trauben ausduennen, nur bei Seitenwechsel, Text, Tooltip, Abstand ATR),
Abschnitt 55 (zweites Signal an eigener Linie, ab Werk aus), Abschnitt 58
(Alarm: Fenster/Ton/Push/Mail). Sig_An = false, Alarm ab Werk aus.
Perioden der Signal-Linien eigene Eingaben (5/8/13), unabhaengig vom
gezeichneten EMA-Satz. Nur Anzeige, handelt nichts. Neuer Kopfknopf SIG.
NICHT uebernommen: OsMA-Bestaetigung/Divergenz (braucht das OsMA-Fenster
des Managers, Abschnitt 272) und R-Level-Linien an den Pfeilen (17).

**49. Overshoot wie im Manager (ersetzt unseren 1.5-R-Sofortschluss)**
Manager: Overshoot_GraceSeconds 180, HardMax (Pips 18000 oder ATR 3.0 x 1 R),
SLRef 3 = effektiver SL.
Fuer uns:
- Kurs jenseits des SL -> Gnadenfrist `Overshoot_GnadeSek` = 180. Kommt er
  zurueck, laeuft die Uhr neu. Steht er nach 180 s noch jenseits -> Schluss.
- Harte Notbremse `Overshoot_Hart` ab Werk ATR 3.0 x 1 R (alternativ feste
  Pips) -> sofort.
- Bezug = der gemerkte SL aus dem SL-Schutz.
- SL-Schutz schliesst NICHT mehr selbst, wenn der Kurs schon hinter dem
  gemerkten SL steht: der SL laesst sich dann nicht setzen (Broker lehnt
  ab), der Overshoot uebernimmt mit Frist und Notbremse.

**50. TP-Schutz: beide Richtungen** (naeher und weiter weg), geloeschter TP
wird neu gesetzt. Toleranz mindestens 1 Pip. Wie Manager StrictMode.

**51. Zeitversatz 1:1 wie Manager (ersetzt "(+1h)")**
Direkt an die Uhrzeit angehaengt, im SELBEN Feld, gleiche Schrift, Groesse,
Farbe: `22:18-{-PC+1H-}-`. Minuten zweistellig, wenn nicht glatt: `+5H30`.
Eingaben wie Manager: ClockDiff_Show, _Open "-{-", _Label "PC",
_HourChar "H", _Close "-}-", _MinMinutes 0, _HideWhenZero false.

**52. Beschriftungen:** "-Max.-DD:" und "-Akt.-DD:".

**53. Schwebend mit Lot-Kennung:** `S4-0.03-L/-12.40-$`. Dieselbe
Schreibweise in AKTIVE LEITERN (`Long-St.3/10-0.03-L/-12.40-$`).
Nutzer: bauen erst auf "bau".

## V.30 — GEBAUT am 14.09.2026

**Datei:** `-WealthWarriors-EA-V.30-13.09.2026-.mq4` (12.814 Zeilen). Nach jeder Etappe mit
dem lokalen MetaEditor als KOPIE im Arbeitsordner probekompiliert: zuletzt 0 Fehler, 0 Warnungen.

### Etappen
- A  Ticketliste je Leiter, RESET-Schleife, Auto_MaxLeitern + Leiterwahl, Statistik-Stelle_Her,
     Loeschliste ArraySize, "-Letzte St." nur geschlossene Trades
- B  LeiterN_Richtung / LeiterN_Einstieg
- C/D g_bekannt je Leiter (Buchungsfehler #31), PlusStop_Regel, Kapital_Quelle + KontoPct +
     Einfrieren je Durchgang, KapitalWarnung (hoechstens X Leitern), SL_Hand 1/2/3, TP-Schutz
     beide Richtungen, Overshoot wie Manager (Gnadenfrist 180 s, Notbremse 3 R), RESET nur die
     angezeigte Leiter + RESET ALL, BUY/SELL auf der angezeigten Leiter, einheitliche Rueckfragen
     (InfoLeiter), Frage_Logisch/_ResetAlle/_Leiter/_Minimieren/_Zuklappen, Knopf Leiter 1/5,
     Protokoll "Stufe von Hand", GESCHLOSSEN mit Plan + richtiger Abweichung.
     BEFUND beim Bau: mit Slots_KapitalTeilen = true rechnete JEDE Leiter mit dem VOLLEN Kapital
     (a1 = Kapital / G) - geteilt wurde nur die Anzeige. Behoben: a1 = KapitalBasis() / G.
- E  Dashboard 620 breit (Spalte 2 bei 350/455), Trennlinien aus der Breite, SEP0 unter dem Titel,
     Schalter 0 in der Date/Time-Zeile, Block 9 (unten) und 10 (ACTIVE LADDERS) zuklappbar, blaue/
     rote Schalter, Zeitversatz 1:1 Manager (-{-PC+1H-}-), On-Time 0H 0M, -Max.-DD/-Akt.-DD,
     LADDER: -Leiter/-seit, -zuletzt/-vorher, -Schwebend S4-0.03-L/..., -Zyklus letzt/-Zyklen ges.,
     -Startkapital/-Ziel, -Stand jetzt/-bis Ziel, Init.Cap. mit (Konto)/(fest);
     DAILY GOALS aus der Broker-Historie (Heute/Gestern/Woche/Monat, Sessions x von y);
     Leiter-Knoepfe L1-S4; Stufenknoepfe 1:8.82/17.64 (Stufen_Knopf_Zahlen 1 = zwei Stellen,
     2 = ganze Zahlen); Titel LADDER / STATISTICS / ACTIVE LADDERS.
- F1 Sicherung_Modus (1 aus | 2 schliessen | 3 SL nachziehen), Basis letzter Verlust / Defizit,
     Aufschlag %, Ab %, Mindestabstand. Nachbuchen nach Neustart (NachbuchenAnmelden).
     Statuszeile meldet jede Schliessung. STATISTICS "-Leitern:" heisst "-Zyklen: heute x / ges. y".
     Kommentar WW30-BTC-L1-S2-D1 (Kommentar_Asset, _AssetZeichen, _Leiter).
- F2 Chart-Grafik aus dem Manager per Skript uebernommen (extrakt.py, 96 Funktionen, 688 Eingaben,
     31 Enums, Objektnamen WWG_): MA-Linien mit EMA_Preset 1-5 (Fibonacci-Farben: 5/8/13 wie
     Manager, 21 gelb, 34 tuerkis, 55 grau, 89 gruen, 144 braun, 233 orange, 377 rosa),
     EMA_Farbmodus, EMA_VorKerzen, VWAP_VorKerzen, Handels-EMA extra; Kursmarken (Haupt aus,
     Marke 1/6/7 an), Signalpfeile + Signal 2 + Alarm (aus), R-Level (aus), Sweeps (aus),
     Extrempunkte (aus), OsMA-Feld (aus) mit Knopf. Kopfknoepfe SIG / L / RR; EMA-Knopf mit
     JA weiter / NEIN zurueck / ABBRECHEN, Ring 1-5-aus. Panel.NachVorn holt das Panel nach neuen
     Linien-Objekten nach vorn. Knopfstaende gespeichert, Eingabe-Aenderung gewinnt.
     NICHT uebernommen: manuelle R-Level (MRL), Layer-System (feste Reihenfolge), Signal-Zeile
     des Dashboards (OsMA-Feld zeigt nur die letzte Pfeilrichtung).
- H  Limit per Knopf: Rueckfrage JA = Markt, NEIN = Limit (Limit_AbstandPips, ab Werk 2000),
     ABBRECHEN; Limit je Leiter gemerkt, zweiter Druck loescht, Limit_GueltigMin, RESET/CLOSE/
     Ende raeumen ab, "-Auftrag:" zeigt ihn.
- I  Englische Abschnitts-Ueberschriften (Manager-Abschnitte als 13k-01 ...) und Kennungen,
     Hilfe "Mehrere Leitern" aktualisiert, Fenster 4 "Dashboard erklaert" und 5 "So stellst
     du es ein", Fenster 2 zeigt Kapital-Quelle, Plus-Stopp, SL von Hand, Sicherung, Limit, EMA.

Nach dem Einspielen: einmal RESET ALL (Leitern aus dem V.29-Test sind falsch verrechnet).
DAILY GOALS: im MT4-Reiter Kontoverlauf "Gesamter Verlauf" einstellen.

## V.31 — 14.09.2026 (kleine Nachbesserungen, Nutzer testet V.30)

**Datei:** `-WealthWarriors-EA-V.31-14.09.2026-.mq4` (Kopie von V.30 plus):
- Limit-Abstand je Asset: `Limit_Abstand_BTC` 2000, `Limit_Abstand_Gold` 10, sonst
  `Limit_AbstandPips` 20. Erkennung wie beim Spread-Filter (BTC/BITCOIN, XAU/GOLD).
  Hinweis an den Nutzer: bei Gold mit 2 Nachkommastellen ist 1 Pip = 0.01.
- `Leiter_Knoepfe_Zeigen` und `Leiter_Umschalter_Zeigen` (beide ab Werk an) - jede
  Kombination moeglich.
- Rueckfragen (InfoLeiter): Asset, Leiter, aktive Stufe, zuletzt gespielt, "Durchgang bisher"
  (realisiert), "Noch aufzuholen" bis die Leiter wieder im Plus ist, "Ziel mit Puffer", vorher.
- `Kommentar_Rahmen` = true: -WW31-BTC-L1-S2-D1- (19 von 31 Zeichen).

### Fragen des Nutzers, beantwortet (ohne Code)
- Sicherung Modus 3 = genau sein Wunsch (Start ab Basis + 30 %, SL sichert Basis + 10 %).
  Basis 1 = letzter Einzelverlust, Basis 2 = ganzes Defizit des Durchgangs.
- TP schon erreicht beim TP-Schutz: spaetere Optionen - Teil-Schluss X %, nur Deckung
  (wie Waechter 2) mit Freilaeufer-Rest, oder SL auf Gewinn ziehen statt schliessen.
- Offen fuer spaeter, auf Wunsch: manuelle R-Level (MRL), Ebenen-System, Signal-Zeile.

## V.32 — geplant, noch nicht gebaut (wartet auf "bau")

54. Limit-Abstand: `Limit_Abstand_BTC` 2000 -> **1000** (= 10 $), `Limit_Abstand_Gold`
    10 -> **100** (= 1 $). Nachgerechnet: Sym.PipSize() liefert bei 2 UND 3 Nachkomma-
    stellen 0.01, also 100 Pips = 1 $ bei Gold, 1000 Pips = 10 $ bei BTC.
55. Betraege in den Rueckfragen mit Vorzeichen und Einheit wie im Dashboard:
    `+10.00-$`, `-10.00-$`. Neuer Helfer GeldTxt(double) mit Zeige_Einheit/Einheit_Geld.
56. Manuelle R-Level-Linien (MRL): Entry, SL, TP aus dem laufenden CRV, ab Werk AN,
    `MRL_ExtendBars` = 3 Kerzen nach rechts, Farben/Dicke einstellbar, Zusatzstufen
    1R/3R ab Werk aus, `MRL_FremdeTrades` ab Werk aus (fremde Trades werden nur
    gezeichnet, nie angefasst).
57. Ebenen-System als nummeriertes Dropdown `Ebenen_Modus` (1-Standard, 2-Signale und
    R-Level vorn, 3-Kursmarken vorn, 4-eigene Reihenfolge) plus je Gruppe eine Zahl
    (Ebene_EMA 10, Ebene_VWAP 20, Ebene_Marken 30, Ebene_Signale 40, Ebene_RLevel 45,
    Ebene_Sweeps 50, Ebene_Extrem 60). Steuert die Reihenfolge in GrafikZeichnen().
58. Einstieg auf das naechste Kerzen-Open. Zweiter Wartegrund in der bestehenden
    Vormerkung (g_warteTyp, je Leiter gespeichert). `Kerzen_Open_TF` (0 = wie Chart),
    `Kerzen_Open_MaxSek` = 0. Eroeffnet beim ersten Tick der neuen Kerze zum Markt;
    ist dann der Spread zu hoch, faellt er in die Spread-Vormerkung.
59. Order-Art als eigene Knoepfe unter BUY/SELL: **M** (Market), **L** (Limit),
    **K** (Kerzen-Open). Der aktive leuchtet, BUY/SELL macht genau das, mit passender
    Rueckfrage. `Order_Knoepfe_Zeigen`, `Order_Knopf_K_Zeigen`, `Order_Art_Start`
    (Startzustand), `Order_Knopf_Text` (1-kurz M/L/K, 2-lang MARKET/LIMIT/KERZE).
    Loest die Drei-Knopf-Rueckfrage ab; `Limit_Anbieten` bleibt als Rueckfallweg,
    wenn die Knoepfe aus sind (MessageBox kann nur drei Knoepfe).
60. Richtung sichtbar machen: Statuszeile "Stufe 2 LONG eroeffnet, 0.03 Lot" und
    "-Letzte St.: 1-LONG-VERLOREN". Dafuer neues Feld g_letztTyp (Richtung des zuletzt
    GESCHLOSSENEN Trades), je Leiter gesichert und in den Global Variables.
    `Text_Richtung` (1-LONG/SHORT, 2-BUY/SELL).
61. DAILY GOALS "-Heute:" - die Prozentzahl ist KEIN Fehler: sie misst die Ziel-
    erreichung (heute realisiert / Tagesziel), nicht den Kontostand. 21 $ bei einem
    Tagesziel von 20 $ sind 105 %. Klarer beschriftet als "(105-%-Ziel)", dazu
    `Heute_Prozent_Bezug` (1-vom Tagesziel, 2-vom Leiterkapital, 3-vom Kontostand).
62. FEHLER: BaueKopf() erbt m_sichtbar vom zuletzt gezeichneten Block. Ist Block 9
    zugeklappt, steht m_sichtbar am Ende von Zeichne() auf false und die GANZE
    Kopfleiste (ON, EMA, VW, SIG, L, RR, X, S, [-]) wird mit OBJ_NO_PERIODS angelegt,
    also unsichtbar - auch der Minimieren-Knopf zum Wiederaufklappen. Fix wie in Sep():
    BaueKopf() setzt m_sichtbar = true und stellt am Ende zurueck.
63. `Dashboard_StufenGroesse` ab Werk 7 -> **8** (wieder wie die Panelschrift). Knopf ist
    118 px breit, "10:107.86/215.72" braucht bei Consolas 8 rund 112 px - passt.
64. `Frage_Minimieren` und `Frage_Leiter` ab Werk **aus** (Panel ein-/ausklappen,
    Umschalter "Leiter 1/3", Leiter-Knoepfe L1/L2/L3). `Frage_Zuklappen` war schon aus.
65. CLOSE-Aufteilung. Bisher schliessen BEIDE Knoepfe nur g_magicAkt, also nur die
    angezeigte Leiter - es gab gar kein "alles zu". Neu:
    - Kopfknopf X  = ALLE Leitern, Schleife ueber die Slots. Dialog nennt ausdruecklich
      die eigenen Magic Numbers ("nur Positionen mit Magic 31000-31002 auf BTCUSD,
      fremde EAs und Handtrades bleiben unberuehrt").
    - CLOSE unten = nur die angezeigte Leiter, Dialog nennt Leiter und Magic.
    Getrennte Schalter `Frage_CloseAll` (X) und `Frage_CloseLeiter` (CLOSE), beide an.
66. Dashboard-Zeile "-Magic:" zeigt schon die Magic der ANGEZEIGTEN Leiter (g_magicAkt)
    und wechselt mit. Ergaenzt um Leiter-Nummer und den ganzen Bereich:
    "-Magic: 31002  (Leiter 3, alle 31000-31002)".
67. Statuszeile nach dem Schliessen um Richtung und Symbol ergaenzt:
    "Leiter 3: Stufe 2 SHORT BTCUSD geschlossen -3.00-$ - weiter mit Stufe 3"
    (braucht g_letztTyp aus Punkt 60).

## V.32 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 13615 Zeilen)

**Datei:** `-WealthWarriors-EA-V.32-15.09.2026-.mq4` (Kopie von V.31 plus die Punkte
54-67 und 68). Im Projektordner und im Experts-Ordner, beide byteweise gleich.
V.30 und V.31 unveraendert.

68. Trennlinien bekommen Namen: SEP1 `SETTINGS`, SEP2 `RISK`, SEP4 `STAGES`,
    SEP5 `LAST TRADE`, SEP7 `CONTROLS`. Zugeklappt liest sich das Panel jetzt wie ein
    Inhaltsverzeichnis. SEP0 bleibt ohne Namen, sie hat gar keinen Schalter.
69. Der Freiraum unter der obersten Trennlinie (Bild 1 des Nutzers): die Date/Time-Zeile
    behaelt ihre Zeile mit Absicht, damit der Schalter von Block 0 nicht auf dem von
    Block 1 liegt - bis V.31 war sie aber UNSICHTBAR, wenn Block 0 zuklappte. Jetzt wird
    sie immer angezeigt, der Platz traegt also Datum und Uhrzeit statt nichts.
70. Neue Panelzeile `-Order-Art:` mit Nummer, bei 3 dazu Zeiteinheit und Restzeit.
71. Info-Fenster 2 zeigt Order-Art, Kerzen-Open, R-Level manuell, Ebenen, Heute-Prozent.

### Technische Notizen
- Kerzen-Open ist ein ZWEITER Wartegrund derselben Vormerkung: `g_warteArt` 0 = Spread,
  1 = Kerze, dazu `g_warteKerze`. Beide je Leiter im Slot gesichert. Macht die Kerze auf
  und der Spread steht im Weg, schwenkt die Vormerkung auf den Spread um statt zu
  verfallen.
- `g_orderArt` haengt an den Knoepfen ORDM/ORDL/ORDK, wird in den Global Variables
  (Key ORDART) gesichert und ueberlebt einen Neustart. Startwert `Order_Art_Start`.
- MRL zeichnet je offenem Ticket eine Objektgruppe `WWG_MRL_<ticket>_`. Aufgeraeumt wird
  ueber den Abgleich mit den wirklich offenen Tickets, nicht ueber ein Ereignis.
- `EbeneVon()` liefert je Gruppe eine Zahl, `GrafikZeichnen()` sortiert danach und
  zeichnet aufsteigend - die groesste Zahl kommt zuletzt und liegt oben.

## V.33 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 13612 Zeilen)

**Datei:** `-WealthWarriors-EA-V.33-15.09.2026-.mq4`. Drei Nachbesserungen an V.32:

72. Statuszeile ohne die beiden Leerzeichen um den Pfeil und mit Bindestrich nach der
    Stufe: `Leiter 3, Stufe 2-(SHORT-BTCUSD-geschlossen -3.00-$)->weiter mit Stufe 3`.
73. Panelzeile `-Letzte St.:` heisst jetzt `-Letzte-St.:`.
74. ZURUECKGENOMMEN aus V.32: die Date/Time-Zeile klappt wieder MIT Block 0 zu. Der
    Nutzer will Datum und Uhrzeit ausblenden koennen; die eine leere Zeile darunter
    bleibt also stehen. Sie ist noetig, damit der Schalter von Block 0 nicht auf dem
    von Block 1 liegt.
    Wegzubekommen waere sie nur, indem der Schalter von Block 0 auf die Trennlinie SEP0
    rueckt - dort stoesst er bei Kopf_RandOben 5 und Kopf_KnopfH 15 an den [-]-Knopf
    (Ueberschneidung 32..36 px). Mit Kopf_RandOben 0 und Kopf_KnopfH 13 ginge es, dann
    werden die Kopfknoepfe aber kleiner. Nicht gebaut, nur notiert.

## V.34 — geplant, noch nicht gebaut (wartet auf "bau")

75. ZURUECKGEBLIEBENE PFEILE IM CHART. Fotos des Nutzers: Objekt
    "#996519289 buy 0.03 BTCUSD at 0.00", Farbe 0,130,60 (= Farbe_Buy), Beschreibung
    "-WW31-BTC-L3-S2-D1-", dazu rot "... stop loss at 79281.30". URSACHE: der EA gibt
    MT4 eine Pfeilfarbe mit - OrderSend(..., frb) an drei Stellen (Markt, Markt ohne
    Stops fuer ECN, Pending) und OrderClose(..., clrOrange). Ist die Farbe nicht clrNONE,
    zeichnet MT4 SELBST Eroeffnungspfeil, SL-/TP-Striche und Schliesspfeil - und laesst
    sie nach dem Schliessen liegen. OrderModify und OrderDelete geben schon clrNONE.
    "at 0.00" im Namen ist nur MT4-Beschriftung: Eroeffne() bricht bei preis <= 0 ab,
    und der SL 79281.30 ist vom echten Ask gerechnet.
    Schiebt man SL/TP VON HAND, setzt MT4 eigene Marker "#ticket sl modified" - die
    kommen nicht vom EA.
76. Schicht 1 - gar nicht erst entstehen lassen: `Handels_Pfeile` (ab Werk AUS), dann
    clrNONE in allen OrderSend und in OrderClose.
77. Schicht 2 - aufraeumen wie CleanupOrphanedArrows im Manager V.241: OBJ_ARROW (und
    OBJ_TREND) mit Namen "#<ticket> ...", Ticket aus dem Namen gelesen, geloescht wenn die
    Position zu ist. `Marker_Aufraeumen` 1-aus / 2-nur SL/TP-Striche / 3-alle #Ticket-Marker
    (Standard 3), `Marker_Standzeit` Sekunden (0 = erst wenn zu), `Marker_NurDiesesSymbol`
    true, `Marker_NurEigeneMagic` TRUE (anders als der Manager: fremde EAs und Handtrades
    bleiben unberuehrt), `Marker_Unbekannte_Lassen` true, `Marker_PruefSek` 10,
    `Marker_BeimEntfernen_Alle` false, `Marker_Log`. Laeuft im Timer und in OnDeinit.
    Liegengebliebene Pfeile aus V.30/V.31 verschwinden damit beim ersten Start.

### V.34 — Korrekturen nach Rueckfrage des Nutzers (15.09.2026)
76a. `Handels_Pfeile` ab Werk **AN** (nicht aus, wie in 76 vorgeschlagen). Der Nutzer will
     Eroeffnungspfeil und SL/TP-Striche sehen, solange die Position laeuft. Mit AN bekommt
     auch OrderModify die Farbe - sonst bliebe der rote Strich der Eroeffnung am ALTEN
     Stop stehen, wenn der EA den SL verschiebt (Sicherung, Stopp-Halter).
77a. Pruefabstand wie im Manager: `Marker_PruefSek` = **3** (Manager CleanupIntervalSec 3),
     dazu einmal beim Start und beim Entfernen. Ablauf je Marker wie im Manager:
     Position zu -> weg; Standzeit > 0 und abgelaufen -> weg; Position offen und
     `Marker_NurNeueste` -> nur der neueste SL- und der neueste TP-Strich bleiben.
77b. Modi neu beschrieben: 1-aus / 2-nur SL- und TP-Striche (Namen mit "stop loss",
     "take profit", " sl ", " tp ", "modified") / 3-alles zum Ticket, also auch Eroeffnungs-
     und Schliesspfeil (Standard). ABWEICHUNG vom Manager: dessen Standard MRKN_MODIFIED
     trifft nur Namen mit "modified" - der rote Strich des Nutzers ("... stop loss at
     79281.30") enthaelt das nicht und bliebe liegen. Ausserdem zaehlt der Manager
     "stop loss at" als Sorte 2 (nie verglichen); hier zaehlt er als SL, damit
     Marker_NurNeueste ihn nach einer Verschiebung wirklich ersetzt.
77c. `Marker_NurEigeneMagic` fest auf die eigenen Magics (Magic bis Magic+Slots-1),
     vom Nutzer ausdruecklich bestaetigt.
78. DROPDOWNS STATT ZAHLENCODES (Wunsch des Nutzers: ueberall, wo man 0/1/2 als CODE
    eintraegt, ein nummeriertes Dropdown mit Erklaerung). Vollstaendiger Scan aller
    extern int/double in V.33 - echte Codes sind 20 Eingaben:
    - `ATR_Schicht` 0/1 und `SL_TF_Kerze_Idx` 0/1 -> ENUM_KERZE_SCHICHT
      (0-laufende Kerze / 1-letzte geschlossene)
    - `Kerze_Anzahl` 1/2 -> ENUM_GEGENKERZE (1-naechste Gegenkerze / 2-die davor / 3-...)
    - `MA01_Background` bis `MA10_Background` -1/0/1 -> ENUM_MA_EBENE
      (1-wie der gemeinsame Schalter / 2-vor den Kerzen / 3-hinter den Kerzen).
      Werte intern -1/0/1 lassen, dann bleibt MA_BackgroundFor() mit v<0 unveraendert.
    - Linienwahl 1-10: `Sig_FastLine`, `Sig_SlowLine`, `Sig_TrendLine`, `Sig_Body_Line`,
      `Sig2_Line`, `Sig_SlopeLine`, `Sig_FilterLine` -> ENUM_MA_LINIE (1-Linie 1 ... 10-Linie 10)
    BLEIBEN ZAHLEN, weil die Zahl selbst der Wert ist (Menge, Pips, Prozent, Sekunden,
    Pixel), "0 = aus/Vorgabe" ist dort nur ein Sonderwert: Slots_Anzahl,
    Auto_WarteKerzen, Pivot_Durchbrueche, Max_Stufensprung, Kommentar_AssetZeichen,
    Leiter_Dezimalen, Ebene_*, MA*_LabelShiftBars, KA_*/KB_* Breiten und Hoehen, alle
    Pips-, Prozent- und Sekundenwerte. Grenzfall Pivot_Durchbrueche (1 = der erste zaehlt,
    2 = nach einem Fehlausbruch) - auf Wunsch ebenfalls Dropdown.
78a. `Pivot_Durchbrueche` wird ebenfalls Dropdown (Nutzer: "wenn man 1 oder 2 eintragen
     kann, Dropdown"). Der Code zaehlt beliebig viele (DurchbruchReif/SchlussReif mit
     n >= 1), also 1-der erste zaehlt / 2-nach einem Fehlausbruch / 3-nach zwei / 4 / 5.
     Werte bleiben 1..5, der Code bleibt unveraendert.
79. FEHLER: SL-SCHUTZ REAGIERT NUR BEI TICKS. Beobachtet bei BTC: SL von Hand verschoben,
    30 s kein Tick, erst mit dem naechsten Tick zog der EA den SL zurueck.
    Ursache belegt: EventSetTimer(1) laeuft, OnTimer() macht aber nur Herzschlag, Grafik
    und Panel. SchutzPruefe() steht in TickSlot(), und TickSlot() ruft nur OnTick() auf.
    Der Manager V.241 ruft RunManagementCycle() in OnTick UND OnTimer auf - darum reagiert
    er ohne Ticks.
    Fix: `Schutz_ImTimer` (ab Werk an). OnTimer laeuft jede Sekunde ueber alle Leitern:
    SlotWechsel, SammleOffene, UebernimmNeue, SchutzPruefe, OvershootSchutz (die Gnadenfrist
    ist zeitgesteuert). KEINE Einstiege, Buchungen oder Automatik im Timer - die brauchen
    einen frischen Kurs, und ohne Tick hat sich der Kurs ja nicht bewegt.
80. Timer robust wie im Manager: EventSetTimer beim Start mehrmals versuchen (beim
    Terminalstart schlaegt der erste Versuch oft fehl), Ergebnis ins Journal, und solange
    er nicht laeuft, bei jedem Tick erneut versuchen (TimerNudge). Bisher wurde das Ergebnis
    von EventSetTimer(1) gar nicht geprueft.

## V.34 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14062 Zeilen)

**Datei:** `-WealthWarriors-EA-V.34-15.09.2026-.mq4`. Umgesetzt: 75-80 wie oben beschrieben,
dazu die Punkte aus dem Test von V.33:

81. FEHLER aus V.32: Namenskollision ORDL. Paar() haengt an Zeilennamen "L" und "V" an -
    die Zeile "-Order-Art:" hiess ORD, ihre Beschriftung also ORDL, genau wie der Knopf L.
    Beide stritten sich um EIN Objekt: die Beschriftung fehlte (Foto: "1-MARKET" ohne
    Label unter "-Einstieg:"), der Knopf L war nur ein Text. Zeile heisst jetzt OART.
    Dazu Typschutz in Lab() und Btn(): liegt unter dem Namen ein Objekt anderer Art, wird
    es ersetzt. Ein Scan aller Label- und Knopfnamen findet keine weitere Kollision.
82. Ueberschriften in den Trennlinien in eigener Farbe `Farbe_Ueberschrift` (ab Werk weiss).
    Die Linie besteht jetzt aus drei Labels: "---- " und die Striche in Farbe_Trenner,
    der Name dazwischen in Farbe_Ueberschrift.
83. Trennlinien reichen bis 4 px vor den Schalter. Ursache der Luecke: Dashboard_ZeichenB
    fest 7 px, die Schrift ist aber schmaler (Foto: 82 Striche auf ~534 px = ~6.5 px) -
    die Linien endeten rund 50 px zu frueh. Jetzt gemessen mit TextSetFont/TextGetSize
    (negative Groesse = Zehntelpunkte, haengt wie das Label an der Windows-Skalierung).
    `Dashboard_ZeichenB` 0 = messen, `Dashboard_ZeichenKorr` Prozent zum Feinabgleich.
84. Zweite Spalte rueckt heran (`Dashboard_Spalte2Auto`, `Dashboard_SpaltenLuecke` 35 px,
    vorher rund 105 px). Gemessen wird der breiteste SICHTBARE Wert links in Zeilen MIT
    zweiter Spalte. Waechst die Spalte, wird sofort neu gezeichnet (keine Ueberlappung);
    schrumpfen darf sie nur beim Neuaufbau, sonst huepfte sie mit jedem Cent. Mehrere
    Leitern mit langen Zeilen schieben sie also automatisch nach rechts.
    Folge: der freie Platz wandert an den rechten Rand. Schmaler als ~590 px geht das
    Panel nicht, sonst passen "10:107.86/215.72" nicht mehr in die Stufenknoepfe.
85. Verwaltung wie im Manager: OnTick -> TimerNachfassen + VerwaltungsTakt, OnTimer ->
    VerwaltungsTakt + MarkerTakt + Zeichnen. VerwaltungsTakt ist der fruehere OnTick-Rumpf.
    Ehrlich festgehalten: in V.30 wurde die Schutzlogik des Managers uebernommen, aber
    NICHT sein Antrieb (RunManagementCycle in OnTick UND OnTimer) - sie wurde an den
    vorhandenen Tick-Zyklus gehaengt. Das fiel erst beim BTC-Test ohne Ticks auf.
86. Marker-Takt nach GetTickCount statt TimeCurrent: die Serverzeit steht, solange keine
    Ticks kommen - der 3-Sekunden-Takt waere sonst mit eingefroren (auch beim Manager so).
87. `Marker_Unbekannte_Lassen` gestrichen: Pfeile, deren Ticket der EA nicht findet,
    bleiben IMMER liegen. Sonst liesse sich nicht garantieren, dass nur die eigene Magic
    angefasst wird.
88. `Pivot_Durchbrueche` als Dropdown 1 bis 10 (der Code zaehlt beliebig viele).

Beobachtet, NICHT geaendert: Im Foto steht die Leiter auf Stufe 8 mit -228.21-$ Defizit,
die Statistik aber auf 0 Trades. Die Statistik wird bei einem neuen Speicherformat neu
begonnen, der Leiterstand bleibt (WW_STATEVER). Stammen die Verluste aus alten Tests,
vor echtem Handel RESET ALL - sonst riskiert der naechste BUY 150.76-$ auf Stufe 8.
Ebenfalls unklar: "-EA-Start: 2026.07.01 00:00" - der Wert wird einmal gespeichert und
nie neu gesetzt; woher Juli kommt, laesst sich aus dem Code nicht ablesen.

## V.35 — geplant, noch nicht gebaut (wartet auf "bau")

89. EA-START ZEIGT 01.07.2026 00:00 (V.33/V.34), V.31 zeigt richtig 14.09. Code-Befund:
    g_eaStart wird nur an zwei Stellen gesetzt - beim Start, WENN noch 0 (TimeCurrent),
    und bei neuem Speicherformat auf 0. Sonst kommt er aus der Global Variable
    WW_<Magic>_<Symbol>_EASTART. RESET ALL setzt ihn NICHT zurueck. Der Schluessel
    unterscheidet nicht zwischen Strategietester und Live-Chart (kein IsTesting im
    Zustand). Genau 00:00 am Monatsersten sieht nach einem Tester-Startdatum aus - Frage
    an den Nutzer, ob V.32-V.34 im Tester ab 01.07.2026 liefen.
    Vorschlag: (a) im Tester eigener Schluessel "WWT_", damit ein Backtest NIE den
    Live-Stand (auch Stufe und Defizit) beschreibt; (b) RESET ALL setzt EA-Start auf
    jetzt; (c) sofort ohne neue Version: EA vom Chart nehmen, F3 (Globale Variablen),
    WW_<Magic>_<Symbol>_EASTART loeschen.
90. Trennlinien: rechts derselbe Abstand zum Schalter wie links zum Panelrand, also
    RandI() (7 px) statt fest 4 px.
91. Feinabgleich in PIXELN statt Prozent: `Dashboard_ZeichenKorr` (Prozent) ersetzen durch
    `Dashboard_LinieEndeKorr` (px, + laenger / - kuerzer). Ehrlicher Hinweis: die Linie
    besteht aus Strichzeichen, sie kann nur in Schritten von einer Strichbreite (~6.5 px)
    wachsen. `Dashboard_ZeichenB` als Kommazahl (z.B. 6.5) statt ganzer Pixel.
92. Abgleich mit dem Manager (auf Nachfrage, belegt):
    Verwaltung: gleiches Prinzip (OnTick UND OnTimer), aber Manager CheckIntervalSec = 3,
    V.34 jede Sekunde. Aufraeumen: Pruefabstand 3 s, nur neuester Strich, Standzeit 0,
    nur dieses Symbol = wie Manager. ABWEICHUNGEN: Modus Manager 1-nur "modified"-Striche
    / V.34 3-alles; nur eigene Magic Manager aus / V.34 fest an; unbekannte Tickets Manager
    wegraeumen / V.34 liegen lassen. Alle drei auf Wunsch des Nutzers bzw. wegen seines
    Fotos ("stop loss at" enthaelt kein "modified").
93. PREISLEVEL-BESCHRIFTUNG (Foto: "-Yesterday-Low-" unter der gestrichelten Linie, Kasten
    darum gewuenscht). Befund: OBJ_TEXT ohne Anker -> MT4-Vorgabe ANCHOR_LEFT_UPPER, der
    Text haengt UNTER dem Preis. Vorschlag: ANCHOR_LEFT (mittig auf der Linie). Kasten:
    OBJ_TEXT kann keinen Hintergrund, darum OBJ_EDIT (nur lesen) in Bildschirm-Pixeln,
    per ChartTimePriceToXY auf die Linie gerechnet (wird im OsMA-Feld schon benutzt),
    senkrecht mittig, nachgefuehrt im Timer und bei CHARTEVENT_CHART_CHANGE (Zoomen,
    Scrollen). Eingaben: Lvl_Kasten an/aus, Hintergrund, Rahmen (clrNONE = Linienfarbe),
    Innenabstand. Text in Linienfarbe. Ausserhalb des sichtbaren Bereichs ausblenden.
94. ZUSAMMENFASSUNG ALLER LEITERN (Nutzer: L1 Ergebnis +7, L2 +500, L3 -600 - will sie
    zusammen sehen). Befund: "-Gesamt:" und "-Sitzung:" zaehlen schon ALLE Leitern
    (g_gesamtPL/g_sitzPL sind kontoweit, nicht je Slot). Je Leiter gesichert sind
    letztIst, zyklusPL, defizit, zyklusLetzt, zyklenSumme, kapLeiter. Vorschlag: Block
    "ALL LADDERS" unter LAST TRADE, nur bei mehr als einer Leiter: letzte Trades
    zusammen, Schwebend zusammen, laufende Durchgaenge zusammen, Defizit zusammen,
    beendete Durchgaenge zusammen, dazu je Leiter eine Zeile mit letztem Ergebnis.

## V.35 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14254 Zeilen)

**Datei:** `-WealthWarriors-EA-V.35-15.09.2026-.mq4`. Umgesetzt: 89-94, mit diesen
Festlegungen aus der Rueckfrage des Nutzers:

95. EA-START 01.07.: Nutzer bestaetigt einen Backtest mit V.31 - passt zum Befund.
    Global Variables haben im Tester jetzt den Vorsatz "WWBT_" (Leiterstand UND
    Ticket-Werte), live weiter "WW_". Der Vorsatz WW_PRE der Panel-Objekte ist
    unveraendert. RESET ALL setzt EA-Start auf jetzt.
96. Pruefabstaende getrennt benannt: Verwaltung im Timer `Verwaltung_TimerSek` = 1
    (Manager: 3), Handelspfeile aufraeumen `Marker_PruefSek` = 3 (wie Manager). Das
    Dashboard frischt unabhaengig davon jede Sekunde auf.
97. Teil-Schluss und Magic (Frage des Nutzers): MT4 legt fuer den Rest ein NEUES Ticket
    an, mit derselben Magic und dem Kommentar "from #<alte Nummer>". UebernimmNeue()
    liest das und uebernimmt Stufe, Soll und die gemerkten SL/TP. Die Pfeile des alten
    Tickets gehoeren zu einer geschlossenen Order und werden weggeraeumt.
98. Manager-Marker (Frage des Nutzers, NICHT geaendert - der Nutzer will den Manager
    getrennt ueberarbeiten): Standard MRKN_MODIFIED raeumt nur Striche mit "modified"
    im Namen - also weder Eroeffnungspfeil noch den "stop loss at"-Strich der
    Eroeffnung noch den Schliesspfeil. Marker_OnlyOwnMagic ist dort aus und wirkt nur
    mit MagicFilter > 0, Marker_KeepUnknown aus (unbekannte Tickets werden weggeraeumt).
99. Trennlinien: rechts RandI() Abstand zum Schalter wie links zum Rand.
    `Dashboard_ZeichenB` jetzt Kommazahl, `Dashboard_ZeichenKorr` (Prozent) ersetzt durch
    `Dashboard_LinieEndeKorr` (Pixel, waechst in ganzen Strichen).
100. Beschriftungen schieben ihre Werte nach: die laengste sichtbare Beschriftung + 8 px
     bestimmt den Abstand zum Wert (links und rechts), nie kleiner als Dashboard_WertX
     bzw. Dashboard_Wert2Abstand. Noetig fuer "-Durchgang-zus.:" und "|-Schwebend-zus.:"
     - kuerzen ist ausgeschlossen. Bis zu zwei Nachlaeufe je Zeichnen.
101. Preislevel-Kasten wie in 93, Groesse einstellbar (`Lvl_Kasten_Breite`,
     `Lvl_Kasten_Hoehe`, 0 = passend), Hintergrund ab Werk die Chartfarbe. Ohne Kasten
     steht der Text mit ANCHOR_LEFT ebenfalls mittig auf der Linie.
102. Block 11 ALL LADDERS (WW_BLOECKE 12, `Block_Alle_Zu`), Beschriftungen mit Bindestrich
     auf Wunsch: -Leiter-1:, -Letzte-zus.:, -Schwebend-zus.:, -Durchgang-zus.:,
     -Defizit-zus.:, -Zyklen-zus.:. Zeilennamen LZS/LZF/LZA-LZE, Scan: keine Doppelung.

## V.36 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14428 Zeilen)

**Datei:** `-WealthWarriors-EA-V.36-15.09.2026-.mq4`.

103. SCHRIFTGROESSEN (Frage des Nutzers, belegt): Knoepfe unten (BUY ... Leiter 1/3, auch
     M/L/K) = Dashboard_Groesse 8; Stufen-Knoepfe = Dashboard_StufenGroesse 8; Leiter-Knoepfe
     bis V.35 ebenfalls Dashboard_StufenGroesse 8. Wirken sie kleiner, stehen in den
     EA-Eingaben vermutlich noch alte Werte (7 bis V.31).
     Neu: `Dashboard_LeiterGroesse` 0 = wie die Knoepfe unten.
104. Leiter-Knoepfe mit Richtung: L3-S1-SHORT (bzw. LONG, BUY/SELL nach Text_Richtung),
     nur solange eine Position offen ist. Farben unveraendert (gruen offen, rot Defizit,
     grau frei). Passt die LAENGSTE moegliche Beschriftung (L<Leitern>-S<Stufen>-SHORT)
     nicht in eine Reihe, gehen die Knoepfe in mehrere Reihen - BlockHoehe rechnet mit
     LeiterReihen(). Gemessen einmal je Zeichnen (m_leiterPro), weil BlockHoehe bei
     jeder Zeile unter dem Knopfblock gebraucht wird.
105. RUECKFRAGEN AUSGERICHTET: Windows zeigt sie in Segoe UI 9 (proportional), darum
     standen die mit Leerzeichen aufgefuellten Werte schief. FrageAusrichten() misst jede
     Beschriftung ("Label:" vor zwei Leerzeichen) in der Fensterschrift und fuellt je
     Absatz (bis zur Leerzeile) mit Leerzeichen und Haarspatien (U+200A) auf dieselbe
     Breite auf. Greift in Rueckfrage(), im Drei-Knopf-Fenster Markt/Limit und in der
     EMA-Frage. "Limit-Kurs:" bekam das zweite Leerzeichen. Die Fensterbreite legt
     Windows selbst fest (laengste Zeile) - aus MQL4 nicht einstellbar.
     Eingaben: Frage_Ausrichten, Frage_Schrift "Segoe UI", Frage_SchriftGroesse 9.
106. Prozent in Klammern: -Max.-DD: -604.16-$-(-2.05-%), -Akt.-DD: gleich, -Gesamt: und
     -Sitzung: neu MIT Prozent. Basis fuer Gesamt/Sitzung = DDNenner(), dieselbe wie beim
     Drawdown - der gleiche Betrag zeigt dieselbe Prozentzahl (Nutzer verglich 354.49 =
     1.20 % bei Akt.-DD mit Gesamt).
107. |-Zyklen: "Heute 0 / ges. 7" - Heute gross, ges. klein (so gewuenscht).

## V.37 — geplant, noch nicht gebaut (wartet auf "bau")

108. Foto des Nutzers "Verkauf bestaetigen" stammt aus V.31 (Risiko ohne Vorzeichen/Einheit,
     "SELL LIMIT 2000 Pips", Drei-Knopf-Fenster, keine Richtung bei "Zuletzt gespielt").
     Es zeigt genau den Versatz, den V.36 behebt. Nachgerechnet und stimmig: Stufe 3
     Risiko 580.09 -> Stufe 1 = 257.82, Win Profit 515.64; Defizit 585.58 + 515.64 = 1101.22
     = "Ziel mit Puffer". Stufe 2 braechte 773.46 (zu wenig), Stufe 3 bringt 1160.18 - darum
     bleibt die Leiter nach dem Verlust auf Stufe 3 (Stufen-Folge 1-Defizit). Lots 6.75 x
     85.88 $ SL-Abstand = 579.7 $ = Risiko.
     Der letzte Verlust -179.75 ist nur rund 31 % des Plans 580.09 - vermutlich vorzeitig
     geschlossen; sichtbar als Abweichung unter LAST TRADE.
109. Luecke in der V.36-Ausrichtung: Zeilen ohne Doppelpunkt wie "JA        = sofort zum
     Markt" / "NEIN       = ..." / "ABBRECHEN  = nichts" werden nicht ausgerichtet. Sie
     erscheinen nur, wenn Order_Knoepfe_Zeigen AUS ist. Vorschlag: FrageLabelEnde() erkennt
     zusaetzlich "Wort  = " (zwei Leerzeichen vor dem Gleichheitszeichen).
110. Statistik: Gleichheitszeichen zwischen Betrag und Prozent statt Bindestrich:
     -Max.-DD: -604.16-$=(-2.05-%), ebenso -Akt.-DD:, -Gesamt: und -Sitzung:
     (z.B. +147.60-$=(+0.50-%)). Offene Frage an den Nutzer: dieselbe Schreibweise auch bei
     den anderen Betrag-mit-Prozent-Zeilen (-Win Profit:, -Stand jetzt:, -Ziel:, -Heute:)?
111. Leiter-Knoepfe mit Rahmen-Strichen: -L3-S1-SHORT- bzw. -L3-S1-LONG-, ohne offene
     Position -L3-S1-. LeiterMuster() misst dann -L10-S10-SHORT-.
112. "=" UEBERALL, wo ein Betrag mit Prozent oder eine Zahl mit Prozent steht (Nutzer: "bitte
     ueberall"): -Win Profit:, -Ziel:, -Stand jetzt:, -Heute:, die Kapital-Stopp-Zeile,
     -Max.-DD:, -Akt.-DD:, -Gesamt:, -Sitzung:, -Events Won:, -Events Lost:.
     Beispiel: -Stand jetzt: 771.79-$=(-22.82-%).
113. VWAP-SIGNALE (Fotos des Nutzers, rot = Vorwarnung, gruen = Einstieg, von Hand gezeichnet).
     Machbar: CIndikator rechnet den VWAP je Kerze in m_vwap[], Indi.VWAPWert(shift) ist
     oeffentlich - Signale beruhen damit genau auf der gezeichneten Linie und werden nur
     auf ABGESCHLOSSENEN Kerzen bewertet (wandern nicht). Alarme wie Sig_Fire.
     Regelvorschlag LONG (Kurs lag ueber dem VWAP), SHORT gespiegelt:
     - VORWARNUNG: erste abgeschlossene Kerze, deren Tief den VWAP beruehrt oder durchsticht,
       nachdem die Kerzen davor ueber ihm geschlossen haben (VWS_TrendKerzen).
     - EINSTIEG: erste Kerze, die danach wieder UEBER dem VWAP schliesst - hoechstens
       VWS_MaxKerzen nach der Vorwarnung, sonst verfaellt das Setup. Dieselbe Kerze zaehlt
       (Hammer mit Docht durch den VWAP und Koerper darueber = Einstieg auf dieser Kerze,
       wie vom Nutzer fuer Pfeil 2 gewuenscht). Beispiel 1 (rote Kerze schliesst darunter,
       naechste gruene Engulfing schliesst darueber) ist damit ebenfalls abgedeckt.
     - Massstab "Schluss ueber VWAP" ab Werk; wahlweise "ganzer Koerper ueber VWAP" (wuerde
       Beispiel 1 ablehnen, weil die Engulfing unter dem VWAP eroeffnet).
     - Sperre nach dem VWAP-Neustart (erste Kerzen liegen zwangslaeufig auf dem VWAP).
     - Wahlweise Vorwarnung schon bei Annaeherung (Abstand in ATR), ab Werk aus.
     Offene Fragen an den Nutzer: Hammer-Fall nur Einstiegspfeil oder beide? Short-Seite
     gespiegelt mit dazu? Nur Anzeige + Alarm, oder spaeter auch als Einstieg der Automatik?

## V.37 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14700 Zeilen)

**Datei:** `-WealthWarriors-EA-V.37-15.09.2026-.mq4`. Umgesetzt: 109-113 mit diesen Festlegungen:

114. VWAP-SIGNALE, Antworten des Nutzers: Hammer-Fall zeigt BEIDES (Punkt und Pfeil an
     derselben Kerze); Short gespiegelt; nur Anzeige und Alarm (Demo-Konto). Vorwarnung als
     PUNKT (Wingdings 108, gold), Einstieg als GEFUELLTER Pfeil (233 lime / 234 rot) - der
     hohle Pfeil der Fotos war nur das MT4-Menue-Symbol. Unterscheidung Beruehrung vs.
     Einstieg auf derselben Kerze ueber `VWS_DurchstichATR` (0.2): nur ein Docht, der so
     tief durch den VWAP geht und zurueck schliesst, ist selbst der Einstieg. Grund: in
     Beispiel 1 schliesst schon die BERUEHRENDE Kerze ueber dem VWAP, der Einstieg soll aber
     erst nach der roten Kerze darunter kommen. Nachgerechnet per Simulation:
     Beispiel 1 -> Punkt auf der Beruehrung, Pfeil auf der Engulfing; Beispiel 2 -> Punkt und
     Pfeil auf dem Hammer; leichte Beruehrung ohne Schluss darunter -> nur Punkt, verfaellt.
     Laeuft am Kopfknopf VW mit (der VWAP wird nur gerechnet, solange er an ist). Alarm nur
     fuer die gerade geschlossene Kerze, nicht beim ersten Lauf nach dem Start.
     IstAnker() ist privat - neuer oeffentlicher Zugang Indi.AnkerBei(shift).
115. "=" ueber `Text_ProzTrenner` an 11 Zeilen (Ziel, Stand jetzt, Stop Loss, Win Profit, Heute,
     Events Won/Lost, Max.-DD, Akt.-DD, Gesamt, Sitzung).
116. NICHT uebernommen: Minus vor "-Stand jetzt:". 771.79 ist der KAPITALSTAND der Leiter
     (1000 - 228.21), kein Ergebnis - mit Minus stuende dort ein negativer Kontostand. Der
     Verlust steht in der Prozentzahl (-22.82 %) und bei -Defizit: -228.21-$. Dem Nutzer so
     erklaert; aendern, falls er es trotzdem will.
117. Leiter-Knoepfe -L3-S1-SHORT- / -L3-S1-LONG- / -L3-S1-.

## V.38 — geplant, noch nicht gebaut (wartet auf "bau")

118. VWAP-SIGNALE, VIERTER FALL: leicht beruehrt, abgeprallt ohne Schluss darunter, dann
     schliesst die naechste Kerze wieder darueber -> Einstieg auf dieser Kerze.
     Neue Regel fuer Modus 1: auf der VORWARNKERZE selbst nur mit Docht-Durchstich (Hammer),
     ab der Kerze DANACH ist jeder erste Schluss auf der richtigen Seite der Einstieg - ein
     Schluss auf der anderen Seite ist nicht mehr noetig. Per Simulation geprueft:
     1 Beruehrung/rote darunter/Engulfing darueber -> Punkt A, Pfeil Engulfing;
     2 Hammer -> Punkt und Pfeil am Hammer; 3 beruehrt, bleibt darunter -> Punkt, verfaellt;
     4 beruehrt, prallt ab, naechste schliesst darueber -> Punkt, Pfeil auf der naechsten.
     Modus 2 (nur nach Schluss auf der anderen Seite) und 3 (jeder Schluss, auch dieselbe
     Kerze) bleiben waehlbar.
119. ALTE SIGNALE: werden schon seit V.37 gezeichnet, nur der ALARM wird fuer sie beim Start
     unterdrueckt (Missverstaendnis in meiner Beschreibung). Grenze: CIndikator rechnet den
     VWAP nur ueber Linien_Kerzen (300, im Code hoechstens 2000) und zeichnet genauso viele
     Segmente. Vorschlag: VWAP ueber max(Linien_Kerzen, VWS_ScanKerzen) RECHNEN, aber nur
     Linien_Kerzen ZEICHNEN (ZeichneVWAP und RaeumeAb auf die Zeichen-Laenge begrenzen) -
     dann reichen die Signale weiter zurueck, ohne tausende Linien-Objekte.
     `VWS_ScanKerzen` ab Werk 1000.

## V.38 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14757 Zeilen)

**Datei:** `-WealthWarriors-EA-V.38-15.09.2026-.mq4`. Umgesetzt: 118, 119 und:

120. KORREKTUR DER URSACHE aus 83/99: Die Trennlinien endeten nicht wegen einer falsch
     geschaetzten Zeichenbreite zu frueh, sondern weil MT4 den Text eines Chart-Objekts hart
     bei 63 ZEICHEN abschneidet (im Manager V.241 dokumentiert: Dashboard_MaxChars).
     Nachgemessen im Foto V.37: alle neun rechten Strichketten 359-382 px lang, 63 Zeichen
     Consolas 8 pt = 63 x 5.865 px = 369 px. Fix: StrichStrecke() setzt die Striche in
     Stuecken von hoechstens 60 Zeichen aneinander (bis 4 Stuecke). Die gemessene
     Zeichenbreite aus V.34 bleibt - sie ist fuer die Stueck-Positionen noetig.
121. Statuszeile ebenfalls von der Grenze betroffen ("Leiter 3, Stufe 2-(SHORT-BTCUSD-
     geschlossen -3.00-$)->weiter mit Stufe 3" = 74 Zeichen): ab 60 Zeichen zweites Feld HINT2
     direkt dahinter.
122. VERSAEUMNIS aus V.32 nachgeholt: die ERSTE Bitte damals war die Richtung in "Stufe 2
     eroeffnet, 0.03 Lot" - umgesetzt wurde nur die Schliess-Meldung. Jetzt:
     "Leiter 2, Stufe 1-(LONG-BTCUSD-eroeffnet 0.03-Lot)".
123. Leiter-Knopf sofort gruen (Nutzer, getestet mit V.31): nach dem Eroeffnen blieb der Knopf
     grau, bis die naechste Verwaltungsrunde die Position erfasste (V.31: naechster Tick,
     ab V.34: bis 1 s). OeffneStufe() ruft jetzt sofort Handel.SammleOffene() und
     Waechter.UebernimmNeue() - der Knopfdruck baut danach ohnehin das Panel neu auf.
124. -Spread: "1459-P / 1618-P" (Einheit am Grenzwert fehlte).
125. -Puffer: "3-Ziel=+533.88-$" (Gleichheitszeichen, Vorzeichen).

## V.39 — Sammelliste (Nutzer testet V.38, NICHT bauen bis ausdruecklich "bau")

126. Spaltenabstand in der Mitte etwas groesser (Fotos V.33 gegen V.38, markierter Bereich):
     V.33 rund 150 px (feste Spalte 2 bei 350), V.38 rund 35 px (Dashboard_SpaltenLuecke 35).
     Gewuenscht: "etwas breiter, aber nicht so viel wie V.33". Vorschlag 70 px. Der Nutzer kann
     den Wert in V.38 selbst ueber Dashboard_SpaltenLuecke ausprobieren; der gewaehlte Wert
     wird Vorgabe in V.39.
     Nebenbefund im Foto V.38: die Trennlinien reichen jetzt bis vor die Schalter - der
     63-Zeichen-Fix aus V.38 wirkt.
126a. Klarstellung des Nutzers: Spalte 2 (Time, Currency, Leverage, Free, Magic, Spread,
     Serie, Puffer, Min-Lot ...) ein Stueck nach RECHTS, damit die Luecke in der Mitte wieder
     groesser wird - V.38 wirkt rechts zu leer. Zwischen V.38 (~35 px) und V.33 (~150 px).
     Panel-BREITE und -HOEHE bleiben unveraendert.
127. Titel "-WEALTH-WARRIORS-EA-V.xx-" in der Farbe des Managers: Color_DashboardTitle =
     clrGold (V.241, Zeile 3592). Im EA Farbe_Titel ab Werk clrWhite -> clrGold. Grund: Titel
     und Ueberschriften in den Trennlinien sind beide weiss, der Nutzer will einen Unterschied.
128. Knoepfe M / L / K bekommen eine Rueckfrage ("Order-Art auf 2-LIMIT umstellen?" mit
     Erklaerung, was BUY/SELL danach tun). Bisher bewusst ohne ("reine Umschaltung") - der
     Nutzer will sie. Neuer Schalter Frage_OrderArt, ab Werk AN.
129. Bestaetigt vom Nutzer: Trennlinien in V.38 enden genau vor den Schaltern - "perfekt".
130. Spaltenluecke ab Werk 45 px statt 70 (Nutzer). Der Abstand Beschriftung -> Wert bleibt
     fest (Dashboard_WertX 105 links, Dashboard_Wert2Abstand 105 rechts); nur die Luecke
     zwischen dem laengsten Wert links und Spalte 2 aendert sich.
131. BEOBACHTUNG DES NUTZERS (V.37): Spalte 2 wandert, wenn Bloecke auf- oder zugeklappt
     werden. Ursache: Paar() misst nur SICHTBARE Zeilen (if(m_sichtbar)) - ist nur Block 0
     offen, zaehlt nur "RoboForex Ltd", klappt ein Block mit laengeren Werten auf, rueckt die
     Spalte nach rechts. Vorschlag: alle Zeilen mitmessen, auch zugeklappte - dann steht
     Spalte 2 fest, egal was offen ist (neuer Schalter Dashboard_Spalte2AlleBloecke, ab Werk AN).
132. Titel: Farbe hat schon eine eigene Einstellung (Farbe_Titel, wird clrGold). Die GROESSE
     hat keine - fest Dashboard_Groesse + 2 an zwei Stellen (normal und eingeklappt). Neu:
     Dashboard_TitelGroesse, 0 = wie bisher Panelschrift + 2.
133. Rueckfrage L nennt den Abstand fuer DIESES Symbol und wo er steht: "Abstand fuer BTCUSD:
     1000 Pips (= 10.00 im Kurs). Einstellbar unter 02d. LIMIT ORDER VIA BUY/SELL:
     Limit_Abstand_BTC (1000), Limit_Abstand_Gold (100), Limit_AbstandPips (20 fuer alle
     anderen)". Rueckfrage K nennt Zeiteinheit/Restzeit und "09c. ORDER-ART UEBER KNOEPFE:
     Kerzen_Open_TF". Rueckfrage M: sofort zum Kurs.

## V.39 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14858 Zeilen)

**Datei:** `-WealthWarriors-EA-V.39-15.09.2026-.mq4`. Umgesetzt: 126-133, mit diesen Festlegungen:

134. Spalte 2 als Dropdown `Dashboard_Spalte2Modus` (ersetzt Dashboard_Spalte2Auto):
     1-immer an derselben Stelle, gemessen ueber ALLE Bloecke auch zugeklappte (Standard) /
     2-passt sich an die aufgeklappten Bloecke an (Verhalten bis V.38) / 3-feste Pixel
     Dashboard_Spalte2X/Wert2X. `Dashboard_SpaltenLuecke` ab Werk 45 und in Modus 1 und 2
     frei einstellbar. Abstaende Beschriftung -> Wert bleiben fest.
135. Titel: `Farbe_Titel` clrGold (wie Manager). `Dashboard_TitelGroesse` als NORMALES
     ZAHLENFELD, ab Werk 10 (= bisher Panelschrift + 2). Ein Dropdown war zuerst gebaut, der
     Nutzer fand es verwirrend ("1-8" hiess Eintrag 1 = 8 pt) und will ein Eingabefeld wie in
     seinen anderen EAs. Manager V.241: Size_DashboardTitle 13.
136. Rueckfrage bei M / L / K (`Frage_OrderArt`, an): Text je Order-Art mit Erklaerung.
     L: "Abstand fuer BTCUSD:  1000-Pips (=10.00-$ im Kurs)" plus die drei Einstellungen
     unter 02d; K: Zeiteinheit, Restzeit, Einstellungen unter 09c; M: sofort zum Kurs,
     Spread-Vormerkung. Eigener Text je Knopf ueber Text_Frage_M / _L / _K ("|" = neue Zeile,
     leer = EA-Text). Nur fuer diese drei Fenster - nicht fuer alle Rueckfragen.
     Ist die Order-Art schon gewaehlt, kommt keine Frage.
137. Kopfknopf A (Nutzer, waehrend des Baus): Handelsmodus MANUELL/AUTOMATIK rechts neben
     ON, gruen = Automatik. Gleicher Ablauf und gleiche Rueckfrage (Frage_Modus) wie der
     Knopf MAN/AUTO unten - beide rufen jetzt ModusUmschalten(). Kopfleiste hat 10 Knoepfe;
     A steht in den Feldern auf Platz 9, gezeichnet ueber folgeK direkt hinter ON.
     Eingaben Kopf_Zeige_AUTO, KB_AUTO_B/H/An/Aus/Txt/Rah.

## V.40 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 14887 Zeilen)

**Datei:** `-WealthWarriors-EA-V.40-15.09.2026-.mq4`.

138. Knoepfe M / L / K: ist die gedrueckte Order-Art SCHON eingestellt, kommt jetzt ein
     Hinweisfenster (OK) "Order-Art 2-LIMIT ist bereits eingestellt." mit denselben Angaben wie
     die Rueckfrage beim Umstellen (bei L Abstand in Pips und im Kurs, Einstellungen unter
     02d). Schalter `Hinweis_OrderArtAktiv`, ab Werk AN. Umbau: OrderArtErklaerung() liefert
     den gemeinsamen Text, OrderArtFrage() und OrderArtBereits() setzen nur die erste Zeile
     davor. Im Tester kein Fenster.
139. Fragen des Nutzers, beantwortet (ohne Code): alle Kopfknoepfe einzeln ausblendbar
     (Kopf_Zeige_ON/AUTO/EMA/VW/SIG/LV/RR/X/S/MIN, dazu Kopf_Zeigen fuer die ganze Leiste);
     unten ausblendbar sind M/L/K (Order_Knoepfe_Zeigen, Order_Knopf_K_Zeigen), die Leiter-Knoepfe
     und der Umschalter - BUY, SELL, MAN, PAUSE, CLOSE, RESET, RESET ALL und "-> N" NICHT
     (nur Groesse und Farbe ueber KA_*). Kerzen_Open_TF waehlt die Zeiteinheit unabhaengig vom
     Chart (z.B. M15-Chart, Einstieg zum naechsten M1-Open).

## V.41 — 15.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 15097 Zeilen)

**Datei:** `-WealthWarriors-EA-V.41-15.09.2026-.mq4`.

140. Dashboard RISK: "-SL:" = `1-1.00xATR=2500.0-P=(25.00-$)` - die Klammer ist der Weg im
     Kurs in der Kurswaehrung, NICHT das Geld der Stufe (das steht bei "-Risiko:"). "-TP:" =
     `5000.0-P=(50.00-$)=(R:R-1:2)`, bei TP-Quelle 2 `=(2.00xSL)`, bei 3 `=(2.00xATR)`, TP aus
     = "aus". "-R:R:" = `1:2=(200-%)`. "-TP-Quelle:" = `1-aus=R:R`. "-Faktor:" heisst
     "-Stufen-Faktor:" (auch im Info-Fenster).
141. LADDER: "-Durchgang:" = `2-(0-Stufen durch)`; "-zuletzt:" = `L1-S1-GEWONNEN-(+20.00-$)`,
     L immer mit dabei, auch bei einer Leiter.
142. Kopfzeile "-Magic:" bei mehreren Leitern `232351-(L-1=232351-232353)`. In V.40 ragte
     "(Leiter 1, alle 232351-232353)" ueber den Rahmen (Foto).
143. Einklapp-Knoepfe: STAGES immer blau; CONTROLS immer blau, bei Pause rot - auf- wie
     zugeklappt. Bis V.40 nur zugeklappt (blau/rot gibt es seit V.30). Die Text-Bloecke
     bleiben wie bisher. Farbe weiter ueber Farbe_BlockKnopfZu.
144. `Dashboard_UeberschriftGroesse` (0 = Panelschrift) fuer SETTINGS, RISK, LADDER ...
     Groessere Schrift rueckt um (Groesse - Panelschrift) x 0.67 px hoeher; die Striche
     dahinter werden mit der neuen Groesse gemessen.
145. Profit-Waechter `Waechter_AufschlagPct`, ab Werk 30: Modus 1 bis 3 loesen erst aus, wenn
     schwebend >= Ziel x (1 + 30 %). Gesichert wird nur das Ziel (Anteil Ziel/schwebend), der
     Rest laeuft als Freilaeufer. Beispiel: Ziel 10 -> ab 13.00 werden 10 gesichert, 3 laufen.
     Liegt der TP genau auf dem Ziel (1:2 mit Ausgleich), schliesst vorher der TP - der
     Waechter greift dann nur bei weiter entferntem TP (TP-Quelle 2/3 oder von Hand) oder wenn
     die Stufe mehr bringt als noetig. TPModus bleibt 2, PufferArt 3 (Nutzer: so lassen).
146. `Waechter_OhneDefizit`, ab Werk aus: Modus 1 bis 3 greifen auch ohne Verlust im
     Durchgang. Ziel = Zielgewinn der Leiter (Puffer-Art 1: PufferWert), ausgeloest ab Ziel +
     Aufschlag. Der Rest wird dann auch ohne vorherigen Verlust Freilaeufer und der Durchgang
     endet, sobald g_zyklusPL > 0.
147. `SL_ATR_Folge` (1 = bleibt, ab Werk | 2 = folgt dem laufenden ATR, am Einstieg verankert,
     wie Manager Modus 2) mit `SL_ATR_Aufweiten` (ab Werk true). Enger immer; weiter nur,
     solange der SL auf der Verlustseite steht (vor Break-Even) und ihn seit dem letzten
     eigenen Setzen niemand verschoben hat (GV-Feld "SAF"). Schwelle 1 % der SL-Strecke,
     nach Fehlschlag 60 s Pause ("SAFF"). Der neue SL wird als SLP gemerkt, der SL-Schutz haelt
     ihn. Nur SL-Quelle 1. Laeuft in TickSlot direkt nach SchutzPruefe.
148. `ATR_Glaettung` 1 Wilder (iATR) / 2 SMA / 3 EMA, gerechnet wie ATR_Compute im Manager -
     aber ab der Kerze aus ATR_Schicht (Manager: immer ab der letzten geschlossenen).
149. Werkseinstellungen nach der Set-Datei `-WW-v31-15092026-.set`: Kapital_Quelle 1
     (Kontostand 100 %), Slots_Anzahl 3 (Set hatte 4, Nutzer will 3), Slots_KapitalTeilen an,
     Schutz_KapitalStop_An aus, Schutz_TagesVerlust_An aus (20 % / 10 % bleiben eingetragen),
     Tagesziel 5 %. Nicht uebernommen (Nutzer): Magic 232351322, HandelsModus 2,
     Auto_Richtung 2, Auto_MaxLeitern 2. Sonst entsprach die Set-Datei den Werkseinstellungen.
150. Befund Teilschluesse am 15.09. abends: V.31 mit Magic 232351322, Waechter Modus 2 /
     Puffer 3 (Journal "[WW] Waechter Modus 2: Teil-Schluss ..."), nicht V.40. Break-Even und
     Trailing gibt es im EA nicht.
151. Manager V.241 zum Vergleich: ATR immer ab der letzten geschlossenen Kerze (iATR shift 1),
     Asset1_ATRSL_Mode ab Werk 2 (SL folgt dem ATR, am Einstieg), AllowWiden true, aber nur
     auf der Verlustseite. StopGesamtWert / StopTagWert wirken nur bei ZyklusEnde 4 bzw. 5
     (Pause bei Gesamt- bzw. Tagesprofit).
152. Vorgemerkt fuer V.42: Break-Even, Trailing und Teilprofite aus V.241; Kopfknoepfe SL und
     TP zum Freigeben und Fixieren, zuerst fuer alle Leitern.

## V.42 — 16.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 15260 Zeilen)

**Datei:** `-WealthWarriors-EA-V.42-16.09.2026-.mq4`.

153. Einstellungen durchgehend 1 bis 89 nummeriert, ohne Buchstaben, nach Thema sortiert in der
     Reihenfolge des Managers V.241. Gemeinsame Abschnitte tragen die Manager-Nummer in Klammern,
     z.B. "39. KURSMARKEN: TAG / WOCHE / MONAT (Manager 32)"; WW-eigene haben keine Klammer.
     Namen deutsch wie im Manager. Die Variablennamen blieben, alte Set-Dateien laden weiter.
     Gleiche Nummern wie im Manager gingen nicht: der Manager belegt 1-336 (3 Assets, Martingale,
     News), der WW-EA hat 89 Abschnitte, davon 25 nur im WW-EA. Die leere Zwischenueberschrift
     "13k. CHART GRAPHICS" entfaellt.
154. Fehler seit V.32/V.34: die Ueberschriften ORDER-ART, HANDELSPFEILE und TIMER waren direkt
     unter "07c. ORDER QUEUE" eingefuegt worden - 07c stand leer, Warte_Spread_An und
     Warte_Spread_Sek hingen am Ende von TIMER. Jetzt unter "15. WARTESCHLANGE".
     Verweise in den Rueckfragen: 02d -> 6., 09c -> 7.; Kommentar 13i -> 73.
155. Dashboard_Breite ab Werk 655 (Nutzer). Neu `Dashboard_BreiteAuto` (ab Werk an): Paar() misst
     das rechte Ende jedes Wertes (m_maxRechts); liegt es samt Innenrand ueber der Breite, waechst
     g_breiteAuto, Kopfleiste und Panel werden neu gesetzt. Waechst nur im Lauf, schrumpft beim
     Neuaufbau. Aus = Dashboard_Breite fest. Alle Stellen mit Dashboard_Breite im Code nutzen jetzt
     PanelBreite() (10 Stellen, auch der Abstand des OsMA-Feldes). Dashboard_AutoHoehe gab es
     schon (ab Werk an, aus = Dashboard_Hoehe 730).
156. "-Spread-Tag:" als eigene Zeile unter "Handel | Spread": min / max / avg des Tages wie
     TrackSpreads im Manager (jede Verwaltungsrunde eine Messung, Neubeginn bei neuem Serverdatum,
     GlobalVariables WW_SPT_<Symbol>_TAG/MIN/MAX/SUM/ANZ, im Tester WWBT_). Zeile ohne zweite
     Spalte, schiebt Spalte 2 nicht. Schalter `Dashboard_SpreadTag_Zeigen` unter 82 (Manager 299).
157. Fehler Knopf K: "BUY wartet auf das naechste M5-Open (noch 4:34)" zaehlte nicht herunter.
     Zwei Ursachen: der Text wurde nur beim Klick gebildet, und KerzenRestSek rechnete mit
     TimeCurrent(), das zwischen Ticks stillsteht. Jetzt ServerJetzt() (letzte Tickzeit + PC-Uhr
     seit dem Tick) und KerzeWarteHinweis() bei jedem Zeichnen.
158. R-Level an der eigenen Position: MRL_Width ab Werk 3. Neu `MRL_Stufen` (an): die Stufen aus
     27. (Schalter/Farben RRL_L_*/RRL_C_*) und 84. (Werte RRL_V_*, z.B. -2.3) werden auch an der
     eigenen Position gezeichnet - bis V.41 wirkten sie nur an den Signalpfeilen (RRL_Active, ab
     Werk aus), darum erschien -1.5 R nicht. Doppelte entfallen (TP-Linie, 1R/3R, -1R auf dem SL
     bei RRL_SLIsMinus1R). Alle RRL_L_* ab Werk AUS (vorher 1, 1.5, 2, 3, 4, 5 an), damit nur
     erscheint, was eingeschaltet wird.
159. Naechste Version: BE-Stufen mit Teilprofiten, TS-Stufen, Teilprofit-Leiter, Schliessen bei
     Gewinn/Verlust aus V.241 (Manager 75-99), Kopfknoepfe SL und TP. Verlust-Ausgleich (100) und
     Martingale (101-122) vorher besprechen - ueberschneiden sich mit der Leiter.

## V.43 — 16.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 15750 Zeilen)

**Datei:** `-WealthWarriors-EA-V.43-16.09.2026-.mq4`.

160. Vier neue Kopfknoepfe, Reihenfolge ON | A | EMA | VW | SIG | L | RR | L2BE | A2BE |
     L-TP50 | A-TP50 | X | S | [-]. Felder in BaueKopf von 10 auf 14, folgeK neu, KopfHoehe
     misst alle 14. Breite je 40 px (KB_BEL_B, KB_BEA_B, KB_TPL_B, KB_TPA_B), Sichtbarkeit
     Kopf_Zeige_BEL/BEA/TPL/TPA. Sie leuchten, solange etwas offen ist.
161. `L2BE` / `A2BE`: SL auf Einstieg plus Puffer. BE_Puffer_BTC 100, BE_Puffer_Gold 10,
     BE_PufferPips 2; BE_Kosten_Mit rechnet Kommission und Swap als Kursstrecke drauf,
     BE_MitFrei nimmt Freilaeufer mit. Ein besser stehender SL bleibt; zu nah am Kurs wird
     uebersprungen und gezaehlt. Der neue SL wird als SLP und SAF gemerkt, damit SL-Schutz und
     "SL folgt ATR" ihn halten. Rueckfrage Frage_BE.
162. `L-TP50` / `A-TP50`: Teilschluss von Hand, Anteil aus Teil_Knopf_Prozent (ab Werk 50, die
     Zahl steht im Knopf), Teil_Knopf_MitFrei fuer Freilaeufer. Mindest-Lot-Regel wie beim
     Waechter (Teil_RestZuKlein). Rueckfrage Frage_TeilKnopf mit Symbol, Magic, Richtung,
     Eroeffnungszeit, Lots, davon zu, bleibt offen, schwebend, wird gebucht, Defizit davor und
     danach. Mehrfach druecken halbiert immer den REST (1.00 -> 0.50 -> 0.25 -> 0.12).
163. Nach dem Teilschluss laeuft sofort TickSlot (TeilNachlauf) und `g_teilKnopfDeckung` laesst
     den Durchgang auch OHNE vorherigen Verlust enden: Defizit gedeckt oder keines -> Rest wird
     Freilaeufer, Leiter bleibt auf Stufe 1. Bis V.42 galt das nur mit Verlust im Durchgang -
     die Leiter waere nach einem Teilgewinn auf Stufe 1 spaeter auf Stufe 2 gewandert.
164. Linienart der R-Linien: RRL_Style / RRL_LevelStyle / RRL_HalbStyle und MRL_Style /
     MRL_StufenStyle / MRL_HalbStyle (ENUM_LINE_STYLE). Halbe Stufen (0.5R, 1.5R, 2.5R ...)
     ab Werk GESTRICHELT, alles andere durchgezogen. RRL_Line und MRL_Line bekamen dafuer einen
     Stil-Parameter, die Art wird jetzt bei jedem Zeichnen gesetzt, nicht nur beim Anlegen.
     MRL_Width ab Werk 2. RRL_L_10, RRL_L_15 und RRL_L_20 wieder ab Werk AN (1R gruen,
     1.5R gruen gestrichelt, 2R weiss).
165. VWAP-Vorwarnung: ein Punkt gehoert immer zu einem Pfeil. Kommt keiner, wird er geloescht -
     nach VWS_WarnWegKerzen, ab Werk 0 = sobald das Setup verfaellt (VWS_MaxKerzen). Ein neuer
     Punkt loescht einen alten ohne Pfeil sofort. Bis V.42 blieb der Punkt fuer immer stehen,
     weil beim Verfall nur der Zustand (lWarn) zurueckgesetzt wurde. Eigene Farben
     VWS_WarnFarbeLong (gruen) und VWS_WarnFarbeShort (rot), clrNONE = VWS_WarnFarbe.
     VWS_Warn_Zeigen und VWS_Pfeil_Zeigen schalten Punkte bzw. Pfeile einzeln aus.
166. Dashboard LADDER: "-Lot-Grenze:" zeigt die erste Stufe ueber dem Broker-Maximum
     ("Stufe 10-braucht 124.00-L-max=100.00-L", rot) oder "alle unter 100.00-L".
     "-Aktiv-Kapital:" zeigt, wieviel Kapital die Leitern zusammen wirklich umsetzen koennen
     (a_N = MaxLot x Geld je Lot ueber die SL-Strecke, zurueck auf a1, mal geometrische Summe).
     Neue Eingabe `Kapital_MaxAuto` (ab Werk aus) begrenzt das Kapital selbsttaetig darauf.
     Dafuer merkt sich der EA den SL-Abstand in g_slDist - die Leiter-Klasse entsteht vor dem
     Markt-Modul und darf es nicht direkt fragen.
167. Dashboard_BreiteAuto misst jetzt auch die Kopfleiste: Titelbreite + 14 Knoepfe + Raender.
     Damit laufen die vier neuen Knoepfe nicht in den Titel. m_kopfBreite kommt aus BaueKopf.

## V.44 — 16.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 16019 Zeilen)

**Datei:** `-WealthWarriors-EA-V.44-16.09.2026-.mq4`.

168. ALL LADDERS: zwei neue Zeilen. "-Netto-zus.:" = Schwebend aller Leitern MINUS Defizit aller
     Leitern, also das Ergebnis bei "alles zu". Daneben "|-bei TP50:" = derselbe Wert, wenn nur
     Teil_Knopf_Prozent gebucht wird. Darunter "-bei BE-zus.:" = was ein Druck auf A2BE braechte
     (BeErgebnisAlle: je Position Lots x Geld ueber den BE-Puffer, ohne BE_Kosten_Mit kommen
     Kommission und Swap dazu), ebenfalls minus Defizit.
169. Farben ab Werk nach Wunsch des Nutzers: 1R gelb (RRL_C_10), 1.5R weiss (RRL_C_15, ueber
     RRL_HalbStyle gestrichelt), 2R gruen (RRL_C_20). Entry weiss, SL rot, TP-Linie gruen
     bleiben - die TP-Linie der eigenen Position liegt auf 2R (MRL_Ziel_R 2.0).
170. `Teil_RestFreigeben` (11. PROFIT-WAECHTER, ab Werk AUS): der Rest eines Teilschlusses wird
     SOFORT Freilaeufer, auch bei offenem Defizit - die Leiter kann gleich wieder oeffnen, das
     Defizit deckt die naechste Stufe. Greift beim Knopf (TeilNachlauf) und beim Teilen von Hand
     im Terminal (Uebernahme des Rest-Tickets). Aus = wie bisher: erst frei, wenn gedeckt.
171. Kopfknoepfe `L-SL` und `L-TP` (bei mehreren Leitern `L2-SL` / `L2-TP`): geben SL bzw. TP der
     ANGEZEIGTEN Leiter frei oder fixieren sie wieder. Zustand je Leiter in g_slFrei[] und
     g_tpFrei[]. Frei: SchutzPruefe laesst SL bzw. TP in Ruhe und SlAtrFolgen ueberspringt die
     Leiter. Fixieren: SchutzMerke uebernimmt den Stand aus dem Markt, beim SL auch als "SAF".
     Gelb = frei, gruen = fixiert (Sonderfarbe im Zeichenzweig). Rueckfrage Frage_SLFrei mit
     Symbol, Magic, offenen Positionen und Schwebendem. Nach einem Neustart ist alles fixiert.
172. `Kopf_Reihen` 1 bis 3 (ab Werk 1): die jetzt 16 Kopfknoepfe werden rechtsbuendig auf
     mehrere Reihen verteilt, wie im Manager V.241. Reihenfolge ueber folgeK: ON, A, EMA, VW,
     SIG, L, RR, L2BE, A2BE, L-TP, A-TP, L-SL, L-TP-frei, X, S, [-]. m_kopfBreite ist die
     breiteste Reihe (fuer Dashboard_BreiteAuto), KopfHoehe rechnet die Reihen mit. Bei mehr als
     einer Reihe rueckt der Einklapp-Schalter von Block 0 um m_kopfBreite nach links.
173. Startfenster 4 und 5 sind jetzt ein Handbuch: alle Kopfknoepfe einzeln, die neuen Zeilen
     (Spread-Tag, Lot-Grenze, Aktiv-Kapital, Netto-zus.), Break-Even und Teilschluss von Hand,
     SL/TP von Hand (SL_Hand, TP_Schutz_An und die neuen Knoepfe), SL folgt dem ATR, Kapital und
     Lot-Grenze, R-Linien mit Farben und Linienarten, VWAP-Signale, Panelbreite.
174. Compiler-Warnung "possible use of uninitialized variable 'sicht'" in BaueKopf mit
     ArrayInitialize(sicht, 0) beseitigt - dieselbe Ursache wie bei 'offen' in V.32.

## V.45 — 17.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 16212 Zeilen)

**Datei:** `-WealthWarriors-EA-V.45-17.09.2026-.mq4`.

175. FEHLER aus V.44 (Fotos des Nutzers): eingeklappt schob die Kopfleiste sich ueber den Titel,
     zu sehen war nur "-WEA". Ursache: die Auto-Breite wird in Zeichne() gerechnet, und die
     steigt bei g_minimiert sofort wieder aus; Baue() hatte g_breiteAuto vorher auf 0 gesetzt.
     Mit 16 Knoepfen (rund 580 px) plus Titel (rund 185 px) reichten die 655 px nicht.
     Jetzt misst der eingeklappte Zweig selbst: Titelbreite + m_kopfBreite + Raender, setzt
     g_breiteAuto, zieht den Hintergrund nach und baut die Kopfleiste neu.
176. ALL LADDERS mit bis zu VIER Spalten je Leiter: Ergebnis | Schwebend | Durchgang | Netto.
     Neue Methode LeiterZeile4(); Spalte 3 und 4 werden wie Spalte 2 gemessen (m_alS3, m_alS4,
     m_alW2, m_alW3) und im selben Nachfuehrblock gesetzt, wachsen nur waehrend des Laufs und
     schrumpfen beim Neuaufbau. `AllLeitern_Spalten` 2, 3 oder 4 (ab Werk 4), Beschriftungen
     ueber Text_AL_Schwebend, Text_AL_Durchgang, Text_AL_Netto. Durchgang = g_zyklusPL der
     Leiter, Netto = Durchgang + Schwebend, also das Ergebnis bei "jetzt alles zu".
177. Rueckfragen: `Frage_SpalteGlobal` (ab Werk an) richtet alle Werte des FENSTERS auf eine
     Linie aus statt je Absatz; `Frage_SpalteExtra` (ab Werk 3) ist die Luft dahinter.
     FrageLabelEnde erkennt jetzt schon EIN Leerzeichen nach dem Doppelpunkt - "Defizit: 0.00-$"
     blieb bis V.44 voellig unausgerichtet, weil zwei verlangt waren (Foto des Nutzers).
178. "-EA-Start:" zeigt Datum und Uhrzeit mit Text_ModTrenner und dahinter den Versatz zur
     PC-Uhr (UhrVersatzText), wie "-Time:" im Kopf.
179. Statistik: "|-L/W:" statt "|-W/L:", Verluste zuerst. Profit-Faktor bekommt `Einheit_Faktor`
     (ab Werk "-x"), damit das Verhaeltnis nicht wie ein Prozentwert aussieht.
180. Neue Zeile "-Auto-Status:" im Block SETTINGS: sagt, worauf die Automatik wartet - Modus,
     ON-Knopf, Pause, Auto_MaxLeitern erreicht, Kerzensperre, fehlendes Signal, Grund aus
     DarfEinsteigen (z.B. Spread ueber Grenze) oder "bereit - naechster Einstieg LONG".
     Reine Anzeige ohne Slot-Wechsel; belegte Leitern werden ueber die offenen Orders gezaehlt.
181. Befund zur Automatik (Frage des Nutzers, Protokoll 16.09.): die Automatik lief, aber
     "VORGEMERKT (Automatik): BUY | Spread 2077 ueber Grenze 1618 (1 - auto BTC) | Grenze 120s" -
     der Spread lag ueber Spread_BTC, nach Warte_Spread_Sek verfiel die Vormerkung. Ausserdem
     steht Auto_MaxLeitern ab Werk auf 1, darum handelt die Automatik nur eine Leiter.

## V.46 — 17.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 16861 Zeilen)

**Datei:** `-WealthWarriors-EA-V.46-17.09.2026-.mq4`.

182. OsMA-Feld in der Hoehe ziehbar: `OSP_Ziehen` (an), Oberkante mit vier Bildpunkten Toleranz.
     Dafuer schaltet OnInit CHART_EVENT_MOUSE_MOVE ein; waehrend des Ziehens wird
     CHART_MOUSE_SCROLL abgeschaltet, sonst verschoebe MT4 den Chart. Hoehe in g_ospHoehe,
     gespeichert als GV "OSPH", Grenzen 40 bis 900. Dazu zwei Knoepfe "+" und "-" links vom
     OsMA-Schalter (`OSP_Btn_Hoehe_Zeigen`, `OSP_Hoehe_Schritt` 20).
183. Klick bringt nach vorn (`OSP_VornBeiKlick`, `Dashboard_VornBeiKlick`, beide an): ueber
     CHARTEVENT_CLICK und die gemerkte Feldlage (g_ospLeft/Top/W/H). Ein Klick ins OsMA-Feld
     zeichnet es neu und sperrt das Dashboard fuer Dashboard_VornSek (g_vornSperre), ein Klick
     ins Dashboard holt es sofort ueber Panel.VornJetzt(). `Dashboard_VornSek` ab Werk 30
     statt 3 - bis V.45 draengte sich das Dashboard alle drei Sekunden vor das Feld.
184. Abstand nach dem Ausstoppen je Leiter: `LeiterN_WarteKerzen`, `LeiterN_MinPips`,
     `LeiterN_AbstandModus` (0 = wie gemeinsam) plus global `Auto_MinPips` und
     `Auto_AbstandModus` (1 Kerzen, 2 Pips, 3 beides). Neue Funktionen KerzenOffenSlot() und
     AbstandOk(); PruefeAutomatik und die Zeile "-Auto-Status:" nutzen sie. Der Schlusskurs des
     letzten Trades liegt jetzt je Leiter in g_letztKurs bzw. WWSlotStand.letztKurs.
185. `Einstieg_Art = 4` RUECKLAUF: erst der Bruch (SchlussReif), dann eine LIMIT-Order zurueck
     auf das Pivot - BUYLIMIT am Hoch nach einem Bruch nach oben, SELLLIMIT am Tief nach unten.
     `Pivot_Rueck_Pips` versetzt sie, `Pivot_Rueck_Kerzen` begrenzt die Gueltigkeit. Liegt der
     Kurs schon jenseits, wird die Order nicht gelegt (Broker wuerde sie ablehnen).
186. `Pivot_Umkehr` (1 aus, 2 Markt, 3 Limit, 4 Stop) handelt nach dem Bruch die GEGENRICHTUNG,
     mit `Pivot_Umkehr_Lage` (1 am Pivot, 2 darueber, 3 darunter) und `Pivot_Umkehr_Pips`.
     Bei Markt wird eroeffnet, sobald der Kurs den Puffer jenseits erreicht. Bei Limit und Stop
     prueft der EA, ob der Kurs auf der richtigen Seite liegt, sonst wartet er.
     Je Leiter ueber `LeiterN_Umkehr`, ebenso `LeiterN_Ausloesung` (EffAusloesung in PivotPflege).
187. Kopfknoepfe `A-SL` und `A-TP`: geben SL bzw. TP ALLER Leitern frei und fixieren sie wieder.
     Gelb, sobald mindestens eine Leiter frei ist. Kopfleiste jetzt 18 Knoepfe, folgeK erweitert.
188. Automatik kann die Order-Art der Knoepfe nutzen: `Auto_OrderArt_Nutzen` (ab Werk aus).
     An heisst: bei 2-LIMIT legt sie einen Limit-Auftrag (LimitAufgeben), bei 3-KERZEN-OPEN
     wartet sie auf das naechste Open (KerzeAnfordern), sonst Marktorder wie bisher.
189. Aktive Stufe leuchtet auch im Automatikmodus (`Farbe_StufeAnAuto`, clrNONE = wie im
     Handmodus). Bis V.45 ueberschrieb Farbe_Gesperrt ALLE Stufenknoepfe, man sah die Stufe nur
     am Leiter-Knopf.
190. Statistik: "-Events Lost:" steht jetzt vor "|-Events Won:", passend zu "-L/W:".
     Winrate zeigt zusaetzlich "(63-von-100)".
191. Nutzerfrage bestaetigt: seit V.43 wird der Rest nach einem Teilschluss auch OHNE
     vorherigen Verlust zum Freilaeufer, der Durchgang endet und die Leiter steht wieder auf
     Stufe 1 - deshalb eroeffnete die Automatik sofort neu (Kerzensperre ab Werk 1 Kerze).
192. Naechste Version: Break-Even-Stufen mit Teilprofiten, Trailing-Stufen, Teilprofit-Leiter
     und Schliessen bei Gewinn/Verlust aus dem Manager (Abschnitte 75 bis 99).
193. Nutzerwunsch fuer V.47 (noch nicht gebaut): "TP ab X R aufweiten auf Y R" (Trade startet mit
     TP 2R, erreicht der Kurs X R, wird der TP auf Y R verlegt) und "SL ab X R auf das Ziel
     sichern" (ein Stopp bringt dann Defizit + Zielgewinn). X muss dabei ueber 2R liegen, weil
     das Ziel bei 1:2 genau auf 2R der laufenden Stufe sitzt. Der TP/SL-Schutz muss die eigenen
     Verschiebungen des EA dulden (wie SchutzMerke). Geklaert: Stufenbetraege fuer 200 % und TP
     bei 5R geht schon heute ueber ChanceRisiko 4 + TP_Quelle 2 (oder 3) + TP_Mult 5.
194. GEBAUT in V.47 (Abschnitt 'FREILAEUFER', auch in V.48/V.49/V.50 enthalten). Ab Werk ist
     Frei_SL2BE allerdings AUS statt an: im Backtest (Gold, TP 5 R) kostete es viel Gewinn, weil
     Freilaeufer sonst bis zum TP laufen. Frei_SL_Art 1/2 und Frei_SL_R sind wie vorgeschlagen da.
     Urspruenglicher Wunsch: Freilaeufer bekommen AUTOMATISCH SL auf
     Break-Even, damit ein Freilaeufer nicht mehr im Minus endet. Umsetzung ueber die vorhandene
     Logik von SlAufBreakEven (Einstieg + BE_Puffer_BTC/Gold/Pips, Kosten ueber BE_Kosten_Mit,
     nie zurueck, Mindestabstand, SLP/SAF merken), aber nur fuer Freilaeufer und in jedem
     Verwaltungstakt, fuer alle Leitern: `Frei_SL2BE`, optional
     `Frei_SL_Art` 1 = Break-Even plus Puffer | 2 = auf X R sichern (`Frei_SL_R`).
     Bis dahin von Hand: L2BE bzw. A2BE mit BE_MitFrei = true.

## V.47 — Sammelliste (Backtests 17./18.09.2026, NICHT bauen bis ausdruecklich "bau")

195. TAGESZIEL-PAUSE HEBT SICH NICHT AUF (Wunsch des Nutzers 18.09.2026): `ZyklusEnde=5`
     (Stopp bei Tagesprofit) setzt SetzePause("Zyklus-Ende Aktion 5: Tagesprofit ... erreicht").
     PruefeTagesWechsel() hebt aber nur Pausen auf, deren Grund "Tagesverlust" enthaelt - die
     Tagesziel-Pause bleibt fuer immer stehen. Gewuenscht: beim Tageswechsel auch die Pausen
     von Aktion 5 (Tagesgewinn) und von der Tagesverlust-Grenze aufheben, damit der EA am
     naechsten Tag von selbst weiterhandelt. Vorschlag: eigener Schalter `Tagesstop_AutoWeiter`
     (ab Werk an) und ein Pausengrund-Merkmal statt StringFind auf den Text.
196. TAGESZIEL IN PROZENT SOLL VOM AKTUELLEN KONTOSTAND RECHNEN: heute
     `grenze = g_startBalance * StopTagWert / 100.0`, also immer vom Stand beim EA-Start.
     Gewuenscht: Bezug waehlbar - 1 = Startkapital (wie bisher) | 2 = Kontostand zu Beginn des
     jeweiligen Handelstages (dann sind 5 % am naechsten Tag mehr Geld, wenn das Konto gewachsen
     ist). Gilt sinngemaess auch fuer StopGesamtWert und die Schutzgrenzen.
197. Befund aus den Backtests: Lot-Groessen bis 6.9 (Gold, 10.000 USD Konto) - eine Warnung oder
     eine harte Grenze waere sinnvoll, wenn die Stufe mehr Lot verlangt, als die Margin traegt.
198. Befund: mit wenig Kapital (10-30 %) und wenigen Stufen liegt der Stufenbetrag unter dem
     Mindest-Lot. MinLotRegel=2 handelt dann mit 0.01 Lot und sprengt die Leiter, MinLotRegel=1
     blockiert alles (0 Trades). Vorschlag: Hinweis im Dashboard, wenn Stufe 1 unter dem
     Mindest-Lot liegt, mit dem noetigen Mindestkapital.
199. SCHWARZE KOPFKNOEPFE NACH DEM LADEN EINES SETS (Fotos des Nutzers 18.09.2026): MT4 speichert
     die Farbe clrNONE in Set-Dateien als -16777216 (0xFF000000) und liest sie beim Laden als
     SCHWARZ zurueck. Alle KB_*_An/_Aus/_Txt/_Rah stehen ab Werk auf clrNONE (= Standardfarbe),
     nach dem Laden eines gespeicherten Sets waren Hintergrund, Schrift und Rahmen schwarz.
     Vorschlag: eine Hilfsfunktion FarbeOderStandard(c, std), die jeden Wert mit gesetztem
     obersten Byte (c > 0xFFFFFF oder c < 0) wie clrNONE behandelt. Ueberall einsetzen, wo heute
     "== clrNONE" geprueft wird (Kopfknoepfe, Farbe_StufeAnAuto, R-Linien, MA-Linien).
     Bis dahin: korrigierte Sets ohne diese Zeilen im Ordner -18.09.2026-KORRIGIERTE-Sets-Knopffarben-.

## V.47 — 18.09.2026 (GEBAUT, 0 Fehler / 0 Warnungen, 17780 Zeilen)

**Datei:** `-WealthWarriors-EA-V.47-18.09.2026-.mq4`. Auftrag des Nutzers 18.09.2026 ("die 47 bauen,
mit den ganzen Punkten ... alles aus dem Manager in der Reihenfolge wie im Manager").

200. STUFEN IM LAUFENDEN TRADE aus dem Manager V.241 (Manager 70, 75-99), neue Abschnitte 71-96
     zwischen "70. SL AN DER KERZE (Manager 72)" und dem Dashboard (jetzt 99). Die alten
     Abschnitte 71-89 heissen jetzt 99-117. Ab Werk AUS (`Stufen_Aktiv`), dann wie V.46.
     - 71 STUFEN-SYSTEM: Stufen_Aktiv, Stufen_BE_Nutzen, Stufen_TS_Nutzen, Stufen_MitFrei,
       Stufen_TeilAufrunden, Stufen_TeilSperreSek, Stufen_Log.
     - 72/73 einfaches BE / Trailing (Manager Legacy), wenn die jeweiligen Stufen aus sind.
     - 74-83 BE-STUFE 1-10: BExx_Aktiv/_InR/_TrigPips/_TrigR/_SLPips/_SLR/_TeilAn/_TeilArt/_TeilWert.
       Werte des Managers als Werk (1.5R->SL 0.01R Teil 25 %, 2R->1R 20 %, 3R->2R 15 % ...).
     - 84-93 TS-STUFE 1-10: TSxx_Aktiv/_InR/_Start/_Abstand/_Schritt (Pips oder R).
     - 94 TEILPROFIT-LEITER PT01-PT10 (Ausloeser Pips/R/Geld, Menge % Start/% Rest/Lot),
       PT_RestHalten.
     - 95 EINZELNE ORDER schliessen bei Gewinn/Verlust, 96 ALLE POSITIONEN (alle Leitern).
     Engine StufenTakt() nach ProcessStages des Managers: BE-Stufen feuern je Trade einmal
     (Bitmaske SBE), TS nimmt den kleinsten Abstand der erreichten Stufen (TSG/TSS), SL nur in
     Gewinnrichtung, eigene Verschiebung als SLP/SAF gemerkt (SL-Schutz und SL-Folge dulden sie).
     1 R je Ticket = Abstand Einstieg-SL beim ersten Sehen (R0). Rest-Tickets aus Teilschluessen
     erben R0/PL0/SBE/SPT/TSG/TSS/TPW/FBE (StufenErbe in Waechter.UebernimmNeue). Teilschluesse
     laufen ueber Handel.Schliesse und werden im selben Takt von PruefeGeschlossene gebucht.
201. Wunsch 193 umgesetzt: TPW_Aktiv/TPW_AbR/TPW_AufR (TP aufweiten, einmal je Trade, TP-Schutz
     merkt den neuen TP) und SLZ_Aktiv/SLZ_AbR/SLZ_AufR (SL aufs Ziel). Abschnitt 97.
202. Wunsch 194 umgesetzt: Frei_SL2BE (ab Werk AUS - im Backtest schadete es: Gold +7387 -> -1635, BTC +798 -> +690), Frei_SL_Art (1 BE+Puffer inkl. Kosten wie
     SlAufBreakEven | 2 auf Frei_SL_R), Frei_SL_R. Abschnitt 98.
203. Punkt 195 umgesetzt: Tagesstop_AutoWeiter (ab Werk an) - PruefeTagesWechsel hebt jetzt auch die
     Pause von Zyklus-Ende Aktion 5 auf. Punkt 196: StopTag_Bezug (ab Werk 2 = Kontostand zu Beginn
     des Handelstages, g_tagStartBal).
204. Punkt 197: Lot_MargePruefen (ab Werk an) - Handel.MargeReicht() prueft AccountFreeMarginCheck
     vor jeder Marktorder; reicht es nicht, wird ausgelassen und klar gemeldet.
205. Punkt 198: "-Lot-Grenze:" zeigt rot "Stufe 1 x-L unter min=0.01-L, Kapital ab ...", wenn
     Stufe 1 unter dem Mindest-Lot liegt (Stufe1UnterMinLot, KapitalFuerMinLot).
206. Punkt 199: FarbeLeer(c) erkennt clrNONE UND jeden Wert mit gesetztem obersten Byte
     (MT4 speichert clrNONE in Sets als -16777216 = schwarz). Eingesetzt in WahlF (alle Kopfknoepfe,
     Farbe_StufeAnAuto), Kursmarken-Kasten, VWS-Warnfarben, X-Knopf.
207. Handbuch im Startfenster: Kapitel 16-18 fuer die neuen Funktionen. Textverweise auf die
     verschobenen Abschnitte 101 (Bloecke) und 112 (R-Level-Werte) angepasst.
208. WW_STATEVER bleibt 29 - keine neuen Felder im Zustand, die Statistik laeuft weiter.
209. Handel.SetzePreise prueft jetzt OrderCloseTime - bis V.46 versuchte die Gewinnsicherung nach
     einem Teil-Schluss im selben Takt den SL des schon geschlossenen Tickets zu setzen (Fehler 4108,
     im Gold-Backtest 84 Mal, harmlos, aber Protokoll voll).
210. PRUEFUNG im Backtest (Gold M1 EMA200-H1 TP 5R, BTC M1 EMA100-H1 TP 4R, 01.07.-18.08.2026, echter
     Spread): V.47 mit Werkseinstellung = V.46 auf den Cent (Gold +7387.15, BTC +798.12). Tagesziel:
     V.46 stoppt nach Tag 1 (61 Trades), V.47 handelt weiter (1851). TP-Aufweiten griff 96 Mal.

## V.48 — Sammelliste (NICHT bauen bis ausdruecklich "bau")

211. ZWEITER RICHTUNGSFILTER "EMA-KOMBI" (Wunsch des Nutzers 18.09.2026, nach Durchsicht M5 gegen H1):
     Heute (Richtung 8) reicht Kurs ueber EMA_Periode auf EMA_Zeit. Nachteil: nach starkem Anstieg
     liegt der Kurs weit ueber der H1-EMA 100 und der EA kauft auch in die Korrektur.
     Gewuenscht als ZUSAETZLICHE Bedingungen (einzeln schaltbar, alle muessen erfuellt sein):
     a) Trendfilter H1: Long nur, wenn Kurs > EMA 100 (H1) UND EMA 8 (H1) > EMA 100 (H1);
        Short nur, wenn Kurs < EMA 100 UND EMA 8 < EMA 100. Vorschlag: `Filt_Trend_Aktiv`,
        `Filt_Trend_EMA_Schnell` 8, `Filt_Trend_EMA_Langsam` 100, `Filt_Trend_TF` H1.
     b) Einstiegsfilter kurzer TF: Long nur, wenn Kurs > EMA 8 auf M5 bzw. M15 (kein Kauf unter der
        kurzen EMA, also nicht in die laufende Korrektur); Short spiegelbildlich. Vorschlag:
        `Filt_Einstieg_Aktiv`, `Filt_Einstieg_EMA` 8, `Filt_Einstieg_TF` M5.
     c) Optional gegen "Kauf am Top": Abstand Kurs zur H1-EMA hoechstens X ATR, sonst kein Einstieg.
        Vorschlag: `Filt_MaxAbstand_ATR` (0 = aus).
     Anzeige in "-Auto-Status:", welcher Filter gerade sperrt. Danach Backtests: a allein, a+b (M5),
     a+b (M15), a+b+c, gegen die bisherige Richtung 8 - Gold M1 und BTC M1/M15.

### V.48 — gebaut 19.09.2026 (Nutzer: "bau das bitte alles ein", HILO mit rein)

212. PRUEFUNG DER FILTER IM xBest Rv3.48 (`-18082026-XXX-3-Expansion ausgeblendet-DDProtect-.mq4`), Befund:
     a) Protector (Top-Killer/Momentum) vergleicht mit dem ASK, Kerzen-Hochs/-Tiefs/-Schluesse sind BID.
        Der Spread steckt im Vergleich; bei BTC (Spread ~16 USD) liegt der Ask oft ueber dem Hoch -> gilt
        als "Ausbruch", der Top-Killer greift nicht. V.48: immer Bid.
     b) Protector-Abstaende in Pips (20/10). Pip = Point*10 nur bei 3/5 Stellen; Gold/BTC haben 2 Stellen ->
        20 "Pips" = 0,20 USD. Wirkt praktisch nie. V.48: Einheit waehlbar Pips oder ATR (ab Werk ATR).
     c) Tagestrend im ODER-Modus: Methode "keine" liefert true -> ODER ist immer erfuellt, Filter wirkungslos.
        Ausserdem Beschriftung verdreht (Methode 2 heisst "(B)", ist ab Werk aber die EMA = Methode C).
        V.48: nur benutzte Methoden zaehlen, keine gewaehlt = frei.
     d) Tagestrend-Puffer: gleiche Pip-Umrechnung wie b) -> bei 2 Stellen 1 Pip = 0,01.
     e) RSI prueft ab der LAUFENDEN Kerze (Wert springt innerhalb der Kerze) und mit 51/49 wirkt er kaum,
        weil der RSI fast immer irgendwann in 4 Kerzen unter 51 und ueber 49 liegt. V.48: waehlbar nur
        geschlossene Kerzen (ab Werk), Hinweis auf 40-45 / 55-60 im Kommentar.
     f) SMA-50 ab Werk GEGEN den Trend (Reverse), SMA-Steigung ab Werk MIT dem Trend: beide an = Long nur
        unter der SMA bei steigender SMA - widerspruechlich, laesst kaum Trades zu. V.48: beide ab Werk
        "mit dem Trend", Hinweis im Handbuch.
     g) MA-Filter xBest: LWMA 44 auf MN1 braucht 44 Monatskerzen - fehlen sie (Tester), liefert iMA 0 und
        "Close > 0" heisst immer Long. Nicht uebernommen (Filter 7 deckt Kurs gegen MA mit beliebigem TF ab).
     h) HILO rechnet auf der laufenden M5-Kerze; zwischen den Linien Signal 0. Uebernommen als Filter 9,
        dazwischen gesperrt.
     i) News-Filter (FFCall) braucht externen Indikator, im Tester nicht pruefbar - nicht uebernommen.
        Grid, DD-Protect, MinProfit-Close, Equity-Caution: Grid-spezifisch, nicht uebernommen.

213. V.48 RICHTUNGSFILTER, neue Abschnitte 5-14 (alte 5-117 jetzt 15-127, Verweise angepasst), ab Werk ALLE AUS:
     1 Trend (EMA 8/100 H1, Kurs ueber langsamer), 2 Einstieg (EMA 8 M5), 3 Hoechstabstand zur MA in ATR,
     4 Tagestrend A+B+C (Tages-Open, Vortag-Close, MA H4 200; UND/ODER; Puffer), 5 Stupid-Trade-Schutz
     (Top-Killer + Momentum, Pips oder ATR), 6 RSI, 7 Kurs gegen MA (mit/gegen Trend), 8 MA-Steigung
     (mit/gegen Trend), 9 HILO (mit/gegen Trend), 10 Zeitfilter je Wochentag mit Fenster (auch ueber
     Mitternacht). Aufruf in AutoSignalOK -> gilt fuer PruefeAutomatik und -Auto-Status:. Offene Trades
     unberuehrt. Einstellungs-Uebersicht zeigt "Filter (V.48)". Handbuch Kapitel 19.
     Testkompiliert: 0 Fehler, 0 Warnungen.

## V.49 — Sammelliste (NICHT bauen bis ausdruecklich "bau")

214. FILTER 11: KERZEN IN FOLGE (Wunsch 19.09.2026). Erst "scharf", wenn eine Serie gleichfarbiger
     GESCHLOSSENER Kerzen da war - auf bis zu 3 Zeitrahmen gleichzeitig (UND), z.B. M1 >= 7 in Folge
     UND M5 >= 2 in Folge. Modus 1 mit dem Trend: nach N gruenen Long erlaubt / nach N roten Short.
     Modus 2 gegen den Trend (Erschoepfung): nach N gruenen Short / nach N roten Long.
     Einstellbar: je Zeitrahmen an/aus, TF, Mindestzahl; wie lange die Serie her sein darf (Kerzen);
     Doji (Koerper < X % der Spanne) bricht die Serie oder zaehlt nicht. Beispiel Nutzer: M1 5-7 rote +
     M5 2 rote -> Long (Gegentrend) bzw. Long erst nach 10 roten M1.

215. FILTER 12: KERZEN-ANTEIL GRUEN/ROT (Wunsch 19.09.2026). Fenster der letzten N geschlossenen Kerzen
     (z.B. 10), auf Wunsch mehrere Fenster hintereinander (10, 20, 30). Gemessen:
     a) Anzahl gruen/rot, b) Summe Kerzenkoerper gruen gegen rot (= Qstick nach Chande),
     c) mit Dochten: Kaufdruck (Close-Low) gegen Verkaufsdruck (High-Close) je Kerze,
     d) Balance of Power: Summe (Close-Open)/(High-Low).
     Long erlaubt, wenn der Anteil gruen >= X % (z.B. 60 %), Short bei rot >= X %. Methode waehlbar a-d.
     Bekannte Verwandte: Qstick, Balance of Power (BOP), Elder Bull/Bear Power, Intraday Intensity, RSI
     (Summe Auf- gegen Ab-Schluesse).

216. WARTEN NACH GEWINN / VERLUST (Wunsch 19.09.2026): eigene Pause nach einem Gewinn und nach einem
     Verlust (Kerzen + TF), optional erst nach N Gewinnen/Verlusten in Folge. Heute nur Auto_WarteKerzen
     fuer beides gleich.

217. FILTER 13: MEAN REVERSION / UEBERDEHNUNG (Wunsch 19.09.2026). Gegenstueck zu Filter 3: Einstieg NUR,
     wenn der Kurs weit von einer MA weg ist - z.B. Short erst ab 3 ATR UEBER der EMA, Long erst ab X ATR
     UNTER der EMA 200 H4. Messarten waehlbar: a) Abstand in ATR (= Keltner-Kanal), b) in Standardabweichungen
     (= Bollinger / Z-Score), c) in Prozent (= Envelope), d) CCI-Schwelle. Umsetzbar als Modus 2 von Filter 3
     ("mindestens X" statt "hoechstens X") plus Messart. Achtung: widerspricht Trendfiltern (1, 7 mit Trend).

218. MINDESTABSTAND ZUM LETZTEN TRADE AUCH IN ATR (Wunsch 19.09.2026). Heute Auto_MinPips (Pips) +
     Auto_AbstandModus (Kerzen/Pips/beides). Bei Gold/BTC (2 Stellen) ist 1 Pip nur 0,01 - unpraktisch.
     Neu: Einheit waehlbar Pips / ATR (TF + Periode), z.B. "erst wieder rein, wenn der Kurs 1 ATR vom
     letzten Schluss weg ist". Optional: Abstand zur letzten EROEFFNUNG statt zum Schluss.

### V.49 — gebaut 19.09.2026 (Nutzer: "bau bitte"), Punkte 214-218
219. Neue Abschnitte 15 Filter 11 Kerzen in Folge (bis 3 TF, mit/gegen Trend, MaxAlter, Doji-Regel),
     16 Filter 12 Anteil gruen/rot (Anzahl, Koerper/Qstick, Druck mit Dochten, Balance of Power; 1-3 Bloecke),
     17 Filter 13 Mean Reversion (ATR, Std.-Abw., Prozent, CCI). Alte Abschnitte 15-127 jetzt 18-130.
     Abschnitt 4 neu: Auto_WarteNachGewinn / Auto_WarteNachVerlust (-1 = wie Auto_WarteKerzen),
     Auto_SerieN + Auto_SerieArt + Auto_SerieKerzen (Serie aus der Kontohistorie dieser Leiter gezaehlt),
     Auto_MinAbstandEinheit Pips/ATR + ATR-TF/Periode fuer Auto_MinPips. Ab Werk alles wie V.48.
     Handbuch Kapitel 20. Testkompiliert: 0 Fehler, 0 Warnungen.

## V.50 — gebaut 25.09.2026 (Nutzer: "mach erstmal den Filter ... bau das bitte ein"), Punkte 220-221

220. FILTER NUR FUER DEN LEITER-START (Wunsch 19.09.2026). Heute pruefen ALLE Richtungsfilter (1-13) vor JEDEM
     Einstieg, also auch vor Stufe 2, 3 ... nach einem Ausstoppen - die Leiter wartet dann wieder auf das Signal.
     Neu: Schalter "Filter nur fuer Stufe 1" (ab Werk aus = wie heute). An: das Signal startet die Leiter,
     danach laufen die Folgestufen nach den normalen Regeln (Wartekerzen, Abstand) ohne Filter weiter, bis
     Gewinn/Wiederherstellung oder Leiterende. Backtest: beide Varianten fuer die bestandenen Filter-Sets
     (Gold M1 F11 gegen 5xM1, BTC F13 CCI, BTC F12 Koerper, BTC F11 mit, V.48-Filter-Sets).

221. FILTER 14: MARKTPHASE - TREND ODER SEITWAERTS (Abschnitt 18, Wunsch 25.09.2026 nach Schritt 13:
     ALLE Gold-M1-Sets verloren den Mai, weil Gold seitwaerts um die EMA 200 H4 lief und der Trendfilter
     dauernd die Seite wechselte). Der Filter fragt nicht nach der Richtung, sondern nach der Verfassung des
     Marktes. Bis zu DREI Messungen gleichzeitig (UND) oder eine davon reicht (ODER), jede mit eigener
     Methode, Zeitrahmen, Periode, Vergleich (mehr/weniger) und Schwelle.
     Zehn Methoden: 1 ADX (Wilder) | 2 Choppiness Index | 3 Kaufman-Effizienz (ER, Kern der KAMA) |
     4 R-Quadrat der Regression (dieselbe Zahl wie "Gerade" in der Uebersicht) | 5 ATR kurz gegen ATR lang
     (Vol-Regime) | 6 Bollinger-Bandbreite (Squeeze) | 7 Kanalbreite in ATR | 8 Autokorrelation der
     Kursschritte (+ = Trend, - = Rueckkehr zum Mittel) | 9 Varianz-Verhaeltnis nach Lo/MacKinlay
     (Hurst-Verwandter) | 10 Steigung der Regression in % ATR je Kerze (CTA-Normierung).
     Filt_Phase_Perzentil macht aus der Schwelle einen RANG ueber die letzten N Kerzen (80 = oberste 20 %) -
     damit passt sich der Filter selbst an Gold, BTC und ruhige/wilde Monate an; so rechnen Profis.
     Gerechnet wird einmal je Kerze, nur mit geschlossenen Kerzen, Ergebnis wird gemerkt.
     Punkt 220 mit gebaut: Filt_NurStufe1 (ab Werk aus). Handbuch Kapitel 21.
     Testkompiliert: 0 Fehler, 0 Warnungen. Gleichheitsprobe gegen V.49 bestanden
     (Gold M1 +2157.15/PF 1.58, BTC M1 +531.14/PF 1.40, Zeitraum 01.07.-18.08.2026 auf die Stelle gleich).

### Schritt 14/15 — Ergebnis der Filter-14-Tests (25./26.09.2026)
Screening 16 Varianten x 2 Sets x 2 Zeitraeume, Nachbarpruefung 84 Laeufe x 4 Zeitraeume,
Feinmessung 76 Laeufe, Langzeit 82 Laeufe (Gold 01.01.-18.09.2026, BTC 16.05.-18.09.2026).
Ergebnis: R-Quadrat > 50 (H1, 30 Kerzen) ist auf ALLEN SIEBEN geprueften Sets im Plus,
Steigung/ATR > 25 ebenfalls (Drawdown 0,9-12,5 %). Kaufman-Effizienz bringt bei Gold M1 das
meiste Geld (+4.781, PF 1.51, 23,6 % DD bei Schwelle 30, Nachbar 35 bestaetigt). Choppiness
und ADX sind Ueberanpassung. Filt_NurStufe1 verschlechtert. Ordner
Beste-Sets\-26.09.2026-02.59-LANGZEIT-FILTER14- (14 vollstaendige V.50-Sets, in 25 Terminals).

## V.51 — Sammelliste (NICHT bauen bis ausdruecklich "bau")

222. RISIKO JE MARKTPHASE STATT NUR EIN/AUS (Vorschlag 26.09.2026). Filter 14 sperrt heute ganz.
     Denkbar: Stufe 1 (und damit die ganze Leiter) wird kleiner, wenn die Marktphase schwach ist,
     statt gar nicht zu handeln - im Fondsgeschaeft "volatility targeting" bzw. Risikobudget nach
     Signalqualitaet. Z.B. Messwert unter Schwelle = halbes Kapital, ueber Schwelle = volles.

223. LEITER-LAENGE JE MARKTPHASE (Vorschlag 26.09.2026). Der Langzeittest zeigt: der Schaden
     entsteht, wenn die Leiter in einer Seitwaertsphase tief laeuft. Denkbar: Auto_MaxLeitern bzw.
     die Zahl der wirksamen Stufen haengt an der Marktphase (ruhiger Markt = weniger Stufen).

224. UEBERSCHRIFT VERSCHWINDET IM EINGEKLAPPTEN PANEL (Foto des Nutzers 26.09.2026): Kopfleiste
     sichtbar, links davon nur ein leerer Kasten, der Titel -WEALTH-WARRIORS-EA-V.50- fehlt.
     URSACHE: Panel.Aufbau() legt im eingeklappten Zweig Lab("TITLE", ...) mit dem m_sichtbar
     an, das vom zuletzt gezeichneten Block uebrig ist. Ist Block 9 (CONTROLS) zugeklappt, steht
     m_sichtbar auf false, Lab() setzt OBJPROP_TIMEFRAMES = OBJ_NO_PERIODS - der Titel existiert,
     ist aber unsichtbar. Derselbe Fehler war in V.32 bei der Kopfleiste (BaueKopf schuetzt sich
     seitdem mit merkK/m_sichtbar = true), beim Titel fehlt der Schutz.
     FIX: im eingeklappten Zweig von Aufbau() UND in Zeichne() (Zweig g_minimiert) vor
     Lab("TITLE") m_sichtbar = true setzen und danach zuruecksetzen; Titel senkrecht auf die
     Knopfreihe mitteln (PanelOben() + Kopf_RandOben + (Kopf_KnopfH - Schrifthoehe) / 2).

225. LEERZEILE UNTER "STAGES", WENN DER STUFENBLOCK ZUGEKLAPPT IST (Foto 26.09.2026): alle anderen
     Trennlinien stehen direkt untereinander, zwischen STAGES und LAST TRADE bleibt eine Zeile frei.
     URSACHE: BlockHoehe() liefert zugeklappt 0, BlockZeilen() rechnet aber
     (0 + 2 * BlockAbstand() + LH - 1) / LH = 1 Zeile "fuer die Luft" (so im Kommentar gewollt).
     FIX: BlockZeilen() liefert 0, wenn g_zuBlock[6]; Versatz() liefert dann ebenfalls 0.
     Pruefen: aufgeklappt unveraendert, UnterKante()/Auto-Hoehe stimmen, Knoepfe bleiben aus.

## V.51 — 20.12.2026 (GEBAUT, 0 Fehler / 0 Warnungen)
- Dashboard im Stil des ORB-Managers: Titel und alle Ueberschriften mittig in Kaesten (Dashboard_Kaesten, Farbe_Kasten, Farbe_KastenBG, Farbe_KastenText, Kasten_Polster). false = Stil bis V.50.
- 224 behoben: Titel bleibt eingeklappt immer sichtbar und sitzt mittig.
- 225 behoben: keine Leerzeile mehr unter zugeklapptem STAGES.
- 222, 223 (Risiko/Leiterlaenge je Marktphase) offen. 226 (freier Leiterfaktor) nach Schritt 18 nicht empfohlen.

## V.52 — 20.12.2026 (GEBAUT, 0 Fehler / 0 Warnungen)
- Kopf wie im ORB-Manager: Titel allein in der ersten Reihe, mittig im Kasten, Linien links und rechts; Kopfknoepfe mittig darunter (auch eingeklappt).
- Ueberschrift-Kaesten groesser (Kasten_SchriftGroesse 9, Kasten_Polster 6) mit Luft darueber und darunter (Kasten_Luft 5 px). Titel im Kasten-Stil Kasten_TitelGroesse 12. Abstand Kopf: Kasten_KopfAbstand.
