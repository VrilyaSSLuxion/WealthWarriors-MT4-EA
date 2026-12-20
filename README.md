# WealthWarriors EA (MetaTrader 4)

Expert Advisor mit **Risiko-Leiter**: Kapital, Stufenzahl und Chance-Risiko-Verhältnis ergeben die Einsätze jeder Stufe. Nach einem Verlust steigt die Leiter eine Stufe höher, ein Gewinn holt die Verluste der Leiter zurück. Dazu ein Dashboard nach dem Vorbild des SL+TP-Managers und seit V.50 ein Marktphasen-Filter gegen Seitwärtsphasen.

**Bestenliste aller Backtests mit Kontokurven: [vrilyassluxion.github.io/WealthWarriors-MT4-EA](https://vrilyassluxion.github.io/WealthWarriors-MT4-EA/)**

![Dashboard V.52](Bilder/ww52_auf.png)

## Was liegt wo?

| Ordner | Inhalt |
|---|---|
| [`EA/`](EA) | aktuelle Version V.52 (`.mq4` Quellcode, `.ex4` fertig) |
| [`Versionen/`](Versionen) | alle Versionen V.1 bis V.52, auch als [Tags](../../tags), Änderungen in [VERSIONS.md](VERSIONS.md) |
| [`Sets/`](Sets) | 1944 Set-Dateien, eine je Backtest, dazu eine Übersicht als CSV |
| [`Sets/Empfehlung/`](Sets/Empfehlung) | die vier empfohlenen Sets für das Demokonto |
| [`Backtests/Berichte/`](Backtests/Berichte) | die Original-Berichte aus dem MT4-Strategietester |
| [`Backtests/Testreihen.html`](https://vrilyassluxion.github.io/WealthWarriors-MT4-EA/Backtests/Testreihen.html) | alle Testreihen Schritt für Schritt mit Vormonat, Folgemonat und Langzeit |
| [`SPEC.md`](SPEC.md) | vollständige Beschreibung, Wunschliste und Testprotokoll |

Die Nummer ist überall dieselbe: Test 865 = Set `0865-…set` = Bericht `0865.htm`.

## Empfohlene Sets (Langzeittest in einem Stück)

| Nr. | Markt | Regel | Ergebnis (aus 10.000 $) | Profitfaktor | Rückgang | Monate im Minus |
|---|---|---|---|---|---|---|
| [**865**](Sets/Empfehlung/1-GOLD-M1.set) | Gold M1 | EMA200 H4, Filter 14 Kaufman-Effizienz > 30 | +4.781 $ (01.01.–18.09.2026) | 1,51 | 24 % | 0 von 9 |
| [**881**](Sets/Empfehlung/2-GOLD-M5.set) | Gold M5 | EMA200, ATR H1, Kaufman > 35 | +4.565 $ (01.01.–18.09.2026) | 1,49 | 13 % | 1 von 9 |
| [**903**](Sets/Empfehlung/3-BTC-M1.set) | BTC M1 | CCI + TopKiller, R-Quadrat > 50 | +1.004 $ (16.05.–18.09.2026) | 1,64 | 8 % | 0 von 5 |
| [**914**](Sets/Empfehlung/4-BTC-M15-ERSATZ.set) | BTC M15 | EMA100 H1, R-Quadrat > 50 (Ersatz) | +952 $ (16.05.–18.09.2026) | 1,67 | 3 % | 2 von 5 |

Gegenprobe BTC M1 auf Januar–März 2026 (Vantage-Daten, Nr. 969): +819 $, PF 1,65, Rückgang 6 %, alle drei Monate im Plus.

**Wichtig aus den Tests:** Kurze Testfenster von 4–6 Wochen haben mehrfach falsche Gewinner geliefert. Empfohlen wird nur, was über 8–9 Monate in einem Lauf trägt und bei dem auch die Nachbarwerte funktionieren. Höhere Leiterfaktoren (2,34 / 3 / 3,618 / 5) mit wenigen Stufen bringen einzelne große Gewinne, aber auch Totalverluste – nicht empfohlen. 15 Stufen mit Faktor 1,5 (R:R 1:2) bleiben die beste Wahl.

## Installieren

1. `.ex4` aus [`EA/`](EA) nach `MQL4/Experts` kopieren (MT4: Datei → Datenordner öffnen), im Navigator „Aktualisieren“.
2. EA auf den Chart ziehen, Symbol und Zeitrahmen wie im Set.
3. Eingaben → Laden → Set-Datei wählen. Zuerst im Demokonto testen.

## Wie getestet wurde

MT4-Strategietester Build 1492, Startkapital 10.000 $, echter Spread: Gold 33 Punkte, BTC 1618 Punkte. Gold-Daten ab Dezember 2025, BTC M1 bei RoboForex erst ab Mitte Mai 2026, darum BTC-Langzeittests ab 16.05.2026. Von 2949 Läufen liegen für 1944 die Berichte vor; nur diese stehen in der Bestenliste.

*Backtests zeigen die Vergangenheit und sind keine Zusage für die Zukunft. Keine Anlageberatung. Leiter-/Progressions-Systeme können in Seitwärtsphasen schnell große Verluste machen.*
