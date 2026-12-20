//+------------------------------------------------------------------+
//|                          -WealthWarriors-EA-V.52-20.12.2026-.mq4 |
//|  Risiko-Stufen-System (Leiter) nach dem Wealth Warriors           |
//|  Trade Manager V3.0.12. Kapital + Stufenzahl + R:R erzeugen die   |
//|  Leiter; der EA handelt sie ab und zeigt alles im Dashboard.      |
//|                                                                  |
//|  Dashboard-Layout uebernommen aus -SL+TP-Manager-EA-V.241-.       |
//|                                                                  |
//|  Formel der Leiter:                                              |
//|      f  = (R+1)/R                Progressionsfaktor              |
//|      G  = (f^N - 1)/(f - 1)      geometrische Summe              |
//|      a1 = Kapital / G            Stufe 1                         |
//|      an = a1 * f^(n-1)           jede weitere Stufe              |
//|  Die Summe aller N Stufen ergibt genau das eingesetzte Kapital.  |
//+------------------------------------------------------------------+
#property copyright "-VrilyaSS-WealthWarriors-EA-V.52-"
#property version   "52.00"
#property description "-WealthWarriors-EA-V.52-20.12.2026-"
#property description "Risiko-Leiter mit Stufen, Profit-Waechter und Dashboard"
#property strict

//==================================================================
//  AUFZAEHLUNGEN - alle Auswahllisten sind durchnummeriert.
//  Dieselbe Nummer steht spaeter im Dashboard.
//==================================================================

//--- Wie wird die Leiter erzeugt?
enum ENUM_LADDER_SRC
  {
   LAD_KAPITAL   = 1, // 1-aus Kapital (Kapital / N / R:R)
   LAD_START     = 2, // 2-aus Startbetrag (Stufe 1 fest)
   LAD_MANUELL   = 3  // 3-manuell (jede Stufe einzeln)
  };

//--- Chance-Risiko-Verhaeltnis
enum ENUM_RR
  {
   RR_0_5 = 1, // 1-1 : 0.5  ( 50%)  Faktor 3.000
   RR_1_0 = 2, // 2-1 : 1    (100%)  Faktor 2.000
   RR_1_5 = 3, // 3-1 : 1.5  (150%)  Faktor 1.667
   RR_2_0 = 4, // 4-1 : 2    (200%)  Faktor 1.500  Standard
   RR_2_5 = 5, // 5-1 : 2.5  (250%)  Faktor 1.400
   RR_3_0 = 6, // 6-1 : 3    (300%)  Faktor 1.333
   RR_4_0 = 7, // 7-1 : 4    (400%)  Faktor 1.250
   RR_5_0 = 8, // 8-1 : 5    (500%)  Faktor 1.200
   RR_6_0 = 9  // 9-1 : 6    (600%)  Faktor 1.167
  };

//--- Woraus der Take-Profit kommt. Bis V.11 war das ein einfacher Schalter.
enum ENUM_TP_SRC
  {
   TPS_RR  = 1, // 1-aus dem R:R der Leiter (empfohlen, passt immer)
   TPS_SL  = 2, // 2-Vielfaches der SL-Strecke
   TPS_ATR = 3  // 3-Vielfaches des ATR (eigener Faktor neben SL_Mult)
  };

//--- Worauf sich der groesste Rueckgang bezieht.
enum ENUM_DD_BEZUG
  {
   DDB_LEITER = 1, // 1-nur die eigene Leiter (eigene Magic)
   DDB_KONTO  = 2  // 2-das ganze Konto (sieht auch fremde EAs)
  };

//--- Was tun, wenn beim Teil-Schluss der Rest unter das Mindest-Lot faellt?
enum ENUM_RESTKLEIN
  {
   RK_GANZ = 1, // 1-dann lieber ganz schliessen
   RK_TEIL = 2  // 2-weniger schliessen, der Waechter laeuft weiter
  };

//--- Stil der Startfenster, nach dem Vorbild des Managers V.241.
enum ENUM_POPUP_STYLE
  {
   POPUP_MODAL = 1, // 1-blockierend: muss weggeklickt werden, dann startet der EA
   POPUP_ALERT = 2  // 2-Alert-Fenster, der EA laeuft sofort weiter
  };

//--- Handelsmodus
enum ENUM_TRADE_MODE
  {
   TM_MANUELL = 1, // 1-MANUELL (kein Auto-Handel, Knoepfe frei)
   TM_AUTO    = 2  // 2-AUTOMATIK (Knoepfe gesperrt)
  };

//--- Wie eingestiegen wird.
enum ENUM_ENTRY_ART
  {
   EA_MARKT     = 1, // 1-Marktorder sofort
   EA_AUSBRUCH  = 2, // 2-Stop-Order am Pivot: BUYSTOP ueber dem Hoch, SELLSTOP unter dem Tief
   EA_ABPRALLER = 3, // 3-Limit-Order am Pivot: BUYLIMIT am Tief, SELLLIMIT am Hoch
   EA_RUECKLAUF = 4  // 4-erst der Bruch, dann eine LIMIT-Order zurueck auf das Pivot
  };

//--- V.46: Woran die Automatik den Abstand zum letzten Schluss misst.
enum ENUM_ABSTAND
  {
   AB_KERZEN = 1, // 1-nur Kerzen (Auto_WarteKerzen)
   AB_PIPS   = 2, // 2-nur Pips (Auto_MinPips)
   AB_BEIDE  = 3  // 3-beides: Kerzen UND Pips muessen erfuellt sein
  };
enum ENUM_ABSTAND_L
  {
   ABL_GEMEINSAM = 0, // 0-wie die gemeinsame Einstellung
   ABL_KERZEN    = 1, // 1-nur Kerzen
   ABL_PIPS      = 2, // 2-nur Pips
   ABL_BEIDE     = 3  // 3-beides
  };

//--- V.46: Was nach einem Pivot-Bruch in der GEGENRICHTUNG geschieht.
enum ENUM_UMKEHR
  {
   UMK_AUS   = 1, // 1-aus: es bleibt beim Ausbruch in Bruchrichtung
   UMK_MARKT = 2, // 2-Marktorder, sobald der Kurs den Puffer jenseits des Pivots erreicht
   UMK_LIMIT = 3, // 3-Limit-Order in Gegenrichtung (Verkauf oben, Kauf unten)
   UMK_STOP  = 4  // 4-Stop-Order in Gegenrichtung
  };
enum ENUM_UMKEHR_L
  {
   UML_GEMEINSAM = 0, // 0-wie die gemeinsame Einstellung
   UML_AUS       = 1, // 1-aus
   UML_MARKT     = 2, // 2-Marktorder
   UML_LIMIT     = 3, // 3-Limit-Order
   UML_STOP      = 4  // 4-Stop-Order
  };
enum ENUM_UMKEHR_LAGE
  {
   UKL_AM    = 1, // 1-genau auf dem Pivot
   UKL_UEBER = 2, // 2-um den Abstand UEBER dem Pivot
   UKL_UNTER = 3  // 3-um den Abstand UNTER dem Pivot
  };
enum ENUM_AUSL_L
  {
   AUL_GEMEINSAM  = 0, // 0-wie die gemeinsame Einstellung
   AUL_BERUEHRUNG = 1, // 1-Auftrag liegt am Pivot und loest beim Beruehren aus
   AUL_SCHLUSS    = 2  // 2-erst wenn eine Kerze jenseits geschlossen hat
  };

//--- Wo genau der Auftrag relativ zum Pivot liegt.
enum ENUM_PIVOT_LAGE
  {
   PL_GENAU  = 1, // 1-genau auf dem Pivot
   PL_HINTER = 2, // 2-HINTER dem Pivot: beim Hoch darueber, beim Tief darunter
   PL_VOR    = 3  // 3-VOR dem Pivot: beim Hoch darunter, beim Tief darueber
  };

//--- WANN eingestiegen wird, sobald das Pivot erreicht ist.
enum ENUM_PIVOT_AUSL
  {
   PA_BERUEHRT = 1, // 1-beim Beruehren: der Auftrag liegt am Pivot und loest MITTEN in der Kerze aus
   PA_SCHLUSS  = 2  // 2-nach Kerzenschluss: erst wenn eine Kerze jenseits geschlossen hat, Einstieg zur naechsten Kerze
  };

//--- Woran ein Durchbruch gemessen wird.
enum ENUM_DB_MESSUNG
  {
   DB_DOCHT   = 1, // 1-Docht reicht: Hoch bzw. Tief war kurz jenseits, egal wo die Kerze schliesst
   DB_SCHLUSS = 2, // 2-Kerze SCHLIESST jenseits. Sie darf davor geoeffnet haben - gaengige Praxis, ab Werk
   DB_KOERPER = 3  // 3-GANZE Kerze jenseits: Eroeffnung UND Schluss. Die Ausbruchskerze selbst zaehlt dann meist nicht
  };

//--- Welche Seite(n) am Pivot belegt werden.
enum ENUM_PIVOT_SEITE
  {
   PS_BEIDE    = 1, // 1-beide Seiten. Der erste Treffer loescht den anderen Auftrag
   PS_RICHTUNG = 2, // 2-nur die Seite, die Auto_Richtung vorgibt
   PS_LONG     = 3, // 3-nur BUYSTOP ueber dem Pivot-Hoch
   PS_SHORT    = 4  // 4-nur SELLSTOP unter dem Pivot-Tief
  };

//--- Richtung JE LEITER. 0 = die gemeinsame Einstellung Auto_Richtung.
//--- Die Werte 1..11 entsprechen genau ENUM_RICHTUNG.
enum ENUM_LEITER_RICHTUNG
  {
   LR_GEMEINSAM   = 0,  // 0-wie gemeinsam (Auto_Richtung)
   LR_LONG        = 1,  // 1-nur Long - sperrt auch den SELL-Knopf dieser Leiter
   LR_SHORT       = 2,  // 2-nur Short - sperrt auch den BUY-Knopf dieser Leiter
   LR_WECHSEL     = 3,  // 3-abwechselnd
   LR_NACH_VERL   = 4,  // 4-Seite nach jedem Verlust wechseln
   LR_NACH_N      = 5,  // 5-Seite nach N Verlusten in Folge wechseln
   LR_MIT_KERZE   = 6,  // 6-Richtung der letzten Kerze
   LR_GEGEN_KERZE = 7,  // 7-gegen die letzte Kerze
   LR_EMA         = 8,  // 8-nach der EMA
   LR_VWAP        = 9,  // 9-nach dem VWAP
   LR_CROSS       = 10, // 10-EMA/VWAP-Kreuzung
   LR_PIVOT       = 11  // 11-Pivot-Ausbruch
  };

//--- Einstieg JE LEITER. 0 = die gemeinsame Einstellung Einstieg_Art.
enum ENUM_LEITER_EINSTIEG
  {
   LE_GEMEINSAM = 0, // 0-wie gemeinsam (Einstieg_Art)
   LE_MARKT     = 1, // 1-Marktorder
   LE_AUSBRUCH  = 2, // 2-Ausbruch mit Stop-Orders
   LE_ABPRALLER = 3  // 3-Abpraller mit Limit-Orders
  };

//--- Darf ein Slot nur in eine Richtung handeln?
//--- Damit laesst sich sauber trennen: Slot 1 nur Long, Slot 2 nur
//--- Short - dann kann man sich nicht vergreifen.
enum ENUM_SLOT_RICHTUNG
  {
   SR_BEIDE = 1, // 1-beide Richtungen erlaubt
   SR_LONG  = 2, // 2-nur Long
   SR_SHORT = 3  // 3-nur Short
  };

//--- In welche Richtung die AUTOMATIK einsteigt.
enum ENUM_RICHTUNG
  {
   RI_LONG      = 1, // 1-nur Long
   RI_SHORT     = 2, // 2-nur Short
   RI_WECHSEL   = 3, // 3-abwechselnd: jeder neue Trade auf die andere Seite
   RI_NACH_VERL = 4, // 4-Seite nach jedem VERLUST wechseln, nach Gewinn weiter wie bisher
   RI_NACH_N    = 5, // 5-Seite erst nach N Verlusten IN FOLGE wechseln (N = Auto_WechselNach)
   RI_MIT_KERZE = 6, // 6-Richtung der letzten geschlossenen Kerze (gruene Kerze = Long)
   RI_GEGEN_KERZE = 7, // 7-gegen die letzte Kerze (gruene Kerze = Short)
   RI_EMA       = 8, // 8-Kurs ueber der EMA = Long, darunter = Short
   RI_VWAP      = 9, // 9-Kurs ueber dem VWAP = Long, darunter = Short
   RI_CROSS     = 10, // 10-EMA gegen VWAP: EMA darueber = Long. Nur frische Kreuzungen (Auto_CrossMaxKerzen)
   RI_PIVOT     = 11  // 11-Pivot-Ausbruch: Schluss ueber dem letzten Pivot-Hoch = Long, unter dem Tief = Short
  };

//--- Wie wandert die Stufe weiter?
enum ENUM_AUTO_MODE
  {
   AM_RESET_WIN   = 1, // 1-Gewinn -> Stufe 1 | Verlust -> eine Stufe hoch (klassische Leiter)
   AM_DURCHLAUF   = 2, // 2-stur 1,2,3...N durch, Ergebnis egal, dann von vorn
   AM_AUSGLEICH   = 3, // 3-Ausgleich: die Stufe deckt das ECHTE Defizit des Durchgangs (empfohlen)
   AM_ANTI        = 4, // 4-Anti-Martingale: Gewinn -> hoch, Verlust -> zurueck auf Stufe 1
   AM_FEST        = 5  // 5-feste Stufe, kein Wechsel
  };

//--- Profit-Waechter
enum ENUM_TP_MODE
  {
   TPM_ALLES_DECK  = 1, // 1-Alles zu, sobald Defizit + Puffer gedeckt
   TPM_TEIL_DECK   = 2, // 2-Teil-Schluss: nur Deckung, Rest laeuft weiter
   TPM_TEIL_CAP    = 3, // 3-Teil-Schluss gedeckelt (Max % der Position)
   TPM_NUR_TP      = 4, // 4-nur fester TP, kein Zwischen-Schluss
   TPM_GESAMTZIEL  = 5  // 5-Gesamtziel: bei +X alles zu
  };

//--- Was passiert am Ende eines Durchgangs?
enum ENUM_CYCLE_END
  {
   CE_NEUE_RUNDE   = 1, // 1-neue Runde ab Stufe 1
   CE_PAUSE        = 2, // 2-Pause (EA stoppt)
   CE_STOP_RUNDEN  = 3, // 3-Stopp nach N Durchgaengen
   CE_STOP_GESAMT  = 4, // 4-Stopp bei Gesamtprofit >= X
   CE_STOP_TAG     = 5  // 5-Stopp bei Tagesprofit >= X
  };

//--- Woraus der Puffer ueber der reinen Deckung entsteht.
//--- Achtung: OHNE Puffer endet jeder Ausgleichs-Durchgang bei genau
//--- null - der Waechter schliesst ja, sobald das Defizit gedeckt ist.
//--- Der Puffer IST der Gewinn des Durchgangs. Option 3 bildet das
//--- Sheet exakt nach: dort ist der Gewinn je Durchgang konstant
//--- Stufe1 x R (bei 3333/13/1:2 sind das 17.21).
enum ENUM_PUFFER
  {
   PUF_BETRAG  = 1, // 1-fester Betrag in Kontowaehrung
   PUF_PROZENT = 2, // 2-Prozent des Defizits
   PUF_ZIEL    = 3  // 3-Zielgewinn der Leiter (Stufe1 x R)  wie im Sheet
  };

//--- Spread-Filter: welcher Satz gilt?
enum ENUM_SPREAD_PRESET
  {
   SPP_AUS   = 0, // 0-Filter aus, jeder Spread wird gehandelt
   SPP_AUTO  = 1, // 1-automatisch nach Symbolnamen (BTC / XAU / GBP)
   SPP_EIGEN = 2, // 2-eigener Wert (Spread_Eigen)
   SPP_BTC   = 3, // 3-Preset Bitcoin
   SPP_GBP   = 4, // 4-Preset GBPUSD
   SPP_GOLD  = 5  // 5-Preset Gold
  };

//--- Einheit eines Spread-Wertes. Points ist der rohe Broker-Wert,
//--- Pips beruecksichtigt die dritte bzw. fuenfte Nachkommastelle.
enum ENUM_SPREAD_UNIT
  {
   SPU_POINTS = 1, // 1-Points (roher Wert, wie MODE_SPREAD)
   SPU_PIPS   = 2  // 2-Pips
  };

//--- Worauf sich der Kapital-Stop bezieht.
enum ENUM_STOP_BASIS
  {
   SB_KAPITAL = 1, // 1-Initial Capital der Leiter (wie im Manager)
   SB_KONTO   = 2  // 2-Kontostand beim Start des EA
  };

//--- Einheit fuer Ziel- und Grenzangaben
enum ENUM_UNIT
  {
   UNIT_GELD    = 1, // 1-Betrag in Kontowaehrung
   UNIT_PROZENT = 2  // 2-Prozent
  };

//--- Verhalten, wenn das errechnete Lot unter dem Broker-Minimum liegt
enum ENUM_MINLOT
  {
   ML_BLOCK     = 1, // 1-Trade blockieren + Meldung
   ML_WARN      = 2, // 2-mit Min-Lot handeln + Warnung (Risiko steigt)
   ML_AUF       = 3, // 3-auf Min-Lot aufrunden (still)
   ML_AB        = 4, // 4-abrunden; wird es 0 dann blockieren
   ML_SL_WEIT   = 5  // 5-SL weiten, bis der Betrag mit Min-Lot passt
  };

//--- Zeiteinheit fuer ATR und Kerzen (unabhaengig vom Chart)
enum ENUM_ATR_TF
  {
   ATF_CHART = 0,    // 0-wie der Chart
   ATF_M1    = 1,    // 1-M1
   ATF_M5    = 5,    // 2-M5
   ATF_M15   = 15,   // 3-M15
   ATF_M30   = 30,   // 4-M30
   ATF_H1    = 60,   // 5-H1
   ATF_H4    = 240,  // 6-H4
   ATF_D1    = 1440  // 7-D1
  };

//--- Woran haengt der Stop-Loss?
enum ENUM_SL_SRC
  {
   SLS_ATR      = 1, // 1-Vielfaches des ATR
   SLS_PIPS     = 2, // 2-feste Pips
   SLS_KERZE    = 3, // 3-an der letzten Gegenkerze
   SLS_SWING    = 4, // 4-Swing-Tief/Hoch der letzten N Kerzen
   SLS_EINSTIEG = 5, // 5-Tief/Hoch der Einstiegskerze
   SLS_TF_KERZE = 6, // 6-Tief/Hoch einer Kerze aus einem ANDEREN Timeframe
   SLS_WEITEST  = 7  // 7-der weiteste aus Swing, Einstiegskerze und ATR
  };

//--- Wie geht es nach einem Trade weiter, wenn die Stufe von Hand
//--- verstellt wurde?
enum ENUM_STUFEN_FOLGE
  {
   SF_DEFIZIT    = 1, // 1-Defizit entscheidet: die Stufe, die es deckt (empfohlen)
   SF_HAND       = 2, // 2-der Hand folgen: von der gehandelten Stufe aus weiter
   SF_LOGISCH    = 3, // 3-bei der eigenen Rechnung bleiben
   SF_EINMAL     = 4, // 4-Handwahl gilt EINMAL, danach weiter wie geplant (Defizit bleibt stehen)
   SF_DECKEL     = 5, // 5-der Hand folgen, aber hoechstens logische Stufe + Max_Stufensprung
   SF_NUR_HOEHER = 6  // 6-wie 1, aber die Stufe sinkt innerhalb eines Durchgangs nie
  };

//--- Eine Stufe schliesst im PLUS, deckt das Defizit aber nicht ganz
//--- (SL im Gewinn nachgezogen oder von Hand geschlossen). Nur AutoModus 3.
enum ENUM_PLUSSTOP
  {
   PSR_GLEICH   = 1, // 1-gleiche Stufe, Restdefizit bleibt offen (empfohlen)
   PSR_STUFE1   = 2, // 2-zurueck auf Stufe 1, Restdefizit abschreiben
   PSR_UEBER_VL = 3  // 3-Stufe 1 nur, wenn der Gewinn den letzten Verlust uebersteigt, sonst wie 1
  };

//--- SL von Hand verschieben.
enum ENUM_SL_HAND
  {
   SLH_GESPERRT = 1, // 1-gesperrt: jede Aenderung wird zurueckgesetzt, beide Richtungen
   SLH_ENGER    = 2, // 2-nur enger ziehen erlaubt, wie die SL-Rueckholung im Manager
   SLH_FREI     = 3  // 3-frei: der EA laesst den SL in Ruhe
  };

//--- Woher das Kapital der Leiter kommt.
enum ENUM_KAPITAL_QUELLE
  {
   KQ_KONTO = 1, // 1-use account balance (Kontostand)
   KQ_FEST  = 2  // 2-use fixed capital (Eingabe Kapital)
  };

//--- Bezug der harten Overshoot-Notbremse.
enum ENUM_OS_HART
  {
   OSH_PIPS = 1, // 1-feste Pips
   OSH_R    = 2  // 2-Vielfaches von 1 R (die SL-Strecke)
  };

//--- Wie die Richtung in Meldungen und im Panel steht.
enum ENUM_TEXT_RICHTUNG
  {
   TR_LONGSHORT = 1, // 1-LONG / SHORT
   TR_BUYSELL   = 2  // 2-BUY / SELL
  };

//--- In welcher Reihenfolge die Chart-Grafik entsteht. MT4 kennt keine
//--- Ebenen: was ZULETZT angelegt wird, liegt OBEN. Der Modus bestimmt
//--- also schlicht, wer zuletzt drankommt.
enum ENUM_EBENEN
  {
   EB_STANDARD = 1, // 1-Standard: EMA und VWAP hinten, davor Kursmarken, Signale, R-Level, Sweeps, Extrempunkte
   EB_SIGNALE  = 2, // 2-Signale und R-Level ganz vorn
   EB_MARKEN   = 3, // 3-Kursmarken ganz vorn
   EB_EIGEN    = 4  // 4-eigene Reihenfolge: die Zahlen Ebene_* gelten
  };

//--- Womit BUY und SELL eroeffnen. Umschaltbar ueber die Knoepfe
//--- M, L und K unter dem Stufenblock.
enum ENUM_ORDER_ART
  {
   OA_MARKT = 1, // 1-M: Marktorder, sofort zum Kurs
   OA_LIMIT = 2, // 2-L: Limit-Auftrag im eingestellten Abstand
   OA_KERZE = 3  // 3-K: warten auf das naechste Kerzen-Open
  };

//--- Beschriftung dieser drei Knoepfe.
enum ENUM_ORDER_KTEXT
  {
   OKT_KURZ = 1, // 1-kurz: M / L / K
   OKT_LANG = 2  // 2-lang: MARKET / LIMIT / KERZE
  };

//--- Worauf sich die Prozentzahl hinter "-Heute:" bezieht.
enum ENUM_HEUTE_BEZUG
  {
   HB_ZIEL    = 1, // 1-vom Tagesziel: 21 von 20 sind 105 %
   HB_KAPITAL = 2, // 2-vom Leiterkapital
   HB_KONTO   = 3  // 3-vom Kontostand
  };

//--- Welche Kerze eine Messung nimmt.
enum ENUM_KERZE_SCHICHT
  {
   KSH_LAUFEND     = 0, // 0-laufende Kerze (bewegt sich noch)
   KSH_GESCHLOSSEN = 1  // 1-letzte geschlossene Kerze (empfohlen)
  };

//--- V.41: Was der SL nach dem Einstieg tut (nur SL-Quelle 1).
enum ENUM_SL_FOLGE
  {
   SAF_BLEIBT = 1, // 1-bleibt: der SL steht, wie er beim Einstieg gerechnet wurde
   SAF_FOLGT  = 2  // 2-folgt dem laufenden ATR, am Einstieg verankert (wie Manager V.241 Modus 2)
  };
//--- V.47: Teilschluss einer BE-Stufe - Prozent der Position oder feste Lots (Manager: ENUM_PARTIAL_TYPE2).
enum ENUM_TEIL_ART
  {
   TA_PROZENT = 0, // 0-Prozent der offenen Position (20 = 20 %)
   TA_LOT     = 1  // 1-feste Lotgroesse (z.B. 0.02)
  };

//--- V.47: Woran haengt der Ausloeser einer Teilprofit-Stufe? (Manager: ENUM_PT_TRIG)
enum ENUM_PT_AUSL
  {
   PTA_PIPS = 0, // 0-Gewinn in Pips
   PTA_R    = 1, // 1-Gewinn als Vielfaches von 1 R
   PTA_GELD = 2  // 2-Gewinn in Kontowaehrung
  };

//--- V.47: Wieviel schliesst eine Teilprofit-Stufe? (Manager: ENUM_PT_CLOSE)
enum ENUM_PT_MENGE
  {
   PTM_PROZ_START = 0, // 0-Prozent der Startgroesse (10 x 10 % = ganze Position)
   PTM_PROZ_REST  = 1, // 1-Prozent vom Rest (wie die BE-Stufen)
   PTM_LOT        = 2  // 2-feste Lots
  };

//--- V.47: Wohin der SL eines Freilaeufers gezogen wird.
enum ENUM_FREI_SL
  {
   FSL_BE    = 1, // 1-Break-Even plus Puffer (BE_Puffer_BTC/Gold/Pips)
   FSL_R     = 2  // 2-Gewinn sichern: Einstieg plus Frei_SL_R x 1 R
  };

//--- V.47: Worauf sich ein Tagesziel in Prozent bezieht.
enum ENUM_ZIEL_BEZUG
  {
   ZB_START = 1, // 1-Kontostand beim EA-Start (wie bis V.46)
   ZB_TAG   = 2  // 2-Kontostand zu Beginn des jeweiligen Handelstages
  };

//--- V.48: Richtungsfilter - mit dem Trend oder dagegen.
enum ENUM_FILT_MODUS
  {
   FM_TREND = 1, // 1-mit dem Trend
   FM_GEGEN = 2  // 2-gegen den Trend (Rueckkehr zum Mittel)
  };

//--- V.48: Methoden des Tagestrend-Filters (Vorbild xBest A+B+C).
enum ENUM_TAG_METHODE
  {
   TGM_KEINE     = 0, // 0-keine
   TGM_TAGESOPEN = 1, // 1-Tages-Open
   TGM_VORTAG    = 2, // 2-Vortages-Close
   TGM_MA        = 3  // 3-MA auf hoeherem Zeitrahmen
  };

//--- V.48: Wie die Methoden des Tagestrends verknuepft werden.
enum ENUM_VERKNUEPF
  {
   VK_UND  = 1, // 1-UND: alle muessen zustimmen
   VK_ODER = 2  // 2-ODER: eine reicht
  };

//--- V.48: Einheit fuer Abstaende im Schutz-Filter.
enum ENUM_FILT_EINHEIT
  {
   FE_PIPS = 1, // 1-Pips
   FE_ATR  = 2  // 2-ATR
  };

//--- V.49: Messmethode des Filters "Anteil gruen/rot".
enum ENUM_ANTEIL_METHODE
  {
   AM_ANZAHL  = 1, // 1-Anzahl gruener/roter Kerzen
   AM_KOERPER = 2, // 2-Kerzenkoerper (Qstick)
   AM_DRUCK   = 3, // 3-Kauf-/Verkaufsdruck mit Dochten
   AM_BOP     = 4  // 4-Balance of Power
  };

//--- V.49: Wie der Abstand fuer Mean Reversion gemessen wird.
enum ENUM_MR_MESSART
  {
   MR_ATR     = 1, // 1-in ATR (Keltner)
   MR_STDABW  = 2, // 2-in Standardabweichungen (Bollinger)
   MR_PROZENT = 3, // 3-in Prozent (Envelope)
   MR_CCI     = 4  // 4-CCI
  };

//--- V.49: Welche Serie eine laengere Pause ausloest.
enum ENUM_SERIE_ART
  {
   SA_VERLUSTE = 1, // 1-Verluste in Folge
   SA_GEWINNE  = 2, // 2-Gewinne in Folge
   SA_BEIDE    = 3  // 3-beides
  };


//--- V.50: Womit die Marktphase gemessen wird (Filter 14).
enum ENUM_PHASE_METHODE
  {
   PM_KEINE     = 0,  // 0-keine (diese Messung aus)
   PM_ADX       = 1,  // 1-ADX Trendstaerke (Wilder)
   PM_CHOP      = 2,  // 2-Choppiness Index (hoch = seitwaerts)
   PM_ER        = 3,  // 3-Effizienz-Verhaeltnis (Kaufman, 0-100)
   PM_R2        = 4,  // 4-R-Quadrat der Regression (0-100)
   PM_ATRVERH   = 5,  // 5-ATR kurz gegen ATR lang in %
   PM_BBBREITE  = 6,  // 6-Bollinger-Bandbreite in % vom Kurs
   PM_KANAL     = 7,  // 7-Kanalbreite (Hoch-Tief) in ATR
   PM_AUTOKORR  = 8,  // 8-Autokorrelation der Kursschritte (-100..+100)
   PM_VARVERH   = 9,  // 9-Varianz-Verhaeltnis in % (Hurst-Verwandter)
   PM_STEIGUNG  = 10  // 10-Steigung der Regression in % ATR je Kerze
  };

//--- V.50: Wie der Messwert mit der Schwelle verglichen wird.
enum ENUM_PHASE_VGL
  {
   PV_MEHR    = 1, // 1-Messwert MEHR als die Schwelle
   PV_WENIGER = 2  // 2-Messwert WENIGER als die Schwelle
  };

//--- V.41: Glaettung des ATR, wie im Manager V.241.
enum ENUM_ATR_GLAETTUNG
  {
   AG_WILDER = 1, // 1-Wilder (Standard-ATR, wie iATR)
   AG_SMA    = 2, // 2-einfacher Durchschnitt (SMA)
   AG_EMA    = 3  // 3-exponentieller Durchschnitt (EMA)
  };

//--- Die wievielte Gegenkerze der Kerzen-SL nimmt.
enum ENUM_GEGENKERZE
  {
   GGK_1 = 1, // 1-die naechste Gegenkerze
   GGK_2 = 2, // 2-die davor
   GGK_3 = 3, // 3-die dritte
   GGK_4 = 4, // 4-die vierte
   GGK_5 = 5  // 5-die fuenfte
  };

//--- Eine einzelne Linie vor oder hinter den Kerzen. Die Werte bleiben
//--- -1 / 0 / 1 wie bisher, damit MA_BackOf() unveraendert rechnet.
enum ENUM_MA_EBENE
  {
   MAEB_GEMEINSAM = -1, // 1-wie der gemeinsame Schalter MA_Background
   MAEB_VOR       = 0,  // 2-VOR den Kerzen
   MAEB_HINTER    = 1   // 3-HINTER den Kerzen
  };

//--- Welche der zehn Linien MA01 bis MA10.
enum ENUM_MA_LINIE
  {
   MLIN_1  = 1, // 1-Linie 1 (MA01)
   MLIN_2  = 2, // 2-Linie 2 (MA02)
   MLIN_3  = 3, // 3-Linie 3 (MA03)
   MLIN_4  = 4, // 4-Linie 4 (MA04)
   MLIN_5  = 5, // 5-Linie 5 (MA05)
   MLIN_6  = 6, // 6-Linie 6 (MA06)
   MLIN_7  = 7, // 7-Linie 7 (MA07)
   MLIN_8  = 8, // 8-Linie 8 (MA08)
   MLIN_9  = 9, // 9-Linie 9 (MA09)
   MLIN_10 = 10  // 10-Linie 10 (MA10)
  };

//--- Wieviele Durchbrueche am Pivot noetig sind. Der Code zaehlt
//--- beliebig viele, das Dropdown reicht bis 10.
enum ENUM_DURCHBRUECHE
  {
   PDB_1  = 1, // 1-der erste Durchbruch zaehlt
   PDB_2  = 2, // 2-erst nach einem Fehlausbruch
   PDB_3  = 3, // 3-erst nach zwei Fehlausbruechen
   PDB_4  = 4, // 4-erst nach drei Fehlausbruechen
   PDB_5  = 5, // 5-erst nach vier Fehlausbruechen
   PDB_6  = 6, // 6-erst nach fuenf Fehlausbruechen
   PDB_7  = 7, // 7-erst nach sechs Fehlausbruechen
   PDB_8  = 8, // 8-erst nach sieben Fehlausbruechen
   PDB_9  = 9, // 9-erst nach acht Fehlausbruechen
   PDB_10 = 10  // 10-erst nach neun Fehlausbruechen
  };

//--- Was vom MT4-eigenen Pfeilwerk weggeraeumt wird.
enum ENUM_MARKER_MODUS
  {
   MKA_AUS    = 1, // 1-aus: nichts wird weggeraeumt
   MKA_STRICH = 2, // 2-nur die SL- und TP-Striche, der Eroeffnungspfeil bleibt
   MKA_ALLES  = 3  // 3-alles zum Ticket: Eroeffnungspfeil, SL/TP-Striche, Schliesspfeil
  };

//--- Wann aus einer VWAP-Vorwarnung ein Einstieg wird.
enum ENUM_VWS_EINSTIEG
  {
   VWSE_STANDARD     = 1, // 1-ab der Kerze nach der Vorwarnung der erste Schluss zurueck; auf der Vorwarnkerze selbst nur mit Docht-Durchstich (Hammer)
   VWSE_NACH_SCHLUSS = 2, // 2-nur nach einem Schluss auf der anderen Seite des VWAP
   VWSE_JEDER        = 3  // 3-jeder Schluss auf der richtigen Seite nach der Vorwarnung, auch dieselbe Kerze
  };

//--- Wo die zweite Spalte im Dashboard steht.
enum ENUM_SPALTE2
  {
   S2M_FEST_ALLE = 1, // 1-immer an derselben Stelle: gemessen ueber ALLE Bloecke, auch zugeklappte
   S2M_OFFENE    = 2, // 2-passt sich an: gemessen nur ueber die aufgeklappten Bloecke
   S2M_PIXEL     = 3  // 3-feste Pixelwerte aus Dashboard_Spalte2X und Dashboard_Wert2X
  };

//--- Wie die Betraege in den Stufenknoepfen stehen.
enum ENUM_KNOPF_ZAHL
  {
   KZ_ZWEI = 1, // 1-mit zwei Nachkommastellen: 1:8.82/17.64
   KZ_GANZ = 2  // 2-ganze Zahlen, gerundet: 1:9/18
  };

//--- Sicherung der laufenden Stufe gegen den vorigen Verlust.
enum ENUM_SICHERUNG
  {
   SICH_AUS        = 1, // 1-aus
   SICH_SCHLIESSEN = 2, // 2-schliessen, sobald der Gewinn Basis + Aufschlag erreicht
   SICH_SL         = 3  // 3-SL nachziehen: ein Stopp bringt Basis + Aufschlag, der Trade laeuft weiter
  };

//--- Wogegen gesichert wird.
enum ENUM_SICH_BASIS
  {
   SIB_LETZTER = 1, // 1-der letzte Verlust
   SIB_DEFIZIT = 2  // 2-alle Verluste des Durchgangs (das Defizit)
  };

//--- Wann wird beim Stufenwechsel nachgefragt?
enum ENUM_FRAGE_STUFE
  {
   FS_NIE       = 1, // 1-nie fragen
   FS_ABWEICHEN = 2, // 2-nur wenn die Stufe von der logischen abweicht
   FS_IMMER     = 3  // 3-immer fragen
  };

//--- Woran haengt der VWAP-Neustart?
enum ENUM_VWAP_RESET
  {
   VWR_TAG     = 1, // 1-taeglich (neuer Handelstag)
   VWR_WOCHE   = 2, // 2-woechentlich
   VWR_MONAT   = 3, // 3-monatlich
   VWR_STUNDE  = 4, // 4-ab einer festen Stunde
   VWR_ROLLEND = 5  // 5-rollend ueber N Kerzen, kein Neustart
  };

//--- Welcher Kurs geht in den VWAP ein?
enum ENUM_VWAP_PREIS
  {
   VWP_TYPISCH  = 1, // 1-typisch (H+T+S)/3
   VWP_GEWICHT  = 2, // 2-gewichtet (H+T+S+S)/4
   VWP_MEDIAN   = 3, // 3-Median (H+T)/2
   VWP_SCHLUSS  = 4, // 4-Schlusskurs
   VWP_EROEFF   = 5  // 5-Eroeffnung
  };

//--- Ankerpunkt beim Kerzen-SL
enum ENUM_ANCHOR
  {
   ANC_DOCHT   = 1, // 1-Docht (Tief/Hoch)
   ANC_KOERPER = 2  // 2-Kerzenkoerper (Open/Close)
  };

//--- EMA-Presets. Der Knopf EMA im Panel schaltet sie durch.
enum ENUM_EMA_PRESET
  {
   EP_EMA8   = 1, // 1-EMA 8 weiss (die Handels-EMA)
   EP_5813   = 2, // 2-5/8/13 rot, blau, lila (wie im Manager)
   EP_2150   = 3, // 3-21/50/200 gelb, grau, orange
   EP_FIBO   = 4, // 4-Fibonacci 5/8/13/21/34/55/89/144/233/377
   EP_EIGENE = 5  // 5-eigene: MA-Linie 1 bis 10 aus den Eingaben
  };

//--- Farbe der EMA-Linien bei Preset 1 bis 4.
enum ENUM_EMA_FARBE
  {
   EF_FEST     = 1, // 1-feste Farben
   EF_KURS     = 2, // 2-nach Kurslage: Kurs darueber gruen, darunter rot
   EF_RICHTUNG = 3  // 3-nach Richtung der Linie: steigt gruen, faellt rot
  };

//--- AUFZAEHLUNGEN DER CHART-GRAFIK AUS DEM MANAGER V.241
enum ENUM_SIG_CROSS
  {
   SIGX_NONE       = 0, // -0- Keine Kreuzung noetig, nur der Kerzenschluss zaehlt
   SIGX_FAST_SLOW  = 1, // -1- Die schnelle kreuzt die langsame (5 kreuzt 8) - die Regel aus dem Video
   SIGX_FAST_TREND = 2, // -2- Die schnelle kreuzt die dritte (5 kreuzt 13)
   SIGX_SLOW_TREND = 3, // -3- Die langsame kreuzt die dritte (8 kreuzt 13)
   SIGX_ALIGNED    = 4, // -4- Alle drei richten sich aus (5>8>13), Signal beim ersten Mal
   SIGX_PIERCE     = 5, // -5- Durchschlagskerze: eine Kerze geht durch alle Linien und schliesst dahinter
   SIGX_ANY        = 6  // -6- Kreuzung ODER Durchschlagskerze - beides gibt ein Signal
  };

enum ENUM_SIG_CLOSE
  {
   SIGC_OFF       = 0, // -0- Egal, der Kerzenschluss wird nicht geprueft
   SIGC_FAST      = 1, // -1- Ueber (bzw. unter) der schnellen Linie
   SIGC_FAST_SLOW = 2, // -2- Ueber der schnellen UND der langsamen
   SIGC_ALL3      = 3  // -3- Ueber allen drei Linien - die Regel aus dem Video
  };

enum ENUM_SIG_OFF
  {
   SIGOFF_PIPS = 0, // -0- Feste Pips (Sig_OffsetPips)
   SIGOFF_ATR  = 1, // -1- Vielfaches des ATR - passt sich jedem Symbol an
   SIGOFF_PCT  = 2  // -2- Prozent der Spanne dieser Kerze (Hoch minus Tief)
  };

enum ENUM_SIG_FILT
  {
   SIGF_CLOSE = 0, // -0- Der Schlusskurs der Signalkerze
   SIGF_FAST  = 1, // -1- Die schnelle Signallinie
   SIGF_ALL3  = 2  // -2- Alle drei Signallinien muessen auf der Seite liegen
  };

enum ENUM_SIG_SLOPE
  {
   SIGSL_OFF  = 0, // -0- Aus, die Neigung der Linien wird nicht geprueft
   SIGSL_DIR  = 1, // -1- Die Linie muss in Signalrichtung zeigen (steigt bei Long)
   SIGSL_TURN = 2  // -2- U-Turn: die Linie lief vorher gegenlaeufig UND hat gedreht
  };

enum ENUM_SIG_RULE
  {
   SIGR_SIMPLE = 0, // -0- Die einfachen Schalter darueber (UseTrendLine, RequireClose, CloseVsAll)
   SIGR_DETAIL = 1, // -1- Die genauen Regeln darunter (Sig_CrossMode und Sig_CloseMode)
   SIGR_BODY   = 2  // -2- Nur der Kerzenschluss ueber bzw. unter EINER Linie (Sig_Body_Line)
  };

enum ENUM_LVL_SPAN
  {
   LVLS_FULL   = 0, // -0- Ueber die ganze Chartbreite
   LVLS_PERIOD = 1  // -1- Nur ueber die Periode, zu der sie gehoert
  };

enum ENUM_MA_ORDER
  {
   MAO_FAST_FRONT = 0, // -0- Nach Nummer: Linie 1 oben, Linie 10 ganz hinten
   MAO_SLOW_FRONT = 1, // -1- Nach Nummer: Linie 10 oben, Linie 1 ganz hinten
   MAO_SLOWPER_BACK = 2, // -2- Nach Periode: die langsamste ganz hinten, die schnellste vorn
   MAO_FASTPER_BACK = 3, // -3- Nach Periode: die schnellste ganz hinten, die langsamste vorn
   MAO_LIST         = 4  // -4- Feste Reihenfolge aus dem Feld Layer_MA_List
  };

enum ENUM_MA_DRAW
  {
   MAD_HLINE = 0, // -0- Waagerechte Linie auf dem aktuellen Wert (1 Objekt je Linie)
   MAD_CURVE = 1  // -1- Echte Kurve aus Segmenten (viele Objekte, nur mit Bedacht)
  };

enum ENUM_MA_TF
  {
   MATF_CURRENT = 0,     // -Chart- Zeitrahmen des Charts
   MATF_M1  = 1,     // -M1- 1 Minute
   MATF_M5  = 5,     // -M5- 5 Minuten
   MATF_M15 = 15,    // -M15- 15 Minuten
   MATF_M30 = 30,    // -M30- 30 Minuten
   MATF_H1  = 60,    // -H1- 1 Stunde
   MATF_H4  = 240,   // -H4- 4 Stunden
   MATF_D1  = 1440,  // -D1- 1 Tag
   MATF_W1  = 10080, // -W1- 1 Woche
   MATF_MN1 = 43200  // -MN1- 1 Monat
  };

enum ENUM_SWP_BOX
  {
   SWPB_FULL     = 0, // -0- Ganze Kerze: vom Hoch bis zum Tief
   SWPB_WICK     = 1, // -1- Docht auf der Sweep-Seite: beim geholten HOCH der obere, beim geholten TIEF der untere
   SWPB_BODY     = 2, // -2- Nur der Kerzenkoerper: von der Eroeffnung bis zum Schluss
   SWPB_ZONE     = 3, // -3- Sweep-Zone AUSSEN: vom abgeholten Niveau bis zur Spitze
   SWPB_WICK_OPP = 4, // -4- Docht auf der Gegenseite: beim geholten HOCH der untere, beim geholten TIEF der obere
   SWPB_ZONE_IN  = 5, // -5- Sweep-Zone INNEN: vom abgeholten Niveau zum anderen Ende der Kerze
   SWPB_ZONE_CLS = 6  // -6- Vom abgeholten Niveau bis zum Schlusskurs der Sweep-Kerze
  };

enum ENUM_SWP_KEEP
  {
   SWPK_NEW     = 0, // -0- Die neuesten: was zuletzt passiert ist
   SWPK_EXTREME = 1, // -1- Die extremsten: bei Hochs die hoechsten Niveaus, bei Tiefs die tiefsten
   SWPK_OVER    = 2  // -2- Die groesste Uebertreibung: wo der Docht am weitesten ueber das Niveau hinausging
  };

enum ENUM_XTR_BOX
  {
   XTRB_FULL     = 0, // -0- Ganze Kerze: vom Hoch bis zum Tief
   XTRB_WICK_UP  = 1, // -1- Immer der OBERE Docht, bei Hoch und Tief gleich
   XTRB_WICK_DN  = 2, // -2- Immer der UNTERE Docht, bei Hoch und Tief gleich
   XTRB_BODY     = 3, // -3- Nur der Kerzenkoerper: von der Eroeffnung bis zum Schluss
   XTRB_WICK_EXT = 4, // -4- Der Docht zur Extremseite: beim HOCH der obere, beim TIEF der untere
   XTRB_WICK_OPP = 5, // -5- Der Docht zur Gegenseite: beim HOCH der untere, beim TIEF der obere
   XTRB_ATR      = 6  // -6- Feste Hoehe ab der Spitze nach innen, in ATR (Xtr_BoxHeightATR)
  };

enum ENUM_XTR_ARW
  {
   XTRA_TOUCH   = 0, // -0- Angetippt und abgelehnt: DIESELBE Kerze taucht ein und schliesst wieder draussen
   XTRA_REJECT  = 1, // -1- Abgelehnt nach Schluss: beim HOCH Schluss UNTER der Box, beim TIEF Schluss UEBER der Box
   XTRA_BREAK   = 2, // -2- Ausbruch nach Schluss: beim HOCH Schluss UEBER der Box, beim TIEF Schluss DARUNTER
   XTRA_TIP     = 3, // -3- Jenseits der Spitze: Schluss ueber dem Hoch bzw. unter dem Tief der Extremkerze
   XTRA_REENTRY = 4  // -4- Verlassen nach dem Eintauchen: die Kerze DAVOR war drin, diese schliesst wieder draussen
  };

enum ENUM_XTR_ENT
  {
   XTRE_WICK  = 0, // -0- Der Docht genuegt: die Kerze muss die Zone nur beruehrt haben
   XTRE_BODY  = 1, // -1- Der Koerper muss hinein: Eroeffnung oder Schluss liegt in der Zone
   XTRE_CLOSE = 2  // -2- Der Schlusskurs muss in der Zone liegen
  };

enum ENUM_XTR_EXT
  {
   XTRX_CLOSE  = 0, // -0- Der Schlusskurs liegt draussen
   XTRX_BODY   = 1, // -1- Der ganze Koerper liegt draussen
   XTRX_CANDLE = 2  // -2- Die ganze Kerze inklusive Docht liegt draussen
  };

enum ENUM_XTR_INV
  {
   XTRI_NEVER     = 0, // -0- Nie, die Box laeuft weiter
   XTRI_THROUGH   = 1, // -1- Eine Kerze schliesst KOMPLETT durch die Box hindurch
   XTRI_BODY_DEEP = 2, // -2- Der Koerper dringt tiefer als erlaubt in die Box (Xtr_InvalidBodyPct)
   XTRI_WICK_DEEP = 3  // -3- Der Docht dringt tiefer als erlaubt in die Box (Xtr_InvalidWickPct)
  };

enum ENUM_XTR_SCOPE
  {
   XTRS_AFTER = 0, // -0- Nur nach der Extremkerze
   XTRS_ALL   = 1  // -1- Im ganzen Rueckblick, also auch davor
  };

enum ENUM_XTR_PICK
  {
   XTRP_NEW     = 0, // -0- Die neuesten
   XTRP_FIRST   = 1, // -1- Die ersten, also die dichtesten an der Extremkerze
   XTRP_EXTREME = 2, // -2- Die extremsten Kerzen: beim HOCH die hoechsten, beim TIEF die tiefsten
   XTRP_REJECT  = 3  // -3- Die deutlichste Abweisung: der Schluss lag am weitesten ausserhalb der Box
  };

enum ENUM_SWP_END
  {
   SWPE_NEVER  = 0, // -0- Nie, die Box laeuft bis zur aktuellen Kerze weiter
   SWPE_BREAK  = 1, // -1- Sobald eine Kerze jenseits des Niveaus SCHLIESST
   SWPE_BARS   = 2, // -2- Nach einer festen Zahl Kerzen
   SWPE_EXCEED = 3  // -3- Sobald die Spitze der Sweep-Kerze ueberboten wird
  };

enum ENUM_SWP_SWING
  {
   SWPS_1  = 1,  // -1- Eine Kerze je Seite (viele, kleine Swings)
   SWPS_2  = 2,  // -2- Zwei
   SWPS_3  = 3,  // -3- Drei
   SWPS_4  = 4,  // -4- Vier
   SWPS_5  = 5,  // -5- Fuenf
   SWPS_8  = 8,  // -8- Acht
   SWPS_10 = 10  // -10- Zehn (nur die grossen Swings)
  };

enum ENUM_SWP_SCAN
  {
   SWPSC_100  = 100,  // -100- 100 Kerzen
   SWPSC_200  = 200,  // -200- 200 Kerzen
   SWPSC_300  = 300,  // -300- 300 Kerzen
   SWPSC_500  = 500,  // -500- 500 Kerzen
   SWPSC_1000 = 1000  // -1000- 1000 Kerzen
  };

enum ENUM_SIG_OSMA
  {
   SIGOS_NORMAL   = 0, // -0- Normal: Kauf nur UEBER, Verkauf nur UNTER der Mittellinie
   SIGOS_REVERSE  = 1, // -1- Umgekehrt: Kauf nur UNTER, Verkauf nur UEBER der Mittellinie
   SIGOS_DIR      = 2, // -2- Richtung: Kauf wenn der OsMA STEIGT, Verkauf wenn er FAELLT (Seite egal)
   SIGOS_BOTH     = 3, // -3- Seite UND Richtung: ueber der Mittellinie UND steigend
   SIGOS_REV_BOTH = 4, // -4- Fruehe Drehung: Kauf UNTER der Mittellinie und schon wieder STEIGEND
   SIGOS_CROSS    = 5, // -5- Nulldurchgang: der OsMA kreuzt genau auf dieser Kerze die Mittellinie
   SIGOS_TURN     = 6, // -6- U-Turn: der OsMA lief gegenlaeufig und dreht auf dieser Kerze
   SIGOS_DIVERGE  = 7  // -7- Divergenz: der Kurs macht ein neues Extrem, der OsMA nicht mehr mit
  };

enum ENUM_SIG_THIN
  {
   SIGTH_OFF     = 0, // -0- Aus, jedes Signal bekommt seinen Pfeil
   SIGTH_LAST    = 1, // -1- Nur die zeitlich letzten der Traube behalten
   SIGTH_EXTREME = 2, // -2- Nur die extremsten behalten (Kauf: die tiefsten, Verkauf: die hoechsten)
   SIGTH_TREND   = 3, // -3- Treppe MIT dem Trend: jeder Pfeil weiter in Signalrichtung als der davor
   SIGTH_BETTER  = 4  // -4- Treppe GEGEN den Trend: jeder Pfeil guenstiger als der davor
  };

enum ENUM_SIG_KEEP
  {
   SIGK_1  = 1,  // -1- Einer
   SIGK_2  = 2,  // -2- Zwei
   SIGK_3  = 3,  // -3- Drei
   SIGK_4  = 4,  // -4- Vier
   SIGK_5  = 5,  // -5- Fuenf
   SIGK_6  = 6,  // -6- Sechs
   SIGK_8  = 8,  // -8- Acht
   SIGK_10 = 10  // -10- Zehn
  };

enum ENUM_SIG_WIN
  {
   SIGW_OFF = 0,  // -0- Aus, erst das Gegensignal beendet die Traube
   SIGW_2   = 2,  // -2- Nach 2 Kerzen
   SIGW_3   = 3,  // -3- Nach 3 Kerzen
   SIGW_5   = 5,  // -5- Nach 5 Kerzen
   SIGW_8   = 8,  // -8- Nach 8 Kerzen
   SIGW_10  = 10, // -10- Nach 10 Kerzen
   SIGW_15  = 15, // -15- Nach 15 Kerzen
   SIGW_20  = 20, // -20- Nach 20 Kerzen
   SIGW_30  = 30, // -30- Nach 30 Kerzen
   SIGW_50  = 50, // -50- Nach 50 Kerzen
   SIGW_100 = 100 // -100- Nach 100 Kerzen
  };

enum ENUM_OSP_LINE
  {
   OSPL_SOLID = 0, // -0- Durchgezogen
   OSPL_DASH  = 1, // -1- Gestrichelt
   OSPL_DOT   = 2  // -2- Gepunktet
  };

enum ENUM_RRL_EXT
  {
   RREX_FIXED = 0, // -0- Feste Zahl Kerzen ab dem Signal
   RREX_NOW   = 1, // -1- Bis zur laufenden Kerze
   RREX_PLUS  = 2  // -2- Bis zur laufenden Kerze und die Zahl darunter noch weiter
  };

enum ENUM_RRL_SL
  {
   RRSL_CANDLE = 0, // -0- Docht der Signalkerze: beim Kauf ihr Tief, beim Verkauf ihr Hoch
   RRSL_SWING  = 1, // -1- Extrem der letzten Kerzen ab dem Signal
   RRSL_ATR    = 2  // -2- Ein Vielfaches des ATR vom Einstieg weg
  };

enum ENUM_RRL_ENT
  {
   RREN_CLOSE = 0, // -0- Schlusskurs der Signalkerze
   RREN_NEXT  = 1  // -1- Eroeffnung der Kerze danach
  };

enum ENUM_RRL_LABEL
  {
   RRLB_AUTO  = 0, // -0- fester Name, solange der Wert unveraendert ist, sonst aus dem Wert
   RRLB_FIXED = 1, // -1- immer der feste Name
   RRLB_VALUE = 2  // -2- immer aus dem Wert gebildet
  };

//==================================================================
//  EINGABEN
//==================================================================

extern string Note_00 = "===== 1. ALLGEMEINE EINSTELLUNGEN (Manager 1) =====";  // .
extern int    Magic              = 232351;     // [GENERAL] Magic Number - nur eigene Trades werden angefasst. 23=W 23=W 5=E 1=A
extern string OrderKommentar     = "WW";       // [GENERAL] Vorsatz des Order-Kommentars. MT4 laesst nur 31 Zeichen zu, laengeres wird abgeschnitten
extern bool   Kommentar_Version  = true;      // [GENERAL] Versionsnummer anhaengen? Aus "WW" wird "WW18"
extern bool   Kommentar_Stufe    = true;      // [GENERAL] Stufe anhaengen? ergibt "-S5"
extern bool   Kommentar_Asset    = true;      // [GENERAL] Asset anhaengen? ergibt "-BTC" bzw. "-XAU". So sieht man im Kommentar auch auf einem anderen Chart, wo der Trade lief
extern int    Kommentar_AssetZeichen = 3;     // [GENERAL] Wieviele Buchstaben des Symbols: 3 = BTC aus BTCUSD, XAU aus XAUUSD
extern bool   Kommentar_Leiter   = true;      // [GENERAL] Leiter anhaengen? ergibt "-L2" fuer Leiter 2
extern bool   Kommentar_Durchgang= true;      // [GENERAL] Durchgang anhaengen? ergibt "-D3" = der dritte Durchgang dieser Leiter. Beispiel gesamt: -WW46-BTC-L1-S2-D3-
extern bool   Kommentar_Rahmen   = true;      // [GENERAL] Kommentar vorn und hinten mit "-" einrahmen? ergibt -WW46-BTC-L1-S2-D1- (19 Zeichen). MT4 erlaubt hoechstens 31, laengeres wird abgeschnitten
extern bool   Kommentar_Magic    = false;     // [GENERAL] Magic Number anhaengen? ergibt "-M232351". Steht ohnehin in der Spalte daneben
extern int    Slippage           = 30;         // [GENERAL] erlaubte Abweichung in Points
extern int    MaxRetries         = 3;          // [GENERAL] Wiederholungen bei Broker-Fehlern
extern int    RetryWaitMs        = 300;        // [GENERAL] Wartezeit zwischen zwei Versuchen (ms)

extern string Note_01 = "===== 2. HANDELSMODUS =====";  // .
extern ENUM_TRADE_MODE HandelsModus = TM_MANUELL;   // [MODE] 1 = MANUELL (Knoepfe frei) | 2 = AUTOMATIK
extern ENUM_AUTO_MODE  AutoModus    = AM_AUSGLEICH; // [MODE] Wie die Stufe weiterwandert
extern ENUM_STUFEN_FOLGE StufenFolge = SF_DEFIZIT;  // [MODE] Wie es weitergeht, wenn du die Stufe von Hand verstellt hast
extern ENUM_PLUSSTOP PlusStop_Regel = PSR_GLEICH; // [MODE] Nur AutoModus 3: eine Stufe schliesst im PLUS, deckt das Defizit aber nicht ganz. 1 = gleiche Stufe, Rest bleibt offen | 2 = Stufe 1, Rest abschreiben | 3 = Stufe 1 nur wenn Gewinn > letzter Verlust
extern int    Max_Stufensprung = 1;          // [MODE] Sicherheitsnetz: ein groesserer Sprung wird IMMER abgefragt - auch bei Rueckfrage-Modus 1 (nie fragen). Bei Modus 2 ohne Wirkung, dort wird ohnehin jede Abweichung abgefragt. Zugleich der Deckel fuer Stufen-Folge 5

extern string Note_01a = "===== 3. LEITERN (SLOTS) - MEHRERE GLEICHZEITIG =====";  // .
extern int  Slots_Anzahl       = 3;      // [SLOTS] Wieviele Leitern gleichzeitig laufen duerfen (1 bis 10). Jede bekommt eine eigene Magic: Slot 1 = Magic, Slot 2 = Magic+1 und so weiter
extern bool Slots_KapitalTeilen = true;  // [SLOTS] Das Kapital auf die Slots aufteilen? true = bei 3 Slots je ein Drittel, das GESAMTRISIKO bleibt gleich. false = jeder Slot bekommt die volle Leiter, das Risiko vervielfacht sich
extern ENUM_LEITER_RICHTUNG Leiter1_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 1. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter1_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 1. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter2_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 2. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter2_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 2. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter3_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 3. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter3_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 3. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter4_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 4. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter4_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 4. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter5_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 5. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter5_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 5. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter6_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 6. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter6_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 6. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter7_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 7. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter7_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 7. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter8_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 8. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter8_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 8. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter9_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 9. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter9_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 9. 0 = wie Einstieg_Art
extern ENUM_LEITER_RICHTUNG Leiter10_Richtung = LR_GEMEINSAM; // [SLOTS] Richtung von Leiter 10. 0 = wie Auto_Richtung. 1 und 2 sperren zugleich den Gegenknopf dieser Leiter
extern ENUM_LEITER_EINSTIEG Leiter10_Einstieg = LE_GEMEINSAM; // [SLOTS] Einstieg von Leiter 10. 0 = wie Einstieg_Art
extern int    Leiter1_WarteKerzen  = 0;     // [SLOTS] Leiter 1: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter1_MinPips      = 0;     // [SLOTS] Leiter 1: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter1_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 1: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter1_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 1: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter1_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 1: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter2_WarteKerzen  = 0;     // [SLOTS] Leiter 2: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter2_MinPips      = 0;     // [SLOTS] Leiter 2: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter2_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 2: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter2_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 2: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter2_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 2: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter3_WarteKerzen  = 0;     // [SLOTS] Leiter 3: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter3_MinPips      = 0;     // [SLOTS] Leiter 3: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter3_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 3: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter3_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 3: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter3_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 3: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter4_WarteKerzen  = 0;     // [SLOTS] Leiter 4: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter4_MinPips      = 0;     // [SLOTS] Leiter 4: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter4_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 4: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter4_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 4: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter4_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 4: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter5_WarteKerzen  = 0;     // [SLOTS] Leiter 5: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter5_MinPips      = 0;     // [SLOTS] Leiter 5: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter5_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 5: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter5_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 5: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter5_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 5: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter6_WarteKerzen  = 0;     // [SLOTS] Leiter 6: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter6_MinPips      = 0;     // [SLOTS] Leiter 6: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter6_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 6: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter6_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 6: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter6_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 6: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter7_WarteKerzen  = 0;     // [SLOTS] Leiter 7: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter7_MinPips      = 0;     // [SLOTS] Leiter 7: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter7_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 7: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter7_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 7: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter7_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 7: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter8_WarteKerzen  = 0;     // [SLOTS] Leiter 8: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter8_MinPips      = 0;     // [SLOTS] Leiter 8: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter8_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 8: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter8_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 8: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter8_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 8: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter9_WarteKerzen  = 0;     // [SLOTS] Leiter 9: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter9_MinPips      = 0;     // [SLOTS] Leiter 9: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter9_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 9: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter9_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 9: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter9_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 9: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung
extern int    Leiter10_WarteKerzen  = 0;     // [SLOTS] Leiter 10: Kerzen Pause nach dem Ausstoppen. 0 = wie Auto_WarteKerzen
extern double Leiter10_MinPips      = 0;     // [SLOTS] Leiter 10: Mindestabstand zum letzten Schlusskurs in Pips. 0 = wie Auto_MinPips
extern ENUM_ABSTAND_L Leiter10_AbstandModus = ABL_GEMEINSAM; // [SLOTS] Leiter 10: woran der Abstand gemessen wird. 0 = wie Auto_AbstandModus
extern ENUM_UMKEHR_L  Leiter10_Umkehr = UML_GEMEINSAM; // [SLOTS] Leiter 10: Pivot-Umkehr. 0 = wie Pivot_Umkehr
extern ENUM_AUSL_L    Leiter10_Ausloesung = AUL_GEMEINSAM; // [SLOTS] Leiter 10: Pivot-Ausloesung. 0 = wie Pivot_Ausloesung

extern string Note_01b = "===== 4. AUTOMATIK-EINSTIEG =====";  // .
extern ENUM_RICHTUNG Auto_Richtung    = RI_LONG; // [AUTO] Richtung der Einstiege. Wirkt NUR bei Handelsmodus 2 (AUTOMATIK)
extern int           Auto_WarteKerzen = 1;       // [AUTO] Abstand zum vorigen Trade in KERZEN. 0 = sofort wieder rein | 1 = erst bei der naechsten Kerzenoeffnung | 3 = nach drei Kerzen
extern ENUM_ATR_TF   Auto_Kerzen_TF   = ATF_CHART; // [AUTO] Zeiteinheit dieser Kerzen. 0 = wie der Chart
extern double        Auto_MinPips     = 0;       // [AUTO] Mindestabstand zum Schlusskurs des zuletzt geschlossenen Trades dieser Leiter, in der Einheit darunter (Pips oder ATR). 0 = keiner
extern ENUM_FILT_EINHEIT Auto_MinAbstandEinheit = FE_PIPS; // [AUTO] V.49: Einheit von Auto_MinPips: 1 = Pips | 2 = ATR (fuer Gold/BTC mit 2 Stellen ist 1 Pip nur 0,01)
extern ENUM_ATR_TF   Auto_MinAbstand_ATR_TF = ATF_M15;    // [AUTO] V.49: Nur Einheit ATR: Zeitrahmen des ATR
extern int           Auto_MinAbstand_ATR_Periode = 14;    // [AUTO] V.49: Nur Einheit ATR: Periode des ATR
extern int           Auto_WarteNachGewinn  = -1;  // [AUTO] V.49: Kerzen Pause nach einem GEWINN. -1 = wie Auto_WarteKerzen
extern int           Auto_WarteNachVerlust = -1;  // [AUTO] V.49: Kerzen Pause nach einem VERLUST. -1 = wie Auto_WarteKerzen
extern int           Auto_SerieN           = 0;   // [AUTO] V.49: Nach so vielen Trades gleichen Ausgangs IN FOLGE eine laengere Pause. 0 = aus
extern ENUM_SERIE_ART Auto_SerieArt        = SA_VERLUSTE; // [AUTO] V.49: Welche Serie zaehlt: 1 = Verluste | 2 = Gewinne | 3 = beides
extern int           Auto_SerieKerzen      = 30;  // [AUTO] V.49: Pause in Kerzen nach einer solchen Serie (Zeiteinheit Auto_Kerzen_TF)
extern ENUM_ABSTAND  Auto_AbstandModus = AB_KERZEN; // [AUTO] Woran der Abstand nach dem Ausstoppen gemessen wird: 1 = nur Kerzen | 2 = nur Pips | 3 = beides
extern bool          Auto_OrderArt_Nutzen = false; // [AUTO] Soll die Automatik dieselbe Order-Art nehmen wie die Knoepfe M / L / K? false = immer Marktorder
extern int           Auto_MaxLeitern  = 1;       // [AUTO] Wieviele Leitern die Automatik GLEICHZEITIG offen haben darf. Trades von Hand zaehlen mit. Ab Werk 1
extern int           Auto_WechselNach = 2;       // [AUTO] NUR Richtung 5: nach so vielen Verlusten IN FOLGE wird die Seite gewechselt
extern int           Auto_CrossMaxKerzen = 3;   // [AUTO] NUR Richtung 10: die Kreuzung darf hoechstens so viele Kerzen her sein. 0 = Alter egal
extern int           Auto_PivotKerzen = 20;     // [AUTO] NUR Richtung 11: ueber so viele Kerzen werden Pivot-Hoch und -Tief gesucht

extern string Note_F01 = "===== 5. FILTER 1: EMA-KOMBI - TREND AUF DEM HOEHEREN ZEITRAHMEN (V.48) =====";  // .
extern bool           Filt_Trend_Aktiv       = false;     // [FILTER 1 TREND] Einschalten? Long nur, wenn die schnelle MA UEBER der langsamen liegt, Short nur darunter. Wirkt nur in der Automatik
extern int            Filt_Trend_Schnell     = 8;         // [FILTER 1 TREND] Periode der schnellen MA
extern int            Filt_Trend_Langsam     = 100;       // [FILTER 1 TREND] Periode der langsamen MA
extern ENUM_ATR_TF    Filt_Trend_TF          = ATF_H1;    // [FILTER 1 TREND] Zeitrahmen beider Linien
extern ENUM_MA_METHOD Filt_Trend_Methode     = MODE_EMA;  // [FILTER 1 TREND] Rechenart beider Linien
extern bool           Filt_Trend_KursPruefen = true;      // [FILTER 1 TREND] Zusaetzlich: Long nur, wenn auch der KURS ueber der langsamen MA liegt (Short darunter)?

extern string Note_F02 = "===== 6. FILTER 2: EINSTIEG AUF DEM KURZEN ZEITRAHMEN (V.48) =====";  // .
extern bool           Filt_Einstieg_Aktiv    = false;     // [FILTER 2 EINSTIEG] Einschalten? Long nur, wenn der Kurs UEBER dieser kurzen MA liegt - nicht in eine laufende Korrektur kaufen. Short darunter
extern int            Filt_Einstieg_Periode  = 8;         // [FILTER 2 EINSTIEG] Periode der MA
extern ENUM_ATR_TF    Filt_Einstieg_TF       = ATF_M5;    // [FILTER 2 EINSTIEG] Zeitrahmen (M5 oder M15 empfohlen)
extern ENUM_MA_METHOD Filt_Einstieg_Methode  = MODE_EMA;  // [FILTER 2 EINSTIEG] Rechenart

extern string Note_F03 = "===== 7. FILTER 3: HOECHSTABSTAND ZUR MA - KEIN KAUF AM TOP (V.48) =====";  // .
extern bool           Filt_Abst_Aktiv        = false;     // [FILTER 3 ABSTAND] Einschalten? Liegt der Kurs mehr als X ATR UEBER der MA, ist Long gesperrt; mehr als X ATR DARUNTER, ist Short gesperrt
extern double         Filt_Abst_MaxATR       = 3.0;       // [FILTER 3 ABSTAND] Hoechster erlaubter Abstand in ATR (des gleichen Zeitrahmens). 0 = aus
extern int            Filt_Abst_Periode      = 100;       // [FILTER 3 ABSTAND] Periode der MA
extern ENUM_ATR_TF    Filt_Abst_TF           = ATF_H1;    // [FILTER 3 ABSTAND] Zeitrahmen der MA und des ATR
extern ENUM_MA_METHOD Filt_Abst_Methode      = MODE_EMA;  // [FILTER 3 ABSTAND] Rechenart der MA
extern int            Filt_Abst_ATR_Periode  = 14;        // [FILTER 3 ABSTAND] Periode des ATR

extern string Note_F04 = "===== 8. FILTER 4: TAGESTREND A + B + C (V.48, Vorbild xBest) =====";  // .
extern bool             Filt_Tag_Aktiv       = false;          // [FILTER 4 TAGESTREND] Einschalten? Bis zu drei Methoden pruefen, ob der Kurs ueber (Long) oder unter (Short) einer Tagesmarke liegt
extern ENUM_TAG_METHODE Filt_Tag_Methode1    = TGM_TAGESOPEN;  // [FILTER 4 TAGESTREND] Methode 1: 0 = keine | 1 = Tages-Open | 2 = Vortages-Close | 3 = MA auf hoeherem Zeitrahmen
extern ENUM_TAG_METHODE Filt_Tag_Methode2    = TGM_MA;         // [FILTER 4 TAGESTREND] Methode 2 (Werte wie Methode 1)
extern ENUM_TAG_METHODE Filt_Tag_Methode3    = TGM_KEINE;      // [FILTER 4 TAGESTREND] Methode 3 (Werte wie Methode 1)
extern ENUM_VERKNUEPF   Filt_Tag_Verknuepfung = VK_UND;        // [FILTER 4 TAGESTREND] 1 = UND: alle gewaehlten Methoden muessen zustimmen | 2 = ODER: eine reicht. "keine" zaehlt nie mit
extern double           Filt_Tag_PufferPips  = 0;              // [FILTER 4 TAGESTREND] Der Kurs muss um so viele Pips ueber bzw. unter der Marke liegen. 0 = kein Puffer
extern ENUM_ATR_TF      Filt_Tag_MA_TF       = ATF_H4;         // [FILTER 4 TAGESTREND] Nur Methode 3: Zeitrahmen der MA
extern int              Filt_Tag_MA_Periode  = 200;            // [FILTER 4 TAGESTREND] Nur Methode 3: Periode der MA
extern ENUM_MA_METHOD   Filt_Tag_MA_Methode  = MODE_EMA;       // [FILTER 4 TAGESTREND] Nur Methode 3: Rechenart der MA

extern string Note_F05 = "===== 9. FILTER 5: STUPID-TRADE-SCHUTZ - TOP-KILLER UND MOMENTUM (V.48, Vorbild xBest) =====";  // .
extern bool              Filt_Schutz_Aktiv      = false;     // [FILTER 5 SCHUTZ] Einschalten? Kein Kauf knapp unter einem alten Hoch, kein Verkauf knapp ueber einem alten Tief, Einstieg erst nach einem Ruecksetzer
extern ENUM_ATR_TF       Filt_Schutz_TF         = ATF_CHART; // [FILTER 5 SCHUTZ] Zeitrahmen der Kerzen (0 = wie der Chart)
extern ENUM_FILT_EINHEIT Filt_Schutz_Einheit    = FE_ATR;    // [FILTER 5 SCHUTZ] Einheit der Abstaende: 1 = Pips | 2 = ATR (empfohlen - passt fuer Gold UND BTC)
extern int               Filt_Schutz_ATR_Periode = 14;       // [FILTER 5 SCHUTZ] Nur Einheit ATR: Periode des ATR (auf dem Zeitrahmen oben)
extern bool              Filt_Schutz_TopAktiv   = true;      // [FILTER 5 SCHUTZ] Teil a TOP-KILLER an? Long gesperrt, wenn der Kurs weniger als den Abstand UNTER dem hoechsten Hoch liegt (darueber = Ausbruch, frei). Short am Tief
extern int               Filt_Schutz_TopKerzen  = 200;       // [FILTER 5 SCHUTZ] Teil a: ueber so viele geschlossene Kerzen wird Hoch und Tief gesucht
extern double            Filt_Schutz_TopAbstand = 1.0;       // [FILTER 5 SCHUTZ] Teil a: Mindestabstand zum Hoch bzw. Tief (in der Einheit oben)
extern bool              Filt_Schutz_MomAktiv   = true;      // [FILTER 5 SCHUTZ] Teil b MOMENTUM an? Long erst, wenn der Kurs gegenueber dem Schluss vor N Kerzen um mindestens X GEFALLEN ist. Short erst nach einem Anstieg
extern int               Filt_Schutz_MomKerzen  = 20;        // [FILTER 5 SCHUTZ] Teil b: Vergleich mit dem Schluss vor so vielen Kerzen
extern double            Filt_Schutz_MomMin     = 0.5;       // [FILTER 5 SCHUTZ] Teil b: noetiger Ruecksetzer (in der Einheit oben). 0 = der Kurs darf nur nicht hoeher (Long) bzw. tiefer (Short) stehen

extern string Note_F06 = "===== 10. FILTER 6: RSI (V.48, Vorbild xBest) =====";  // .
extern bool        Filt_RSI_Aktiv          = false;     // [FILTER 6 RSI] Einschalten? Long nur, wenn der RSI in den letzten N Kerzen mindestens einmal UNTER der Kauf-Schwelle war. Short nur, wenn er UEBER der Verkaufs-Schwelle war
extern int         Filt_RSI_Periode        = 14;        // [FILTER 6 RSI] Periode
extern ENUM_ATR_TF Filt_RSI_TF             = ATF_CHART; // [FILTER 6 RSI] Zeitrahmen (0 = wie der Chart)
extern double      Filt_RSI_KaufUnter      = 51;        // [FILTER 6 RSI] Kauf-Schwelle. Bei 51/49 wirkt der Filter kaum - fuer "Kauf nach Abkuehlung" eher 40 bis 45
extern double      Filt_RSI_VerkaufUeber   = 49;        // [FILTER 6 RSI] Verkaufs-Schwelle. Spiegelbild: eher 55 bis 60
extern int         Filt_RSI_Kerzen         = 3;         // [FILTER 6 RSI] Wieviele Kerzen zurueck geprueft werden
extern bool        Filt_RSI_NurGeschlossen = true;      // [FILTER 6 RSI] Nur geschlossene Kerzen pruefen? false = die laufende Kerze zaehlt mit (Wert springt innerhalb der Kerze)

extern string Note_F07 = "===== 11. FILTER 7: KURS GEGEN MA - MIT ODER GEGEN DEN TREND (V.48, Vorbild xBest SMA 50) =====";  // .
extern bool           Filt_MA_Aktiv          = false;     // [FILTER 7 MA] Einschalten? Prueft, ob der Kurs ueber oder unter der Linie liegt
extern ENUM_FILT_MODUS Filt_MA_Modus         = FM_TREND;  // [FILTER 7 MA] 1 = mit dem Trend: Long nur UEBER der Linie, Short nur darunter | 2 = gegen den Trend: Long nur UNTER der Linie (xBest ab Werk)
extern int            Filt_MA_Periode        = 50;        // [FILTER 7 MA] Periode
extern ENUM_ATR_TF    Filt_MA_TF             = ATF_M5;    // [FILTER 7 MA] Zeitrahmen
extern ENUM_MA_METHOD Filt_MA_Methode        = MODE_SMA;  // [FILTER 7 MA] Rechenart

extern string Note_F08 = "===== 12. FILTER 8: STEIGUNG DER MA (V.48, Vorbild xBest SMA Trend Check) =====";  // .
extern bool           Filt_Steig_Aktiv          = false;     // [FILTER 8 STEIGUNG] Einschalten? Vergleicht die Linie mit ihrem Wert vor N Kerzen
extern ENUM_FILT_MODUS Filt_Steig_Modus         = FM_TREND;  // [FILTER 8 STEIGUNG] 1 = mit dem Trend: Long nur bei STEIGENDER Linie, Short nur bei fallender | 2 = gegen den Trend: umgekehrt
extern int            Filt_Steig_Periode        = 50;        // [FILTER 8 STEIGUNG] Periode
extern ENUM_ATR_TF    Filt_Steig_TF             = ATF_M5;    // [FILTER 8 STEIGUNG] Zeitrahmen
extern ENUM_MA_METHOD Filt_Steig_Methode        = MODE_SMA;  // [FILTER 8 STEIGUNG] Rechenart
extern int            Filt_Steig_Kerzen         = 5;         // [FILTER 8 STEIGUNG] Vergleich mit dem Wert vor so vielen Kerzen
extern bool           Filt_Steig_NurGeschlossen = true;      // [FILTER 8 STEIGUNG] Ab der letzten geschlossenen Kerze messen? false = ab der laufenden (xBest)

extern string Note_F09 = "===== 13. FILTER 9: HILO - MA DER HOCHS UND DER TIEFS (V.48, Vorbild xBest) =====";  // .
extern bool           Filt_HILO_Aktiv        = false;     // [FILTER 9 HILO] Einschalten? Zwei Linien: MA der Hochs und MA der Tiefs. Liegt der Kurs dazwischen, ist in beiden Modi gesperrt
extern ENUM_FILT_MODUS Filt_HILO_Modus       = FM_TREND;  // [FILTER 9 HILO] 1 = mit dem Trend: Long nur UEBER der Hoch-Linie, Short nur unter der Tief-Linie | 2 = gegen den Trend: umgekehrt (xBest ab Werk)
extern int            Filt_HILO_Periode      = 3;         // [FILTER 9 HILO] Periode beider Linien
extern ENUM_ATR_TF    Filt_HILO_TF           = ATF_M5;    // [FILTER 9 HILO] Zeitrahmen
extern ENUM_MA_METHOD Filt_HILO_Methode      = MODE_SMA;  // [FILTER 9 HILO] Rechenart

extern string Note_F10 = "===== 14. FILTER 10: ZEITFILTER - WOCHENTAGE UND UHRZEIT (V.48) =====";  // .
extern bool   Filt_Zeit_Aktiv  = false;    // [FILTER 10 ZEIT] Einschalten? Neue Einstiege nur an erlaubten Tagen im Zeitfenster (BROKERZEIT). Start nach Ende = Fenster ueber Mitternacht
extern bool   Filt_Zeit_Mo     = true;     // [FILTER 10 ZEIT] Montag handeln?
extern string Filt_Zeit_Mo_Von = "00:00";  // [FILTER 10 ZEIT] Montag von (HH:MM)
extern string Filt_Zeit_Mo_Bis = "23:59";  // [FILTER 10 ZEIT] Montag bis (HH:MM)
extern bool   Filt_Zeit_Di     = true;     // [FILTER 10 ZEIT] Dienstag handeln?
extern string Filt_Zeit_Di_Von = "00:00";  // [FILTER 10 ZEIT] Dienstag von
extern string Filt_Zeit_Di_Bis = "23:59";  // [FILTER 10 ZEIT] Dienstag bis
extern bool   Filt_Zeit_Mi     = true;     // [FILTER 10 ZEIT] Mittwoch handeln?
extern string Filt_Zeit_Mi_Von = "00:00";  // [FILTER 10 ZEIT] Mittwoch von
extern string Filt_Zeit_Mi_Bis = "23:59";  // [FILTER 10 ZEIT] Mittwoch bis
extern bool   Filt_Zeit_Do     = true;     // [FILTER 10 ZEIT] Donnerstag handeln?
extern string Filt_Zeit_Do_Von = "00:00";  // [FILTER 10 ZEIT] Donnerstag von
extern string Filt_Zeit_Do_Bis = "23:59";  // [FILTER 10 ZEIT] Donnerstag bis
extern bool   Filt_Zeit_Fr     = true;     // [FILTER 10 ZEIT] Freitag handeln?
extern string Filt_Zeit_Fr_Von = "00:00";  // [FILTER 10 ZEIT] Freitag von
extern string Filt_Zeit_Fr_Bis = "23:59";  // [FILTER 10 ZEIT] Freitag bis
extern bool   Filt_Zeit_Sa     = true;     // [FILTER 10 ZEIT] Samstag handeln? (BTC handelt auch am Wochenende)
extern string Filt_Zeit_Sa_Von = "00:00";  // [FILTER 10 ZEIT] Samstag von
extern string Filt_Zeit_Sa_Bis = "23:59";  // [FILTER 10 ZEIT] Samstag bis
extern bool   Filt_Zeit_So     = true;     // [FILTER 10 ZEIT] Sonntag handeln?
extern string Filt_Zeit_So_Von = "00:00";  // [FILTER 10 ZEIT] Sonntag von
extern string Filt_Zeit_So_Bis = "23:59";  // [FILTER 10 ZEIT] Sonntag bis

extern string Note_F11 = "===== 15. FILTER 11: KERZEN IN FOLGE (V.49) =====";  // .
extern bool            Filt_Folge_Aktiv     = false;     // [FILTER 11 FOLGE] Einschalten? Einstieg erst nach einer Serie gleichfarbiger GESCHLOSSENER Kerzen - auf bis zu 3 Zeitrahmen, alle gewaehlten muessen passen
extern ENUM_FILT_MODUS Filt_Folge_Modus     = FM_GEGEN;  // [FILTER 11 FOLGE] 1 = mit dem Trend: nach gruener Serie Long, nach roter Short | 2 = gegen den Trend (Erschoepfung): nach roter Serie Long, nach gruener Short
extern ENUM_ATR_TF     Filt_Folge1_TF       = ATF_M1;    // [FILTER 11 FOLGE] Zeitrahmen 1
extern int             Filt_Folge1_Anzahl   = 7;         // [FILTER 11 FOLGE] Zeitrahmen 1: mindestens so viele Kerzen in Folge. 0 = nicht pruefen
extern ENUM_ATR_TF     Filt_Folge2_TF       = ATF_M5;    // [FILTER 11 FOLGE] Zeitrahmen 2
extern int             Filt_Folge2_Anzahl   = 2;         // [FILTER 11 FOLGE] Zeitrahmen 2: mindestens so viele Kerzen in Folge. 0 = nicht pruefen
extern ENUM_ATR_TF     Filt_Folge3_TF       = ATF_M15;   // [FILTER 11 FOLGE] Zeitrahmen 3
extern int             Filt_Folge3_Anzahl   = 0;         // [FILTER 11 FOLGE] Zeitrahmen 3: mindestens so viele Kerzen in Folge. 0 = nicht pruefen
extern int             Filt_Folge_MaxAlter  = 0;         // [FILTER 11 FOLGE] So viele Kerzen darf das Ende der Serie zurueckliegen. 0 = die Serie muss bis zur letzten geschlossenen Kerze reichen
extern double          Filt_Folge_DojiPct   = 10;        // [FILTER 11 FOLGE] Doji = Koerper kleiner als so viel % der Spanne (Hoch-Tief). 0 = jede Kerze zaehlt
extern bool            Filt_Folge_DojiBricht = false;    // [FILTER 11 FOLGE] Bricht ein Doji die Serie? false = er wird uebersprungen

extern string Note_F12 = "===== 16. FILTER 12: ANTEIL GRUEN / ROT DER LETZTEN KERZEN (V.49) =====";  // .
extern bool                Filt_Anteil_Aktiv   = false;       // [FILTER 12 ANTEIL] Einschalten? Misst ueber die letzten N geschlossenen Kerzen, wie gross der gruene (bullische) Anteil ist
extern ENUM_ANTEIL_METHODE Filt_Anteil_Methode = AM_KOERPER;  // [FILTER 12 ANTEIL] 1 = Anzahl Kerzen | 2 = Kerzenkoerper (Qstick) | 3 = Kauf-/Verkaufsdruck mit Dochten (Schluss-Tief gegen Hoch-Schluss) | 4 = Balance of Power
extern ENUM_ATR_TF         Filt_Anteil_TF      = ATF_CHART;   // [FILTER 12 ANTEIL] Zeitrahmen (0 = wie der Chart)
extern int                 Filt_Anteil_Kerzen  = 10;          // [FILTER 12 ANTEIL] Kerzen je Block
extern int                 Filt_Anteil_Bloecke = 1;           // [FILTER 12 ANTEIL] 1 bis 3 Bloecke hintereinander (z.B. 3 x 10 = die letzten 30 Kerzen in drei Stuecken). JEDER Block muss passen
extern double              Filt_Anteil_MinPct  = 60;          // [FILTER 12 ANTEIL] Long nur, wenn der gruene Anteil mindestens so viel % ist; Short, wenn der rote Anteil mindestens so viel % ist
extern ENUM_FILT_MODUS     Filt_Anteil_Modus   = FM_TREND;    // [FILTER 12 ANTEIL] 1 = mit dem Trend (gruen -> Long) | 2 = gegen den Trend (gruen -> Short)

extern string Note_F13 = "===== 17. FILTER 13: MEAN REVERSION - EINSTIEG ERST NACH UEBERDEHNUNG (V.49) =====";  // .
extern bool           Filt_MR_Aktiv        = false;     // [FILTER 13 MEAN REV] Einschalten? Long NUR, wenn der Kurs mindestens X UNTER der MA liegt; Short NUR, wenn mindestens X DARUEBER. Gegenstueck zu Filter 3
extern ENUM_MR_MESSART Filt_MR_Messart     = MR_ATR;    // [FILTER 13 MEAN REV] Wie der Abstand gemessen wird: 1 = in ATR (Keltner) | 2 = in Standardabweichungen (Bollinger/Z-Score) | 3 = in Prozent (Envelope) | 4 = CCI
extern double         Filt_MR_Min          = 3.0;       // [FILTER 13 MEAN REV] Mindestabstand X in der Messart oben (bei CCI die Schwelle, z.B. 100 oder 200)
extern int            Filt_MR_Periode      = 200;       // [FILTER 13 MEAN REV] Periode der MA (und der Standardabweichung)
extern ENUM_ATR_TF    Filt_MR_TF           = ATF_H4;    // [FILTER 13 MEAN REV] Zeitrahmen
extern ENUM_MA_METHOD Filt_MR_Methode      = MODE_EMA;  // [FILTER 13 MEAN REV] Rechenart der MA
extern int            Filt_MR_ATR_Periode  = 14;        // [FILTER 13 MEAN REV] Nur Messart 1: Periode des ATR
extern int            Filt_MR_CCI_Periode  = 20;        // [FILTER 13 MEAN REV] Nur Messart 4: Periode des CCI

extern string Note_F14 = "===== 18. FILTER 14: MARKTPHASE - TREND ODER SEITWAERTS (V.50) =====";  // .
extern bool             Filt_NurStufe1        = false;   // [FILTER ALLE] V.50: Gelten die Filter 1-14 NUR fuer Stufe 1? true = ab Stufe 2 (Nachfassen der Leiter) wird nicht mehr gefiltert
extern bool             Filt_Phase_Aktiv      = false;   // [FILTER 14 PHASE] Einschalten? Fragt nicht nach der Richtung, sondern ob der Markt LAEUFT oder PENDELT. Sperrt er, pausiert die Automatik
extern ENUM_VERKNUEPF   Filt_Phase_Verknuepf  = VK_UND;  // [FILTER 14 PHASE] 1 = UND: alle benutzten Messungen muessen passen | 2 = ODER: eine reicht
extern bool             Filt_Phase_Perzentil  = false;   // [FILTER 14 PHASE] Schwelle als RANG statt als festem Wert? true = Schwelle 80 heisst "nur die obersten 20 % der letzten Kerzen". Passt sich Gold, BTC und ruhigen Monaten selbst an
extern int              Filt_Phase_RangFenster = 200;    // [FILTER 14 PHASE] Nur bei Perzentil: ueber so viele geschlossene Kerzen wird der Rang gebildet (20 bis 500)
extern int              Filt_Phase_LangFaktor = 4;       // [FILTER 14 PHASE] Nur Methode 5 (langer ATR = Periode x Faktor) und Methode 9 (k = dieser Faktor)
extern int              Filt_Phase_ATR_Periode = 14;     // [FILTER 14 PHASE] Nur Methode 7: Periode des ATR, in dem die Kanalbreite gemessen wird
extern string Note_F14a = "--- Messung 1 ---";  // .
extern ENUM_PHASE_METHODE Filt_Phase1_Methode = PM_ADX;    // [FILTER 14 PHASE] Messung 1: 0 = aus | 1 ADX | 2 Choppiness | 3 Kaufman-Effizienz | 4 R-Quadrat | 5 ATR-Verhaeltnis | 6 Bollinger-Breite | 7 Kanal in ATR | 8 Autokorrelation | 9 Varianz-Verhaeltnis | 10 Steigung in ATR
extern ENUM_ATR_TF        Filt_Phase1_TF      = ATF_H1;    // [FILTER 14 PHASE] Messung 1: Zeitrahmen (0 = wie der Chart)
extern int                Filt_Phase1_Periode = 14;        // [FILTER 14 PHASE] Messung 1: Periode / Anzahl Kerzen
extern ENUM_PHASE_VGL     Filt_Phase1_Vergl   = PV_MEHR;   // [FILTER 14 PHASE] Messung 1: 1 = Messwert MEHR als die Schwelle (Trend verlangen) | 2 = WENIGER (Ruhe verlangen)
extern double             Filt_Phase1_Schwelle = 22;       // [FILTER 14 PHASE] Messung 1: Schwelle. ADX 20-25 | Choppiness 38,2 / 61,8 | Kaufman 30-50 | R-Quadrat 30-60 | ATR-Verh. 100 | Perzentil 0-100
extern string Note_F14b = "--- Messung 2 ---";  // .
extern ENUM_PHASE_METHODE Filt_Phase2_Methode = PM_KEINE;  // [FILTER 14 PHASE] Messung 2: Methode wie oben. 0 = diese Messung aus
extern ENUM_ATR_TF        Filt_Phase2_TF      = ATF_M15;   // [FILTER 14 PHASE] Messung 2: Zeitrahmen
extern int                Filt_Phase2_Periode = 30;        // [FILTER 14 PHASE] Messung 2: Periode / Anzahl Kerzen
extern ENUM_PHASE_VGL     Filt_Phase2_Vergl   = PV_MEHR;   // [FILTER 14 PHASE] Messung 2: Vergleich
extern double             Filt_Phase2_Schwelle = 40;       // [FILTER 14 PHASE] Messung 2: Schwelle
extern string Note_F14c = "--- Messung 3 ---";  // .
extern ENUM_PHASE_METHODE Filt_Phase3_Methode = PM_KEINE;  // [FILTER 14 PHASE] Messung 3: Methode wie oben. 0 = diese Messung aus
extern ENUM_ATR_TF        Filt_Phase3_TF      = ATF_H4;    // [FILTER 14 PHASE] Messung 3: Zeitrahmen
extern int                Filt_Phase3_Periode = 20;        // [FILTER 14 PHASE] Messung 3: Periode / Anzahl Kerzen
extern ENUM_PHASE_VGL     Filt_Phase3_Vergl   = PV_WENIGER; // [FILTER 14 PHASE] Messung 3: Vergleich
extern double             Filt_Phase3_Schwelle = 61.8;     // [FILTER 14 PHASE] Messung 3: Schwelle

extern string Note_01c = "===== 19. EINSTIEG MIT STOP-ORDERS (PIVOT) =====";  // .
extern ENUM_ENTRY_ART   Einstieg_Art    = EA_MARKT;  // [PIVOT] 1 = Marktorder | 2 = AUSBRUCH mit Stop-Orders | 3 = ABPRALLER mit Limit-Orders. Gilt fuer Knoepfe UND Automatik
extern ENUM_PIVOT_SEITE Pivot_Seite     = PS_BEIDE;  // [PIVOT] NUR Automatik: welche Seiten belegt werden. Bei den Knoepfen bestimmt der Knopf die Seite
extern int              Pivot_Kerzen    = 20;        // [PIVOT] Ueber so viele abgeschlossene Kerzen werden Hoch und Tief gesucht
extern ENUM_ATR_TF      Pivot_TF        = ATF_CHART; // [PIVOT] Zeiteinheit dieser Kerzen. 0 = wie der Chart
extern ENUM_PIVOT_LAGE  Pivot_Lage      = PL_HINTER;  // [PIVOT] Wo der Auftrag liegt. 1 = genau | 2 = hinter dem Pivot (Hoch: darueber, Tief: darunter) | 3 = vor dem Pivot
extern double           Pivot_Abstand   = 2.0;       // [PIVOT] Abstand in Pips. Wirkt nur bei Lage 2 und 3, bei Lage 1 wird er nicht beachtet
extern ENUM_PIVOT_AUSL  Pivot_Ausloesung = PA_SCHLUSS; // [PIVOT] 1 = der Auftrag liegt am Pivot und loest beim BERUEHREN aus | 2 = erst wenn eine Kerze jenseits GESCHLOSSEN hat, dann Einstieg zur naechsten Kerze
extern ENUM_DURCHBRUECHE Pivot_Durchbrueche = PDB_1; // [PIVOT] Wieviele Durchbrueche noetig sind, bevor eingestiegen wird
extern double           Pivot_DB_MinProzent = 0.0;   // [PIVOT] AB WERK AUS. So viel Prozent der Kerze muessten JENSEITS des Pivots liegen, damit der Durchbruch zaehlt. 0 = aus, es genuegt der Schlusskurs | 100 = die ganze Kerze
extern double           Pivot_DB_MinPips   = 0.0;    // [PIVOT] Zusaetzlich ein Mindestabstand jenseits des Pivots, in Pips. 0 = aus. Faengt winzige Kerzen ab, die prozentual trotzdem durchkommen
extern ENUM_DB_MESSUNG  Pivot_DB_Messung = DB_SCHLUSS; // [PIVOT] Woran ein Durchbruch bzw. Anlauf gemessen wird
extern int              Pivot_GueltigKerzen = 10;    // [PIVOT] Auftrag verfaellt nach so vielen Kerzen ohne Ausloesung. 0 = unbegrenzt
extern bool             Pivot_Nachziehen = true;     // [PIVOT] Auftrag an ein neues Pivot nachziehen, solange er nicht ausgeloest hat?
extern ENUM_UMKEHR      Pivot_Umkehr    = UMK_AUS;   // [PIVOT] Nach dem Bruch in die GEGENRICHTUNG handeln? Bricht der Kurs ueber das Hoch, geht der EA dann Short
extern ENUM_UMKEHR_LAGE Pivot_Umkehr_Lage = UKL_AM;  // [PIVOT] Nur Umkehr 3 und 4: wo der Auftrag liegt - genau auf dem Pivot, darueber oder darunter
extern double           Pivot_Umkehr_Pips = 1000;    // [PIVOT] Abstand dazu in Pips. Bei Umkehr 2 (Markt) zugleich der Puffer, den der Kurs jenseits des Pivots erreicht haben muss
extern double           Pivot_Rueck_Pips  = 0;       // [PIVOT] Nur Einstieg-Art 4 (Ruecklauf): so viele Pips neben dem Pivot liegt die Limit-Order. 0 = genau auf dem Pivot
extern int              Pivot_Rueck_Kerzen = 5;      // [PIVOT] Nur Einstieg-Art 4: so viele Kerzen bleibt die Limit-Order nach dem Bruch liegen. 0 = wie Pivot_GueltigKerzen
extern bool             Pivot_LoeschenBeimEnde = true; // [PIVOT] Schwebende Auftraege loeschen, wenn der EA vom Chart genommen wird? Bei Zeiteinheiten-Wechsel bleiben sie stehen
extern bool             Pivot_Linien    = true;      // [PIVOT] Pivot-Hoch und -Tief als Linien im Chart zeichnen?
extern color            Pivot_FarbeHoch = clrLimeGreen; // [PIVOT] Farbe der Linie am Pivot-Hoch
extern color            Pivot_FarbeTief = clrTomato;    // [PIVOT] Farbe der Linie am Pivot-Tief

extern string Note_01d = "===== 20. LIMIT-ORDER UEBER BUY/SELL =====";  // .
extern bool   Limit_Anbieten    = true;   // [LIMIT] In der Kauf-/Verkauf-Rueckfrage zusaetzlich einen LIMIT-Auftrag anbieten? JA = sofort zum Markt | NEIN = Limit | ABBRECHEN = nichts. Wirkt nur mit Frage_Buy / Frage_Sell
extern double Limit_Abstand_BTC  = 1000;  // [LIMIT] Abstand zum Kurs in Pips bei BITCOIN (Symbol enthaelt BTC): Buy Limit so weit UNTER dem Kurs, Sell Limit so weit DARUEBER. 1000 Pips = 10 im Kurs, denn 1 Pip = 0.01
extern double Limit_Abstand_Gold = 100;   // [LIMIT] Abstand bei GOLD (Symbol enthaelt XAU oder GOLD). 100 Pips = 1.00 im Kurs, denn 1 Pip = 0.01
extern double Limit_AbstandPips  = 20;    // [LIMIT] Abstand bei allen ANDEREN Symbolen
extern int    Limit_GueltigMin  = 0;      // [LIMIT] Liegt der Auftrag so viele Minuten ohne Ausloesung, wird er geloescht. 0 = er bleibt liegen

extern string Note_ORD = "===== 21. ORDER-ART UEBER KNOEPFE (M / L / K) =====";  // .
extern bool Order_Knoepfe_Zeigen = true;  // [ORDER] Knopfreihe M / L / K ueber BUY und SELL zeigen? Der leuchtende Knopf sagt, WOMIT der naechste Druck auf BUY oder SELL eroeffnet
extern bool Order_Knopf_K_Zeigen = true;  // [ORDER] Auch den Knopf K (Kerzen-Open) zeigen? Aus = nur M und L
extern ENUM_ORDER_ART   Order_Art_Start = OA_MARKT; // [ORDER] Womit der EA startet. Die Wahl wird danach mitgespeichert und ueberlebt einen Neustart
extern ENUM_ORDER_KTEXT Order_Knopf_Text = OKT_KURZ; // [ORDER] Beschriftung der drei Knoepfe
extern int  Order_Knopf_B    = 44;     // [ORDER] Breite eines Knopfes bei kurzer Beschriftung. Bei langer gilt die normale Knopfbreite
extern ENUM_ATR_TF Kerzen_Open_TF = ATF_CHART; // [ORDER] Auf welche Kerze K wartet. 0 = wie der Chart. Im M1-Chart kann man so auf das M5-Open warten
extern int  Kerzen_Open_MaxSek = 0;    // [ORDER] Laengstens so lange auf die Kerze warten, in Sekunden. 0 = ohne Grenze. Eine Kerze kommt ja sicher

extern string Note_02 = "===== 22. RISIKO-LEITER =====";  // .
extern ENUM_LADDER_SRC LeiterQuelle = LAD_KAPITAL; // [LADDER] 1 = aus dem Kapital rechnen (wie der Manager) | 2 = aus dem Startbetrag | 3 = jede Stufe von Hand
extern ENUM_KAPITAL_QUELLE Kapital_Quelle = KQ_KONTO; // [LADDER] 1 = das Kapital ist der KONTOSTAND (Balance) | 2 = die Zahl bei Kapital. Der Kontostand wird beim Start eines Durchgangs uebernommen und bleibt bis zu dessen Ende fest
extern double  Kapital_KontoPct  = 100.0;      // [LADDER] Nur Quelle 1: welcher Anteil vom Kontostand. 100 = das ganze Konto
extern bool    Kapital_MaxAuto   = false;      // [LADDER] Kapital von selbst so begrenzen, dass die OBERSTE Stufe unter dem Broker-Maximum an Lot bleibt? Siehe die Zeilen "-Lot-Grenze:" und "-Aktiv-Kapital:" im Dashboard. Aus = der EA warnt nur, gekappt wird erst beim Senden der Order
extern double  Kapital           = 1000.0;     // [LADDER] INITIAL CAPITAL - Gesamtbetrag, den die Leiter riskieren darf. Die Summe ALLER Stufen ergibt genau diesen Wert. Aenderung hier rechnet alle Stufen neu
extern int     StufenAnzahl      = 10;         // [LADDER] TOTAL TRADES - Anzahl der Stufen (2 bis 20). Zugleich MAX LOSS LIMIT: so viele Verluste in Folge loeschen das Kapital
extern ENUM_RR ChanceRisiko      = RR_2_0;     // [LADDER] PAYOUT % - Chance-Risiko-Verhaeltnis. 1:2 entspricht 200% Payout. Setzt Progressionsfaktor UND Take-Profit
extern int     Gewinn_Trades     = 1;          // [LADDER] WIN TRADES - wieviele Treffer eine Session braucht. Multipliziert Win Profit und Min. W/R im ZIEL-Block. Aendert die Leiter selbst NICHT
extern double  Startbetrag       = 8.82;       // [LADDER] NUR Quelle 2: Betrag der Stufe 1. Bei Quelle 1 rechnet der EA ihn selbst aus
extern int     Leiter_Dezimalen  = 2;          // [LADDER] Nachkommastellen der Stufenbetraege (2 = glatte Cent-Betraege)
extern double  Leiter_MaxDriftPct= 5.0;        // [LADDER] Erlaubte Abweichung der gerundeten Leiter von der exakten Rechnung in %. Darueber warnt der EA
extern double  Mindest_Stufe1    = 1.0;        // [LADDER] Kleinster sinnvoller Einsatz auf Stufe 1. Daraus ergibt sich das MINDESTKAPITAL (im Manager die Zahl hinter Initial Capital, z.B. "387.24 min."). 0 = Pruefung aus

extern string Note_02b = "===== 23. TAGESZIELE =====";  // .
extern ENUM_UNIT Tagesziel_Art  = UNIT_PROZENT; // [DAILY GOAL] DAILY GOAL FORMAT - Prozent vom Kapital oder fester Betrag
extern double    Tagesziel_Wert = 5.0;          // [DAILY GOAL] PROFIT TARGET - Tagesziel. Daraus rechnet der EA SESSIONS REQUIRED, ACCOUNT GAIN und CAPITAL FINAL
extern ENUM_HEUTE_BEZUG Heute_Prozent_Bezug = HB_ZIEL; // [DAILY GOAL] Worauf sich die Prozentzahl hinter "-Heute:" bezieht. 1 misst die Zielerreichung: 21 bei einem Tagesziel von 20 sind 105 %

extern string Note_03 = "===== 24. EINZELNE STUFEN (0 = AUTOMATISCH) =====";  // .
extern double Stufe01_Betrag = 0;              // [STAGE 01] eigener Betrag statt der Rechnung
extern double Stufe02_Betrag = 0;              // [STAGE 02] eigener Betrag statt der Rechnung
extern double Stufe03_Betrag = 0;              // [STAGE 03] eigener Betrag statt der Rechnung
extern double Stufe04_Betrag = 0;              // [STAGE 04] eigener Betrag statt der Rechnung
extern double Stufe05_Betrag = 0;              // [STAGE 05] eigener Betrag statt der Rechnung
extern double Stufe06_Betrag = 0;              // [STAGE 06] eigener Betrag statt der Rechnung
extern double Stufe07_Betrag = 0;              // [STAGE 07] eigener Betrag statt der Rechnung
extern double Stufe08_Betrag = 0;              // [STAGE 08] eigener Betrag statt der Rechnung
extern double Stufe09_Betrag = 0;              // [STAGE 09] eigener Betrag statt der Rechnung
extern double Stufe10_Betrag = 0;              // [STAGE 10] eigener Betrag statt der Rechnung
extern double Stufe11_Betrag = 0;              // [STAGE 11] eigener Betrag statt der Rechnung
extern double Stufe12_Betrag = 0;              // [STAGE 12] eigener Betrag statt der Rechnung
extern double Stufe13_Betrag = 0;              // [STAGE 13] eigener Betrag statt der Rechnung
extern double Stufe14_Betrag = 0;              // [STAGE 14] eigener Betrag statt der Rechnung
extern double Stufe15_Betrag = 0;              // [STAGE 15] eigener Betrag statt der Rechnung
extern double Stufe16_Betrag = 0;              // [STAGE 16] eigener Betrag statt der Rechnung
extern double Stufe17_Betrag = 0;              // [STAGE 17] eigener Betrag statt der Rechnung
extern double Stufe18_Betrag = 0;              // [STAGE 18] eigener Betrag statt der Rechnung
extern double Stufe19_Betrag = 0;              // [STAGE 19] eigener Betrag statt der Rechnung
extern double Stufe20_Betrag = 0;              // [STAGE 20] eigener Betrag statt der Rechnung

extern string Note_04 = "===== 25. PROFIT-WAECHTER =====";  // .
extern ENUM_TP_MODE TPModus        = TPM_TEIL_DECK; // [GUARD] Wie der Verlust zurueckgeholt wird
extern ENUM_PUFFER  PufferArt      = PUF_ZIEL;      // [GUARD] Woraus der Puffer entsteht. OHNE Puffer endet jeder Durchgang bei genau null!
extern double       PufferWert     = 10.0;          // [GUARD] Wert zu Art 1 und 2 (bei Art 3 ohne Wirkung)
extern double       TeilMaxProzent = 50.0;          // [GUARD] NUR Modus 3: hoechstens so viel % der Position schliessen
extern double       Waechter_AufschlagPct = 30.0; // [GUARD] Modus 1 bis 3: erst ausloesen, wenn der schwebende Gewinn das Ziel um so viel % UEBERSTEIGT. Gesichert wird dann nur das Ziel, der Rest laeuft als Freilaeufer. Beispiel Ziel 10 und 30 %: ab 13.00 werden 10 gesichert, 3 laufen weiter. Liegt der TP genau auf dem Ziel (1:2), schliesst vorher der TP. 0 = sofort beim Ziel wie bis V.40
extern bool         Waechter_OhneDefizit  = false; // [GUARD] Modus 1 bis 3: auch OHNE Verlust im Durchgang greifen, z.B. schon auf Stufe 1? Ziel ist dann nur der Zielgewinn der Leiter (bei Puffer-Art 1 der PufferWert), ausgeloest ab Ziel + Aufschlag
extern double       Teil_Knopf_Prozent = 50.0;    // [GUARD] Knoepfe L-TP50 und A-TP50: wieviel Prozent der offenen Lots ein Druck schliesst. Die Zahl steht auch im Knopf
extern bool         Teil_Knopf_MitFrei = false;   // [GUARD] Sollen die Knoepfe auch FREILAEUFER anfassen? Aus = nur Positionen, die noch zur Leiter gehoeren
extern bool         Teil_RestFreigeben = false;   // [GUARD] Nach JEDEM Teilschluss den Rest sofort zum Freilaeufer machen, auch wenn das Defizit noch offen ist? Dann ist die Leiter gleich wieder frei und kann die naechste Stufe oeffnen - das offene Defizit deckt erst diese. Aus = wie bisher, der Rest wird erst frei, wenn das Defizit gedeckt ist
extern ENUM_UNIT    GesamtZielArt  = UNIT_GELD;     // [GUARD] NUR Modus 5: Einheit des Gesamtziels
extern double       GesamtZielWert = 100.0;         // [GUARD] NUR Modus 5: bei diesem Profit wird alles geschlossen
extern bool Waechter_ZyklusEndeBeiZiel   = true;    // [GUARD] Gilt der Durchgang als BEENDET, sobald das Ziel erreicht ist - auch wenn nur ein TEIL geschlossen wurde? Der Rest laeuft als Freilaeufer weiter
extern bool Freilaeufer_ZaehltInsDefizit = false;   // [GUARD] Soll das Ergebnis eines Freilaeufers in das Defizit des NEUEN Durchgangs einfliessen? false = zaehlt nur in Gesamt und Statistik
extern ENUM_RESTKLEIN Teil_RestZuKlein = RK_TEIL;   // [GUARD] Modus 2 und 3: was tun, wenn nach dem Teil-Schluss weniger als ein Mindest-Lot uebrig bliebe?
extern int  Freilaeufer_MaxOffen         = 3;       // [GUARD] Hoechstens so viele Freilaeufer gleichzeitig. Jeder Durchgang kann einen hinterlassen - ohne Grenze summiert sich das Risiko. 0 = unbegrenzt
extern bool Freilaeufer_AeltestenSchliessen = true; // [GUARD] Ist die Grenze erreicht: den AELTESTEN Freilaeufer schliessen? false = es wird keiner mehr angelegt, der Rest bleibt Teil der Leiter

extern string Note_05 = "===== 26. ZYKLUS-ENDE =====";  // .
extern ENUM_CYCLE_END ZyklusEnde     = CE_NEUE_RUNDE; // [CYCLE] Was nach einem Durchgang passiert
extern int            MaxDurchgaenge = 3;             // [CYCLE] NUR Aktion 3: Stopp nach so vielen Durchgaengen
extern ENUM_UNIT      StopGesamtArt  = UNIT_GELD;     // [CYCLE] NUR Aktion 4: Einheit
extern double         StopGesamtWert = 500.0;         // [CYCLE] NUR Aktion 4: Stopp bei Gesamtprofit groesser gleich X
extern ENUM_UNIT      StopTagArt     = UNIT_GELD;     // [CYCLE] NUR Aktion 5: Einheit
extern double         StopTagWert    = 100.0;         // [CYCLE] NUR Aktion 5: Stopp bei Tagesprofit groesser gleich X
extern ENUM_ZIEL_BEZUG StopTag_Bezug = ZB_TAG;       // [CYCLE] NUR Aktion 5 mit Einheit Prozent: 1 = vom Kontostand beim EA-Start | 2 = vom Kontostand zu Beginn des Handelstages (V.47)
extern bool           Tagesstop_AutoWeiter = true;    // [CYCLE] V.47: Pausen durch Tagesziel (Aktion 5) und Tagesverlust-Grenze beim Tageswechsel selbst aufheben? false = Pause bleibt bis zum Klick auf ON

extern string Note_06 = "===== 27. SCHUTZ =====";  // .
extern bool      Schutz_KapitalStop_An   = false;        // [PROTECTION] Bei Rueckgang alles schliessen und pausieren?
extern ENUM_STOP_BASIS Schutz_KapitalStop_Basis = SB_KAPITAL; // [PROTECTION] Worauf sich der Stop bezieht: 1 = Initial Capital der Leiter (wie im Manager) | 2 = Kontostand beim Start
extern double    Schutz_KapitalStop_Pct  = 20.0;        // [PROTECTION] Erlaubter Rueckgang in % (Manager: 20)
extern bool      Schutz_TagesVerlust_An  = false;        // [PROTECTION] Tagesverlust-Grenze aktiv?
extern ENUM_UNIT Schutz_TagesVerlust_Art = UNIT_PROZENT;// [PROTECTION] Einheit der Tagesverlust-Grenze
extern double    Schutz_TagesVerlust_Wert= 10.0;        // [PROTECTION] Grenze des Tagesverlusts
extern bool      Schutz_Notbremse_An     = false;       // [PROTECTION] Nach N Verlusten in Folge zurueck auf Stufe 1?
extern int       Schutz_Notbremse_N      = 5;           // [PROTECTION] Anzahl der Verluste in Folge

extern string Note_06b = "===== 28. SPREAD-FILTER =====";  // .
extern ENUM_SPREAD_PRESET Spread_Preset = SPP_AUTO; // [SPREAD] Welcher Satz gilt? 1 = automatisch nach Symbolnamen
extern double        Spread_Eigen         = 30;        // [SPREAD] Preset 2: eigener Hoechstwert
extern ENUM_SPREAD_UNIT Spread_Eigen_Einheit = SPU_PIPS;   // [SPREAD] Einheit dazu
extern double        Spread_BTC           = 1618;      // [SPREAD] Preset 3: Bitcoin
extern ENUM_SPREAD_UNIT Spread_BTC_Einheit   = SPU_POINTS; // [SPREAD] Einheit dazu
extern double        Spread_GBP           = 50;        // [SPREAD] Preset 4: GBPUSD
extern ENUM_SPREAD_UNIT Spread_GBP_Einheit   = SPU_PIPS;   // [SPREAD] Einheit dazu
extern double        Spread_GOLD          = 33;        // [SPREAD] Preset 5: Gold
extern ENUM_SPREAD_UNIT Spread_GOLD_Einheit  = SPU_PIPS;   // [SPREAD] Einheit dazu

extern string Note_06c = "===== 29. WARTESCHLANGE =====";  // .
extern bool Warte_Spread_An  = true;   // [QUEUE] Order vormerken, wenn NUR der Spread im Weg ist, und eroeffnen sobald er faellt? Sonst wird der Knopfdruck verworfen
extern int  Warte_Spread_Sek = 120;    // [QUEUE] Laengstens so lange warten, in Sekunden. 0 = ohne Grenze. Danach wird die Vormerkung verworfen

extern string Note_10 = "===== 30. LOTGROESSE =====";  // .
extern ENUM_MINLOT MinLotRegel  = ML_WARN;  // [LOT] Verhalten bei Lot unter dem Broker-Minimum
extern double      MaxLotGrenze = 0;        // [LOT] eigene Obergrenze (0 = nur die des Brokers)
extern bool        Lot_MargePruefen = true; // [LOT] V.47: vor jeder Order pruefen, ob die freie Margin fuer das Lot reicht? Wenn nicht: Order auslassen und klar melden statt Fehler 134

extern string Note_11c = "===== 31. PROFIT LOCK DER LAUFENDEN STUFE =====";  // .
extern ENUM_SICHERUNG  Sicherung_Modus = SICH_AUS; // [PROFIT LOCK] 1 = aus | 2 = schliessen, sobald der Gewinn den Verlust plus Aufschlag erreicht | 3 = SL so nachziehen, dass ein Stopp den Verlust plus Aufschlag bringt - der Trade laeuft weiter zum TP
extern ENUM_SICH_BASIS Sicherung_Basis = SIB_LETZTER; // [PROFIT LOCK] Wogegen gesichert wird: 1 = der letzte Verlust | 2 = alle Verluste des Durchgangs (das Defizit)
extern double Sicherung_AufschlagPct   = 10.0; // [PROFIT LOCK] Aufschlag auf die Basis in %. Geschlossen bzw. gesichert wird Basis + so viel Prozent. Beispiel: Verlust 7.47, 10 % -> 8.22
extern double Sicherung_AbPct          = 30.0; // [PROFIT LOCK] Nur Modus 3: erst ab einem Gewinn von Basis + so viel Prozent wird der SL gezogen. Muss GROESSER sein als der Aufschlag, sonst fehlt der Abstand zum Kurs
extern double Sicherung_MinAbstandPips = 0;    // [PROFIT LOCK] Nur Modus 3: Mindestabstand des SL zum Kurs in Pips. 0 = der Mindestabstand des Brokers
extern double BE_Puffer_BTC   = 100;   // [PROFIT LOCK] Knoepfe L2BE und A2BE: Puffer ueber dem Einstieg bei BITCOIN in Pips (100 Pips = 1.00 im Kurs)
extern double BE_Puffer_Gold  = 10;    // [PROFIT LOCK] Puffer bei GOLD in Pips
extern double BE_PufferPips   = 2;     // [PROFIT LOCK] Puffer bei allen anderen Symbolen in Pips
extern bool   BE_Kosten_Mit   = true;  // [PROFIT LOCK] Kommission und Swap mit einrechnen, damit ein Stopp wirklich bei null plus Puffer herauskommt?
extern bool   BE_MitFrei      = true;  // [PROFIT LOCK] Auch FREILAEUFER auf Break-Even setzen?

extern string Note_TMR = "===== 32. TIMER (ANTRIEB DES EA) (Manager 5) =====";  // .
extern bool   Verwaltung_ImTimer  = true;    // [TIMER] Die ganze Verwaltung auch jede Sekunde im Timer laufen lassen, nicht nur bei Ticks? Wie im Manager V.241. Aus = ein verschobener SL wird erst beim naechsten Tick zurueckgezogen
extern int    Verwaltung_TimerSek = 1;       // [TIMER] Wie oft die Verwaltung im Timer laeuft, in Sekunden. Der Manager V.241 nimmt 3. Das Dashboard frischt unabhaengig davon jede Sekunde auf
extern bool   Timer_Millisekunden = false;   // [TIMER] Millisekunden-Timer statt Sekunden-Timer. Andere Terminal-Funktion - hilft, wenn der normale sich nicht setzen laesst
extern bool   Timer_AutoWechsel   = true;    // [TIMER] Laesst sich die eingestellte Variante nicht setzen, ohne Zutun die andere nehmen
extern int    Timer_Versuche      = 20;      // [TIMER] So oft wird beim Start versucht, den Timer zu setzen. Beim Terminalstart schlaegt der erste Versuch oft fehl
extern int    Timer_WarteMs       = 250;     // [TIMER] Wartezeit zwischen den Versuchen in Millisekunden
extern bool   Timer_Log           = true;    // [TIMER] Erfolg und Fehlschlag des Timers ins Journal schreiben. Ohne das sieht man nie, dass er nicht laeuft

extern string Note_12f = "===== 33. VWAP-LINIE IM CHART (Manager 15) =====";  // .
extern bool   VWAP_An       = true;             // [VWAP] beim Start eingeschaltet?
extern ENUM_VWAP_RESET VWAP_Reset = VWR_TAG;    // [VWAP] Wann der VWAP neu ansetzt
extern ENUM_VWAP_PREIS VWAP_Preis = VWP_TYPISCH;// [VWAP] Welcher Kurs eingeht
extern int    VWAP_StartStunde = 0;             // [VWAP] Nur Neustart 4: Stunde (Brokerzeit)
extern int    VWAP_RollBars = 1000;             // [VWAP] Nur Neustart 5: wieviele Kerzen rollend
extern color  VWAP_Farbe    = clrDodgerBlue;    // [VWAP] Farbe
extern int    VWAP_Breite   = 2;                // [VWAP] Linienstaerke
extern bool   VWAP_VorKerzen = true;          // [VWAP] VWAP VOR die Kerzen legen? false = dahinter. Liegt EMA_UeberVWAP an, liegen die EMAs trotzdem ueber dem VWAP

extern string Note_VWS = "===== 34. VWAP-SIGNALE: VORWARNUNG UND EINSTIEG =====";  // .
extern bool   VWS_Active          = true;       // [VWAP SIGNALS] Vorwarnung (Punkt) und Einstieg (Pfeil) am VWAP zeichnen? Handelt NICHTS - nur Anzeige und Alarm. Laeuft, solange der VWAP an ist (Kopfknopf VW)
extern bool   VWS_Long            = true;       // [VWAP SIGNALS] Long: Kurs lag ueber dem VWAP, das Tief beruehrt ihn, Schluss wieder darueber
extern bool   VWS_Short           = true;       // [VWAP SIGNALS] Short: Kurs lag unter dem VWAP, das Hoch beruehrt ihn, Schluss wieder darunter
extern ENUM_VWS_EINSTIEG VWS_Einstieg = VWSE_STANDARD; // [VWAP SIGNALS] Wann aus der Vorwarnung ein Einstieg wird
extern double VWS_DurchstichATR   = 0.2;        // [VWAP SIGNALS] Nur Modus 1: so tief muss der Docht durch den VWAP gehen (in ATR), damit eine Kerze, die gleich wieder zurueck schliesst, SELBST der Einstieg ist (Hammer). Nur beruehrt = nur Vorwarnung
extern bool   VWS_KoerperJenseits = false;      // [VWAP SIGNALS] Einstieg erst, wenn der GANZE Koerper jenseits des VWAP liegt? Aus = der Schlusskurs genuegt. An lehnt eine Engulfing ab, die auf der anderen Seite eroeffnet
extern int    VWS_MaxKerzen       = 3;          // [VWAP SIGNALS] Einstieg hoechstens so viele Kerzen nach der Vorwarnung, sonst verfaellt das Setup
extern int    VWS_TrendKerzen     = 2;          // [VWAP SIGNALS] So viele Kerzen VOR der Beruehrung muessen auf der richtigen Seite des VWAP geschlossen haben. 0 = egal
extern double VWS_NaeheATR        = 0.0;        // [VWAP SIGNALS] Vorwarnung schon bei Annaeherung: Abstand zum VWAP in ATR. 0 = erst bei Beruehrung
extern int    VWS_SperreNachReset = 3;          // [VWAP SIGNALS] Nach dem Neustart des VWAP so viele Kerzen keine Signale - dort liegt er zwangslaeufig am Kurs
extern int    VWS_ScanKerzen      = 1000;       // [VWAP SIGNALS] So weit zurueck werden Signale gezeichnet (hoechstens 2000). Der VWAP wird dafuer weiter zurueck GERECHNET, die blaue Linie aber nur ueber Linien_Kerzen GEZEICHNET
extern int    VWS_WarnCode        = 108;        // [VWAP SIGNALS] Zeichen der Vorwarnung (Wingdings): 108 = dicker Punkt, 159 = kleiner Punkt
extern color  VWS_WarnFarbe       = clrGold;    // [VWAP SIGNALS] Farbe des Vorwarn-Punktes
extern int    VWS_WarnGroesse     = 1;          // [VWAP SIGNALS] Groesse des Punktes (1-5)
extern bool   VWS_Warn_Zeigen     = true;       // [VWAP SIGNALS] Vorwarn-Punkte ueberhaupt zeichnen? Aus = nur die Einstiegs-Pfeile
extern bool   VWS_Pfeil_Zeigen    = true;       // [VWAP SIGNALS] Einstiegs-Pfeile zeichnen?
extern int    VWS_WarnWegKerzen   = 0;          // [VWAP SIGNALS] Ein Punkt OHNE Pfeil verschwindet nach so vielen Kerzen wieder. 0 = sobald das Setup verfaellt (VWS_MaxKerzen). Ein neuer Punkt loescht einen alten ohne Pfeil immer
extern color  VWS_WarnFarbeLong   = clrLimeGreen; // [VWAP SIGNALS] Farbe des Vorwarn-Punktes LONG. clrNONE = VWS_WarnFarbe
extern color  VWS_WarnFarbeShort  = clrRed;     // [VWAP SIGNALS] Farbe des Vorwarn-Punktes SHORT. clrNONE = VWS_WarnFarbe
extern int    VWS_LongCode        = 233;        // [VWAP SIGNALS] Zeichen des Long-Einstiegs: 233 = gefuellter Pfeil hoch
extern int    VWS_ShortCode       = 234;        // [VWAP SIGNALS] Zeichen des Short-Einstiegs: 234 = gefuellter Pfeil runter
extern color  VWS_LongFarbe       = clrLime;    // [VWAP SIGNALS] Farbe des Long-Pfeils
extern color  VWS_ShortFarbe      = clrRed;     // [VWAP SIGNALS] Farbe des Short-Pfeils
extern int    VWS_PfeilGroesse    = 2;          // [VWAP SIGNALS] Groesse der Pfeile (1-5)
extern double VWS_AbstandATR      = 0.3;        // [VWAP SIGNALS] Abstand der Zeichen zur Kerze in ATR
extern bool   VWS_Alarm_Warnung   = true;       // [VWAP ALERT] Alarm bei einer Vorwarnung
extern bool   VWS_Alarm_Einstieg  = true;       // [VWAP ALERT] Alarm bei einem Einstieg
extern bool   VWS_Alarm_Fenster   = true;       // [VWAP ALERT] Das kleine Alert-Fenster von MT4
extern bool   VWS_Alarm_Ton       = false;      // [VWAP ALERT] Zusaetzlich einen Ton
extern string VWS_Alarm_Datei     = "alert.wav"; // [VWAP ALERT] Klangdatei aus MQL4/Sounds
extern bool   VWS_Alarm_Push      = false;      // [VWAP ALERT] Push-Nachricht aufs Handy. Braucht die MetaQuotes-ID im Terminal
extern bool   VWS_Alarm_Mail      = false;      // [VWAP ALERT] E-Mail. Braucht die Mail-Einstellungen im Terminal

extern string Note_12e = "===== 35. EMA-LINIEN =====";  // .
extern bool   EMA_An        = true;         // [EMA] beim Start eingeschaltet?
extern int    EMA_Periode   = 8;            // [EMA] Periode (Vorbild EMA8-VWAP-Cross-Pro V.25: 8)
extern ENUM_MA_METHOD EMA_Methode = MODE_EMA;      // [EMA] Rechenart
extern ENUM_APPLIED_PRICE EMA_Preis = PRICE_CLOSE; // [EMA] Kursquelle
extern ENUM_ATR_TF EMA_Zeit = ATF_CHART;    // [EMA] Zeiteinheit (0 = wie der Chart)
extern color  EMA_Farbe     = clrWhite;     // [EMA] Farbe, wenn die Faerbung nach Trend aus ist
extern int    EMA_Breite    = 2;            // [EMA] Linienstaerke
extern color  EMA_FarbeAuf  = clrLimeGreen; // [EMA] Farbe bei steigender Linie
extern color  EMA_FarbeAb   = clrTomato;    // [EMA] Farbe bei fallender Linie
extern ENUM_EMA_PRESET EMA_Preset = EP_EMA8;   // [EMA] Welche Linien: 1 = EMA 8 weiss | 2 = 5/8/13 | 3 = 21/50/200 | 4 = Fibonacci 5 bis 377 | 5 = eigene (MA-LINIE 1 bis 10 weiter unten). Der Knopf EMA im Panel schaltet durch
extern ENUM_EMA_FARBE  EMA_Farbmodus = EF_FEST; // [EMA] Nur Preset 1 bis 4: 1 = feste Farben | 2 = nach Kurslage | 3 = nach Richtung der Linie (Farben EMA_FarbeAuf / EMA_FarbeAb)
extern color  EMA_FarbeUeber = clrLimeGreen;   // [EMA] Farbmodus 2: Kurs UEBER der Linie
extern color  EMA_FarbeUnter = clrCrimson;     // [EMA] Farbmodus 2: Kurs UNTER der Linie
extern bool   EMA_VorKerzen  = true;           // [EMA] Linien VOR die Kerzen legen? false = dahinter. Preset 5 hat eigene Schalter je Linie
extern bool   EMA_HandelZeigen = true;         // [EMA] Die Handels-EMA (EMA_Periode) zusaetzlich weiss zeichnen, wenn sie im Preset fehlt - etwa bei 21/50/200

extern string Note_12g = "===== 36. ZEICHENLINIEN =====";  // .
extern int    Linien_Kerzen = 300;   // [LINES] ueber so viele Kerzen werden EMA und VWAP gezeichnet. Jede Kerze kostet ein Chart-Objekt je Linie
extern bool   EMA_UeberVWAP = true;  // [LINES] EMA ueber dem VWAP zeichnen? (Vorbild V.25: ja)

extern string Note_Vwap = "===== 37. LINIEN: GEMEINSAME LAENGE =====";  // .
extern bool    Lines_CommonBars    = false;   // [LINES] Fuer die EMA-Kurven UND die VWAP-Linie dieselbe Kerzenzahl verwenden, damit alle Linien am selben Punkt aufhoeren? false = jede Linie behaelt ihre eigene Zahl
extern int     Lines_CommonBarsN   = 1000;    // [LINES] Nur bei Lines_CommonBars: die gemeinsame Kerzenzahl (10 bis 5000)

extern string Note_EBN = "===== 38. EBENEN: WER LIEGT VORN (Manager 16) =====";  // .
extern ENUM_EBENEN Ebenen_Modus    = EB_STANDARD; // [EBENEN] Reihenfolge der Chart-Grafik. MT4 hat keine Ebenen: was zuletzt entsteht, liegt oben
extern int     Ebene_EMA           = 10;      // [EBENEN] Nur bei Modus 4. Kleine Zahl = weiter hinten, grosse = weiter vorn
extern int     Ebene_VWAP          = 20;      // [EBENEN] Nur bei Modus 4
extern int     Ebene_Marken        = 30;      // [EBENEN] Nur bei Modus 4 - Kursmarken
extern int     Ebene_Signale       = 40;      // [EBENEN] Nur bei Modus 4 - Signalpfeile
extern int     Ebene_RLevel        = 45;      // [EBENEN] Nur bei Modus 4 - R-Level-Linien
extern int     Ebene_Sweeps        = 50;      // [EBENEN] Nur bei Modus 4
extern int     Ebene_Extrem        = 60;      // [EBENEN] Nur bei Modus 4 - Extrempunkte

extern string Note_RRL = "===== 39. R-LEVEL-LINIEN AN DEN SIGNALPFEILEN (Manager 17) =====";  // .
extern bool    RRL_Active          = false;   // [R-LEVEL] Linien an den Signalpfeilen zeichnen? Haengt an den Signalpfeilen - ohne die gibt es keine Linien
extern bool    RRL_Labels          = true;    // [R-LEVEL] Linien beschriften (Entry, SL, 1R, 1.5R ...)?
extern int     RRL_MaxSets         = 10;      // [R-LEVEL] Nur die Linien der letzten so vielen Signale stehen lassen. Jedes Signal kostet bis zu 18 Chart-Objekte
extern ENUM_RRL_EXT RRL_ExtendMode = RREX_FIXED; // [R-LEVEL] Wie weit die Linien nach rechts laufen
extern int     RRL_ExtendBars      = 6;       // [R-LEVEL] Zahl der Kerzen dazu, je nach Auswahl darueber
extern int     RRL_LineWidth       = 2;       // [R-LEVEL] Dicke der Einstiegs- und Stopplinie (1 bis 5)
extern int     RRL_LevelWidth      = 1;       // [R-LEVEL] Dicke der Ziel-Linien (1 bis 5)
extern ENUM_LINE_STYLE RRL_Style      = STYLE_SOLID; // [R-LEVEL] Linienart von Einstiegs- und Stopplinie
extern ENUM_LINE_STYLE RRL_LevelStyle = STYLE_SOLID; // [R-LEVEL] Linienart der GANZEN Ziel-Stufen (1R, 2R, 3R ...)
extern ENUM_LINE_STYLE RRL_HalbStyle  = STYLE_DASH;  // [R-LEVEL] Linienart der HALBEN Stufen (0.5R, 1.5R, 2.5R ...)
extern int     RRL_FontSize        = 8;       // [R-LEVEL] Schriftgroesse der Beschriftung
extern bool    RRL_Background      = true;    // [R-LEVEL] Linien HINTER die Kerzen legen?
extern color   RRL_EntryColor      = clrWhite; // [R-LEVEL] Farbe der Einstiegslinie
extern color   RRL_SlColor         = clrRed;  // [R-LEVEL] Farbe der Stopplinie
extern string  RRL_TextEntry       = "Entry"; // [R-LEVEL] Beschriftung der Einstiegslinie
extern string  RRL_TextSL          = "SL";    // [R-LEVEL] Beschriftung der Stopplinie, solange RRL_SLIsMinus1R aus ist
extern bool    RRL_SLIsMinus1R     = true;    // [R-LEVEL] Die Stopplinie IST die Stufe -1 R - sie liegt ja auf demselben Kurs. An: die Stopplinie traegt die Beschriftung darunter, und die Stufe -1 R wird NICHT noch einmal darueber gezeichnet. Aus: beide werden gezeichnet und liegen uebereinander
extern string  RRL_TextSLR         = "-1R (SL)"; // [R-LEVEL] Beschriftung der Stopplinie, wenn RRL_SLIsMinus1R an ist
extern ENUM_RRL_ENT RRL_EntryRef   = RREN_CLOSE; // [R-LEVEL] Was als Einstieg gilt
extern ENUM_RRL_SL  RRL_SLMode     = RRSL_CANDLE; // [R-LEVEL] Woran der Stop haengt. Daraus wird 1 R gerechnet
extern double  RRL_SLBufferPips    = 0;       // [R-LEVEL] Zusaetzlicher Abstand des Stops in Pips
extern int     RRL_SLSwingBars     = 5;       // [R-LEVEL] Nur bei Stop-Auswahl 1: ueber so viele Kerzen wird das Extrem gesucht
extern double  RRL_SLATR           = 1.0;     // [R-LEVEL] Nur bei Stop-Auswahl 2: Vielfaches des ATR

extern string Note_MRL = "===== 40. R-LEVEL AN DER EIGENEN POSITION (Manager 18) =====";  // .
extern bool    MRL_Active          = true;    // [MRL] Bei einer EIGENEN offenen Position Einstieg, Stop und Ziel als Linien zeichnen? Auch bei einem Trade, den du selbst per Knopf eroeffnet hast
extern int     MRL_ExtendBars      = 3;       // [MRL] Wieviele Kerzen die Linien nach RECHTS reichen, gerechnet ab der Einstiegskerze
extern bool    MRL_VonEinstieg     = true;    // [MRL] Links an der Einstiegskerze beginnen? NEIN = die Linien haengen an der aktuellen Kerze
extern double  MRL_Ziel_R          = 2.0;     // [MRL] Bei wieviel R die Ziellinie liegt. 2.0 = doppelter Stopp-Abstand. 0 = den echten Take-Profit der Order nehmen
extern bool    MRL_Zeige_1R        = false;   // [MRL] Zusaetzlich die 1R-Linie zeichnen?
extern bool    MRL_Zeige_3R        = false;   // [MRL] Zusaetzlich die 3R-Linie zeichnen?
extern bool    MRL_Stufen          = true;    // [MRL] Auch die einzelnen Stufen zeichnen, die unter 27. R-LEVEL: DIE EINZELNEN STUFEN eingeschaltet sind? Ihre Werte stehen unter 84. R-LEVEL: STUFENWERTE (z.B. -2.3). Was schon als TP, 1R oder 3R dasteht, kommt nicht doppelt
extern ENUM_LINE_STYLE MRL_Style      = STYLE_SOLID; // [MRL] Linienart von Einstieg, Stop und Ziel
extern ENUM_LINE_STYLE MRL_StufenStyle = STYLE_SOLID; // [MRL] Linienart der GANZEN Stufen (1R, 2R, 3R ...)
extern ENUM_LINE_STYLE MRL_HalbStyle  = STYLE_DASH;  // [MRL] Linienart der HALBEN Stufen (0.5R, 1.5R, 2.5R ...)
extern color   MRL_EntryColor      = clrWhite;      // [MRL] Farbe der Einstiegslinie
extern color   MRL_SlColor         = clrRed;        // [MRL] Farbe der Stopplinie
extern color   MRL_TpColor         = clrLimeGreen;  // [MRL] Farbe der Ziellinie
extern int     MRL_Width           = 2;       // [MRL] Liniendicke (1 bis 5)
extern int     MRL_FontSize        = 8;       // [MRL] Schriftgroesse der Beschriftung
extern bool    MRL_Labels          = true;    // [MRL] Linien beschriften (Entry, SL, TP)?
extern bool    MRL_Background      = false;   // [MRL] Linien HINTER die Kerzen legen? Ab Werk davor
extern bool    MRL_FremdeTrades    = false;   // [MRL] Auch fuer Positionen OHNE eigene Magic zeichnen, also fuer Trades direkt aus dem Terminal? Angefasst werden sie nie, nur gezeichnet

extern string Note_RRLevels = "===== 41. R-LEVEL: DIE EINZELNEN STUFEN (Manager 20) =====";  // .
extern bool    RRL_L_N20 = false;             // [R-LEVEL] Stufe -2.0 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_N20 = clrMaroon;         // [R-LEVEL] Farbe der Stufe -2.0 R
extern bool    RRL_L_N15 = false;             // [R-LEVEL] Stufe -1.5 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_N15 = clrFireBrick;      // [R-LEVEL] Farbe der Stufe -1.5 R
extern bool    RRL_L_N10 = false;             // [R-LEVEL] Stufe -1.0 R als EIGENE Linie zeichnen? Normalerweise nicht noetig: die Stopplinie liegt schon genau auf diesem Kurs. Solange RRL_SLIsMinus1R an ist, wird dieser Schalter uebergangen, damit nicht zwei Linien uebereinander liegen Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_N10 = clrRed;            // [R-LEVEL] Farbe der eigenen Stufe -1.0 R
extern bool    RRL_L_MID = false;             // [R-LEVEL] Stufe -0.5 R (halber Stop) zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_MID = clrOrange;         // [R-LEVEL] Farbe der Stufe -0.5 R
extern bool    RRL_L_05  = false;             // [R-LEVEL] Stufe 0.5 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_05  = clrGreen;          // [R-LEVEL] Farbe der Stufe 0.5 R
extern bool    RRL_L_10  = true;               // [R-LEVEL] Stufe 1 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_10  = clrYellow;         // [R-LEVEL] Farbe der Stufe 1 R
extern bool    RRL_L_15  = true;               // [R-LEVEL] Stufe 1.5 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_15  = clrWhite;          // [R-LEVEL] Farbe der Stufe 1.5 R (gestrichelt ueber RRL_HalbStyle)
extern bool    RRL_L_20  = true;               // [R-LEVEL] Stufe 2 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_20  = clrLimeGreen;      // [R-LEVEL] Farbe der Stufe 2 R
extern bool    RRL_L_25  = false;             // [R-LEVEL] Stufe 2.5 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_25  = clrDarkGreen;      // [R-LEVEL] Farbe der Stufe 2.5 R
extern bool    RRL_L_30  = false;              // [R-LEVEL] Stufe 3 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_30  = clrLimeGreen;      // [R-LEVEL] Farbe der Stufe 3 R
extern bool    RRL_L_40  = false;              // [R-LEVEL] Stufe 4 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_40  = clrYellow;         // [R-LEVEL] Farbe der Stufe 4 R
extern bool    RRL_L_50  = false;              // [R-LEVEL] Stufe 5 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_50  = clrAqua;           // [R-LEVEL] Farbe der Stufe 5 R
extern bool    RRL_L_60  = false;             // [R-LEVEL] Stufe 6 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_60  = clrDarkTurquoise;  // [R-LEVEL] Farbe der Stufe 6 R
extern bool    RRL_L_70  = false;             // [R-LEVEL] Stufe 7 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_70  = clrOrange;         // [R-LEVEL] Farbe der Stufe 7 R
extern bool    RRL_L_80  = false;             // [R-LEVEL] Stufe 8 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_80  = clrDeepPink;       // [R-LEVEL] Farbe der Stufe 8 R
extern bool    RRL_L_90  = false;             // [R-LEVEL] Stufe 9 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_90  = clrMediumOrchid;   // [R-LEVEL] Farbe der Stufe 9 R
extern bool    RRL_L_100 = false;             // [R-LEVEL] Stufe 10 R zeichnen? Gilt auch an der eigenen Position (MRL_Stufen). Wert unter 84.
extern color   RRL_C_100 = clrWhite;          // [R-LEVEL] Farbe der Stufe 10 R

extern string Note_MA = "===== 42. MA-LINIEN IM CHART (NUR ANZEIGE) (Manager 21) =====";  // .
extern bool    MA_Master_Active    = true;     // [MA LINES] Hauptschalter. false = keine einzige Linie, egal was unten steht
extern ENUM_MA_DRAW MA_DrawMode    = MAD_CURVE; // [MA LINES] 1 = echte Kurve, wie eine normale EMA/SMA im Chart | 0 = nur eine waagerechte Linie auf dem aktuellen Wert
extern int     MA_CurveBars        = 500;      // [MA LINES] Nur bei Kurve: so viele Kerzen zurueck wird gezeichnet. Auf H1 sind 300 rund 12 Tage. 0 = so weit die Historie im Chart reicht (hoechstens 5000). Je Kerze ein Chart-Objekt - nach dem ersten Aufbau wird nur noch nachgezogen
extern bool    MA_Background       = false;    // [MA LINES] Linien hinter die Kerzen legen? false = darueber, so wie eine normale MA im Chart liegt
extern ENUM_MA_ORDER MA_DrawOrder  = MAO_SLOWPER_BACK; // [MA LINES] Wer liegt bei Ueberschneidung oben? Ab Werk 2: nach Periode, die langsamste Linie ganz hinten und die schnellste vorn - unabhaengig davon, in welchem Feld sie steht. Bis V.208 stand hier 0, also nach Nummer
extern string  Layer_MA_List       = "";       // [MA LINES] Nur bei Auswahl 4: die Linien-Nummern in der Reihenfolge, in der sie angelegt werden, z.B. 10,9,8,3,2,1. Die ERSTE Zahl liegt ganz hinten, die letzte ganz vorn. Was fehlt, wird hinten drangehaengt
extern bool    MA_ShowLabel        = true;     // [MA LINES] Hauptschalter fuer die Beschriftungen. Welche Linie wirklich eine bekommt, steht bei MA01_ShowLabel bis MA10_ShowLabel - die stehen ab Werk alle auf false
extern int     MA_LabelShiftBars   = 3;        // [MA LINES] Gemeinsamer Abstand der Beschriftung in Kerzen (0-50). Gilt fuer jede Linie, die bei MAxx_LabelShiftBars -1 stehen hat
extern int     MA_LabelSize        = 8;        // [MA LINES] Schriftgroesse der Beschriftung
extern string  MA_LabelSep         = " ";      // [MA LINES] Trennzeichen in der Beschriftung

extern string Note_MA01 = "===== 43. MA-LINIE 1 (Manager 22) =====";  // .
extern bool    MA01_Active        = true ;    // [MA 1] Diese Linie zeichnen?
extern ENUM_MA_TF MA01_Timeframe  = MATF_CURRENT; // [MA 1] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA01_Period        = 5;       // [MA 1] Periode
extern ENUM_MA_METHOD MA01_Method = MODE_EMA; // [MA 1] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA01_AppliedPrice = PRICE_CLOSE; // [MA 1] Preisbasis
extern bool    MA01_DynamicColor  = false;    // [MA 1] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber" (steht hier auf false, damit die Linie durchgehend weiss bleibt)
extern color   MA01_ColorAbove    = C'239,83,80'  ; // [MA 1] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false). Aus der 5/8/13-Strategie: rot    #EF5350
extern color   MA01_ColorBelow    = clrCrimson;   // [MA 1] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA01_Width         = 2;        // [MA 1] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA01_Style = STYLE_SOLID; // [MA 1] Linienart
extern bool    MA01_ShowLabel     = false;    // [MA 1] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA01_LabelShiftBars = -1;      // [MA 1] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA01_Background = MAEB_GEMEINSAM; // [MA 1] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA02 = "===== 44. MA-LINIE 2 (Manager 23) =====";  // .
extern bool    MA02_Active        = true ;    // [MA 2] Diese Linie zeichnen?
extern ENUM_MA_TF MA02_Timeframe  = MATF_CURRENT; // [MA 2] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA02_Period        = 8;       // [MA 2] Periode
extern ENUM_MA_METHOD MA02_Method = MODE_EMA; // [MA 2] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA02_AppliedPrice = PRICE_CLOSE; // [MA 2] Preisbasis
extern bool    MA02_DynamicColor  = false;    // [MA 2] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber" (steht hier auf false, damit die Linie durchgehend rot bleibt)
extern color   MA02_ColorAbove    = C'65,105,225' ; // [MA 2] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false). Aus der 5/8/13-Strategie: blau   #4169E1
extern color   MA02_ColorBelow    = clrCrimson;   // [MA 2] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA02_Width         = 2;        // [MA 2] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA02_Style = STYLE_SOLID; // [MA 2] Linienart
extern bool    MA02_ShowLabel     = false;    // [MA 2] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA02_LabelShiftBars = -1;      // [MA 2] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA02_Background = MAEB_GEMEINSAM; // [MA 2] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA03 = "===== 45. MA-LINIE 3 (Manager 24) =====";  // .
extern bool    MA03_Active        = true ;    // [MA 3] Diese Linie zeichnen?
extern ENUM_MA_TF MA03_Timeframe  = MATF_CURRENT; // [MA 3] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA03_Period        = 13;       // [MA 3] Periode
extern ENUM_MA_METHOD MA03_Method = MODE_EMA; // [MA 3] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA03_AppliedPrice = PRICE_CLOSE; // [MA 3] Preisbasis
extern bool    MA03_DynamicColor  = false;    // [MA 3] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber" (steht hier auf false, damit die Linie durchgehend blau bleibt)
extern color   MA03_ColorAbove    = C'147,112,219'; // [MA 3] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false). Aus der 5/8/13-Strategie: purple #9370DB
extern color   MA03_ColorBelow    = clrCrimson;   // [MA 3] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA03_Width         = 2;        // [MA 3] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA03_Style = STYLE_SOLID; // [MA 3] Linienart
extern bool    MA03_ShowLabel     = false;    // [MA 3] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA03_LabelShiftBars = -1;      // [MA 3] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA03_Background = MAEB_GEMEINSAM; // [MA 3] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA04 = "===== 46. MA-LINIE 4 (Manager 25) =====";  // .
extern bool    MA04_Active        = false;    // [MA 4] Diese Linie zeichnen?
extern ENUM_MA_TF MA04_Timeframe  = MATF_CURRENT; // [MA 4] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA04_Period        = 21;       // [MA 4] Periode
extern ENUM_MA_METHOD MA04_Method = MODE_EMA; // [MA 4] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA04_AppliedPrice = PRICE_CLOSE; // [MA 4] Preisbasis
extern bool    MA04_DynamicColor  = true;     // [MA 4] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA04_ColorAbove    = clrLimeGreen; // [MA 4] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA04_ColorBelow    = clrCrimson;   // [MA 4] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA04_Width         = 2;        // [MA 4] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA04_Style = STYLE_SOLID; // [MA 4] Linienart
extern bool    MA04_ShowLabel     = false;    // [MA 4] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA04_LabelShiftBars = -1;      // [MA 4] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA04_Background = MAEB_GEMEINSAM; // [MA 4] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA05 = "===== 47. MA-LINIE 5 (Manager 26) =====";  // .
extern bool    MA05_Active        = false;    // [MA 5] Diese Linie zeichnen?
extern ENUM_MA_TF MA05_Timeframe  = MATF_CURRENT; // [MA 5] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA05_Period        = 55;       // [MA 5] Periode
extern ENUM_MA_METHOD MA05_Method = MODE_EMA; // [MA 5] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA05_AppliedPrice = PRICE_CLOSE; // [MA 5] Preisbasis
extern bool    MA05_DynamicColor  = true;     // [MA 5] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA05_ColorAbove    = clrLimeGreen; // [MA 5] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA05_ColorBelow    = clrCrimson;   // [MA 5] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA05_Width         = 2;        // [MA 5] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA05_Style = STYLE_SOLID; // [MA 5] Linienart
extern bool    MA05_ShowLabel     = false;    // [MA 5] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA05_LabelShiftBars = -1;      // [MA 5] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA05_Background = MAEB_GEMEINSAM; // [MA 5] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA06 = "===== 48. MA-LINIE 6 (Manager 27) =====";  // .
extern bool    MA06_Active        = false;    // [MA 6] Diese Linie zeichnen?
extern ENUM_MA_TF MA06_Timeframe  = MATF_CURRENT; // [MA 6] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA06_Period        = 100;       // [MA 6] Periode
extern ENUM_MA_METHOD MA06_Method = MODE_EMA; // [MA 6] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA06_AppliedPrice = PRICE_CLOSE; // [MA 6] Preisbasis
extern bool    MA06_DynamicColor  = true;     // [MA 6] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA06_ColorAbove    = clrLimeGreen; // [MA 6] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA06_ColorBelow    = clrCrimson;   // [MA 6] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA06_Width         = 2;        // [MA 6] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA06_Style = STYLE_SOLID; // [MA 6] Linienart
extern bool    MA06_ShowLabel     = false;    // [MA 6] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA06_LabelShiftBars = -1;      // [MA 6] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA06_Background = MAEB_GEMEINSAM; // [MA 6] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA07 = "===== 49. MA-LINIE 7 (Manager 28) =====";  // .
extern bool    MA07_Active        = false;    // [MA 7] Diese Linie zeichnen?
extern ENUM_MA_TF MA07_Timeframe  = MATF_CURRENT; // [MA 7] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA07_Period        = 200;       // [MA 7] Periode
extern ENUM_MA_METHOD MA07_Method = MODE_EMA; // [MA 7] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA07_AppliedPrice = PRICE_CLOSE; // [MA 7] Preisbasis
extern bool    MA07_DynamicColor  = true;     // [MA 7] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA07_ColorAbove    = clrLimeGreen; // [MA 7] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA07_ColorBelow    = clrCrimson;   // [MA 7] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA07_Width         = 2;        // [MA 7] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA07_Style = STYLE_SOLID; // [MA 7] Linienart
extern bool    MA07_ShowLabel     = false;    // [MA 7] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA07_LabelShiftBars = -1;      // [MA 7] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA07_Background = MAEB_GEMEINSAM; // [MA 7] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA08 = "===== 50. MA-LINIE 8 (Manager 29) =====";  // .
extern bool    MA08_Active        = false;    // [MA 8] Diese Linie zeichnen?
extern ENUM_MA_TF MA08_Timeframe  = MATF_CURRENT; // [MA 8] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA08_Period        = 300;       // [MA 8] Periode
extern ENUM_MA_METHOD MA08_Method = MODE_EMA; // [MA 8] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA08_AppliedPrice = PRICE_CLOSE; // [MA 8] Preisbasis
extern bool    MA08_DynamicColor  = true;     // [MA 8] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA08_ColorAbove    = clrLimeGreen; // [MA 8] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA08_ColorBelow    = clrCrimson;   // [MA 8] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA08_Width         = 2;        // [MA 8] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA08_Style = STYLE_SOLID; // [MA 8] Linienart
extern bool    MA08_ShowLabel     = false;    // [MA 8] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA08_LabelShiftBars = -1;      // [MA 8] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA08_Background = MAEB_GEMEINSAM; // [MA 8] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA09 = "===== 51. MA-LINIE 9 (Manager 30) =====";  // .
extern bool    MA09_Active        = false;    // [MA 9] Diese Linie zeichnen?
extern ENUM_MA_TF MA09_Timeframe  = MATF_CURRENT; // [MA 9] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA09_Period        = 400;       // [MA 9] Periode
extern ENUM_MA_METHOD MA09_Method = MODE_EMA; // [MA 9] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA09_AppliedPrice = PRICE_CLOSE; // [MA 9] Preisbasis
extern bool    MA09_DynamicColor  = true;     // [MA 9] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA09_ColorAbove    = clrLimeGreen; // [MA 9] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA09_ColorBelow    = clrCrimson;   // [MA 9] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA09_Width         = 2;        // [MA 9] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA09_Style = STYLE_SOLID; // [MA 9] Linienart
extern bool    MA09_ShowLabel     = false;    // [MA 9] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA09_LabelShiftBars = -1;      // [MA 9] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA09_Background = MAEB_GEMEINSAM; // [MA 9] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_MA10 = "===== 52. MA-LINIE 10 (Manager 31) =====";  // .
extern bool    MA10_Active        = false;    // [MA 10] Diese Linie zeichnen?
extern ENUM_MA_TF MA10_Timeframe  = MATF_CURRENT; // [MA 10] Zeitrahmen der Linie. Chart = der des Charts
extern int     MA10_Period        = 600;       // [MA 10] Periode
extern ENUM_MA_METHOD MA10_Method = MODE_EMA; // [MA 10] Berechnungsart: 0=SMA | 1=EMA | 2=SMMA | 3=LWMA
extern ENUM_APPLIED_PRICE MA10_AppliedPrice = PRICE_CLOSE; // [MA 10] Preisbasis
extern bool    MA10_DynamicColor  = true;     // [MA 10] Farbe nach Kurslage? true = gruen wenn der Kurs darueber liegt, rot wenn darunter. false = immer die Farbe "ueber"
extern color   MA10_ColorAbove    = clrLimeGreen; // [MA 10] Farbe, wenn der Kurs UEBER der Linie liegt (und feste Farbe bei DynamicColor = false)
extern color   MA10_ColorBelow    = clrCrimson;   // [MA 10] Farbe, wenn der Kurs UNTER der Linie liegt
extern int     MA10_Width         = 2;        // [MA 10] Linienbreite (1-5)
extern ENUM_LINE_STYLE MA10_Style = STYLE_SOLID; // [MA 10] Linienart
extern bool    MA10_ShowLabel     = false;    // [MA 10] Beschriftung dieser Linie anzeigen? Braucht zusaetzlich den Hauptschalter MA_ShowLabel
extern int     MA10_LabelShiftBars = -1;      // [MA 10] Beschriftung so viele Kerzen rechts neben der letzten Kerze. -1 = der gemeinsame Wert aus MA_LabelShiftBars
extern ENUM_MA_EBENE MA10_Background = MAEB_GEMEINSAM; // [MA 10] Diese eine Linie vor oder hinter die Kerzen legen?

extern string Note_Lvl = "===== 53. KURSMARKEN: TAG / WOCHE / MONAT (Manager 32) =====";  // .
extern bool    Lvl_Master_Active   = false;    // [PRICE LEVELS] Hauptschalter. false = keine einzige Linie, egal was unten steht
extern ENUM_LVL_SPAN Lvl_Span      = LVLS_FULL; // [PRICE LEVELS] 0 = ueber die ganze Chartbreite | 1 = nur ueber die zugehoerige Periode
extern bool    Lvl_ShowLabel       = true;     // [PRICE LEVELS] Beschriftung an der Linie anzeigen?
extern int     Lvl_LabelShiftBars  = 3;        // [PRICE LEVELS] Beschriftung so viele Kerzen rechts neben der letzten Kerze (0-50)
extern int     Lvl_LabelSize       = 8;        // [PRICE LEVELS] Schriftgroesse der Beschriftung
extern bool    Lvl_Kasten          = true;     // [PRICE LEVELS] Beschriftung in einen Kasten MITTIG auf die Linie setzen? Der Kasten deckt die Linie dort ab, die Schrift bleibt lesbar. AUS = nur Text, ebenfalls mittig auf der Linie
extern int     Lvl_Kasten_Breite   = 0;        // [PRICE LEVELS] Breite des Kastens in Pixeln. 0 = passend zur Schrift
extern int     Lvl_Kasten_Hoehe    = 0;        // [PRICE LEVELS] Hoehe des Kastens in Pixeln. 0 = passend zur Schrift
extern int     Lvl_Kasten_Rand     = 4;        // [PRICE LEVELS] Nur bei Breite oder Hoehe 0: Luft zwischen Schrift und Rahmen in Pixeln
extern color   Lvl_Kasten_Farbe    = clrNONE;  // [PRICE LEVELS] Hintergrund des Kastens. clrNONE = die Hintergrundfarbe des Charts, dann wirkt es wie eine Luecke in der Linie
extern color   Lvl_Kasten_Rahmen   = clrNONE;  // [PRICE LEVELS] Rahmenfarbe. clrNONE = die Farbe der Linie
extern color   Lvl_Kasten_Schrift  = clrNONE;  // [PRICE LEVELS] Schriftfarbe im Kasten. clrNONE = die Farbe der Linie
extern bool    Lvl_Background      = false;    // [PRICE LEVELS] Linien hinter die Kerzen legen? false = darueber

extern string Note_Lvl1 = "===== 54. KURSMARKE 1: Tages-Open (Manager 33) =====";  // .
extern bool    Lvl1_Active        = true;    // [LEVEL 1] Tages-Open zeichnen?
extern color   Lvl1_Color         = clrGold        ; // [LEVEL 1] Farbe der Linie
extern int     Lvl1_Width         = 1;        // [LEVEL 1] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl1_Style = STYLE_DOT ; // [LEVEL 1] Linienart
extern string  Lvl1_Text          = "-Day-Open-"; // [LEVEL 1] Beschriftung (leer = keine)

extern string Note_Lvl2 = "===== 55. KURSMARKE 2: Gestern-Close (Manager 34) =====";  // .
extern bool    Lvl2_Active        = false;    // [LEVEL 2] Gestern-Close zeichnen?
extern color   Lvl2_Color         = clrOrange      ; // [LEVEL 2] Farbe der Linie
extern int     Lvl2_Width         = 1;        // [LEVEL 2] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl2_Style = STYLE_DOT ; // [LEVEL 2] Linienart
extern string  Lvl2_Text          = "-Yesterday-Close-"; // [LEVEL 2] Beschriftung (leer = keine)

extern string Note_Lvl3 = "===== 56. KURSMARKE 3: Wochen-Open (Manager 35) =====";  // .
extern bool    Lvl3_Active        = false;    // [LEVEL 3] Wochen-Open zeichnen?
extern color   Lvl3_Color         = clrDeepSkyBlue ; // [LEVEL 3] Farbe der Linie
extern int     Lvl3_Width         = 1;        // [LEVEL 3] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl3_Style = STYLE_DASH; // [LEVEL 3] Linienart
extern string  Lvl3_Text          = "-Week-Open-"; // [LEVEL 3] Beschriftung (leer = keine)

extern string Note_Lvl4 = "===== 57. KURSMARKE 4: Monats-Open (Manager 36) =====";  // .
extern bool    Lvl4_Active        = false;    // [LEVEL 4] Monats-Open zeichnen?
extern color   Lvl4_Color         = clrMediumOrchid; // [LEVEL 4] Farbe der Linie
extern int     Lvl4_Width         = 1;        // [LEVEL 4] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl4_Style = STYLE_DASH; // [LEVEL 4] Linienart
extern string  Lvl4_Text          = "-Month-Open-"; // [LEVEL 4] Beschriftung (leer = keine)

extern string Note_Lvl5 = "===== 58. KURSMARKE 5: Gestern-Open (Manager 37) =====";  // .
extern bool    Lvl5_Active        = false;    // [LEVEL 5] Gestern-Open zeichnen?
extern color   Lvl5_Color         = clrOrange      ; // [LEVEL 5] Farbe der Linie
extern int     Lvl5_Width         = 1;        // [LEVEL 5] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl5_Style = STYLE_DOT  ; // [LEVEL 5] Linienart
extern string  Lvl5_Text          = "-Yesterday-Open-"; // [LEVEL 5] Beschriftung (leer = keine)

extern string Note_Lvl6 = "===== 59. KURSMARKE 6: Gestern-Hoch (Manager 38) =====";  // .
extern bool    Lvl6_Active        = true;    // [LEVEL 6] Gestern-Hoch zeichnen?
extern color   Lvl6_Color         = clrTomato      ; // [LEVEL 6] Farbe der Linie
extern int     Lvl6_Width         = 1;        // [LEVEL 6] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl6_Style = STYLE_DOT  ; // [LEVEL 6] Linienart
extern string  Lvl6_Text          = "-Yesterday-High-"; // [LEVEL 6] Beschriftung (leer = keine)

extern string Note_Lvl7 = "===== 60. KURSMARKE 7: Gestern-Tief (Manager 39) =====";  // .
extern bool    Lvl7_Active        = true;    // [LEVEL 7] Gestern-Tief zeichnen?
extern color   Lvl7_Color         = clrTomato      ; // [LEVEL 7] Farbe der Linie
extern int     Lvl7_Width         = 1;        // [LEVEL 7] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl7_Style = STYLE_DOT  ; // [LEVEL 7] Linienart
extern string  Lvl7_Text          = "-Yesterday-Low-"; // [LEVEL 7] Beschriftung (leer = keine)

extern string Note_Lvl8 = "===== 61. KURSMARKE 8: Heute-Hoch (Manager 40) =====";  // .
extern bool    Lvl8_Active        = false;    // [LEVEL 8] Heute-Hoch zeichnen?
extern color   Lvl8_Color         = clrGold        ; // [LEVEL 8] Farbe der Linie
extern int     Lvl8_Width         = 1;        // [LEVEL 8] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl8_Style = STYLE_DASH ; // [LEVEL 8] Linienart
extern string  Lvl8_Text          = "-Today-High-"; // [LEVEL 8] Beschriftung (leer = keine)

extern string Note_Lvl9 = "===== 62. KURSMARKE 9: Heute-Tief (Manager 41) =====";  // .
extern bool    Lvl9_Active        = false;    // [LEVEL 9] Heute-Tief zeichnen?
extern color   Lvl9_Color         = clrGold        ; // [LEVEL 9] Farbe der Linie
extern int     Lvl9_Width         = 1;        // [LEVEL 9] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl9_Style = STYLE_DASH ; // [LEVEL 9] Linienart
extern string  Lvl9_Text          = "-Today-Low-"; // [LEVEL 9] Beschriftung (leer = keine)

extern string Note_Lvl10 = "===== 63. KURSMARKE 10: Wochen-Hoch (Manager 42) =====";  // .
extern bool    Lvl10_Active        = false;    // [LEVEL 10] Wochen-Hoch zeichnen?
extern color   Lvl10_Color         = clrDeepSkyBlue ; // [LEVEL 10] Farbe der Linie
extern int     Lvl10_Width         = 1;        // [LEVEL 10] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl10_Style = STYLE_DASH ; // [LEVEL 10] Linienart
extern string  Lvl10_Text          = "-Week-High-"; // [LEVEL 10] Beschriftung (leer = keine)

extern string Note_Lvl11 = "===== 64. KURSMARKE 11: Wochen-Tief (Manager 43) =====";  // .
extern bool    Lvl11_Active        = false;    // [LEVEL 11] Wochen-Tief zeichnen?
extern color   Lvl11_Color         = clrDeepSkyBlue ; // [LEVEL 11] Farbe der Linie
extern int     Lvl11_Width         = 1;        // [LEVEL 11] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl11_Style = STYLE_DASH ; // [LEVEL 11] Linienart
extern string  Lvl11_Text          = "-Week-Low-"; // [LEVEL 11] Beschriftung (leer = keine)

extern string Note_Lvl12 = "===== 65. KURSMARKE 12: Vorwoche-Open (Manager 44) =====";  // .
extern bool    Lvl12_Active        = false;    // [LEVEL 12] Vorwoche-Open zeichnen?
extern color   Lvl12_Color         = clrSteelBlue   ; // [LEVEL 12] Farbe der Linie
extern int     Lvl12_Width         = 1;        // [LEVEL 12] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl12_Style = STYLE_DOT  ; // [LEVEL 12] Linienart
extern string  Lvl12_Text          = "-Prev-Week-Open-"; // [LEVEL 12] Beschriftung (leer = keine)

extern string Note_Lvl13 = "===== 66. KURSMARKE 13: Vorwoche-Close (Manager 45) =====";  // .
extern bool    Lvl13_Active        = false;    // [LEVEL 13] Vorwoche-Close zeichnen?
extern color   Lvl13_Color         = clrSteelBlue   ; // [LEVEL 13] Farbe der Linie
extern int     Lvl13_Width         = 1;        // [LEVEL 13] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl13_Style = STYLE_DOT  ; // [LEVEL 13] Linienart
extern string  Lvl13_Text          = "-Prev-Week-Close-"; // [LEVEL 13] Beschriftung (leer = keine)

extern string Note_Lvl14 = "===== 67. KURSMARKE 14: Vorwoche-Hoch (Manager 46) =====";  // .
extern bool    Lvl14_Active        = false;    // [LEVEL 14] Vorwoche-Hoch zeichnen?
extern color   Lvl14_Color         = clrSteelBlue   ; // [LEVEL 14] Farbe der Linie
extern int     Lvl14_Width         = 1;        // [LEVEL 14] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl14_Style = STYLE_DOT  ; // [LEVEL 14] Linienart
extern string  Lvl14_Text          = "-Prev-Week-High-"; // [LEVEL 14] Beschriftung (leer = keine)

extern string Note_Lvl15 = "===== 68. KURSMARKE 15: Vorwoche-Tief (Manager 47) =====";  // .
extern bool    Lvl15_Active        = false;    // [LEVEL 15] Vorwoche-Tief zeichnen?
extern color   Lvl15_Color         = clrSteelBlue   ; // [LEVEL 15] Farbe der Linie
extern int     Lvl15_Width         = 1;        // [LEVEL 15] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl15_Style = STYLE_DOT  ; // [LEVEL 15] Linienart
extern string  Lvl15_Text          = "-Prev-Week-Low-"; // [LEVEL 15] Beschriftung (leer = keine)

extern string Note_Lvl16 = "===== 69. KURSMARKE 16: Monats-Hoch (Manager 48) =====";  // .
extern bool    Lvl16_Active        = false;    // [LEVEL 16] Monats-Hoch zeichnen?
extern color   Lvl16_Color         = clrMediumOrchid; // [LEVEL 16] Farbe der Linie
extern int     Lvl16_Width         = 1;        // [LEVEL 16] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl16_Style = STYLE_DASH ; // [LEVEL 16] Linienart
extern string  Lvl16_Text          = "-Month-High-"; // [LEVEL 16] Beschriftung (leer = keine)

extern string Note_Lvl17 = "===== 70. KURSMARKE 17: Monats-Tief (Manager 49) =====";  // .
extern bool    Lvl17_Active        = false;    // [LEVEL 17] Monats-Tief zeichnen?
extern color   Lvl17_Color         = clrMediumOrchid; // [LEVEL 17] Farbe der Linie
extern int     Lvl17_Width         = 1;        // [LEVEL 17] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl17_Style = STYLE_DASH ; // [LEVEL 17] Linienart
extern string  Lvl17_Text          = "-Month-Low-"; // [LEVEL 17] Beschriftung (leer = keine)

extern string Note_Lvl18 = "===== 71. KURSMARKE 18: Vormonat-Open (Manager 50) =====";  // .
extern bool    Lvl18_Active        = false;    // [LEVEL 18] Vormonat-Open zeichnen?
extern color   Lvl18_Color         = clrPlum        ; // [LEVEL 18] Farbe der Linie
extern int     Lvl18_Width         = 1;        // [LEVEL 18] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl18_Style = STYLE_DOT  ; // [LEVEL 18] Linienart
extern string  Lvl18_Text          = "-Prev-Month-Open-"; // [LEVEL 18] Beschriftung (leer = keine)

extern string Note_Lvl19 = "===== 72. KURSMARKE 19: Vormonat-Close (Manager 51) =====";  // .
extern bool    Lvl19_Active        = false;    // [LEVEL 19] Vormonat-Close zeichnen?
extern color   Lvl19_Color         = clrPlum        ; // [LEVEL 19] Farbe der Linie
extern int     Lvl19_Width         = 1;        // [LEVEL 19] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl19_Style = STYLE_DOT  ; // [LEVEL 19] Linienart
extern string  Lvl19_Text          = "-Prev-Month-Close-"; // [LEVEL 19] Beschriftung (leer = keine)

extern string Note_Lvl20 = "===== 73. KURSMARKE 20: Vormonat-Hoch (Manager 52) =====";  // .
extern bool    Lvl20_Active        = false;    // [LEVEL 20] Vormonat-Hoch zeichnen?
extern color   Lvl20_Color         = clrPlum        ; // [LEVEL 20] Farbe der Linie
extern int     Lvl20_Width         = 1;        // [LEVEL 20] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl20_Style = STYLE_DOT  ; // [LEVEL 20] Linienart
extern string  Lvl20_Text          = "-Prev-Month-High-"; // [LEVEL 20] Beschriftung (leer = keine)

extern string Note_Lvl21 = "===== 74. KURSMARKE 21: Vormonat-Tief (Manager 53) =====";  // .
extern bool    Lvl21_Active        = false;    // [LEVEL 21] Vormonat-Tief zeichnen?
extern color   Lvl21_Color         = clrPlum        ; // [LEVEL 21] Farbe der Linie
extern int     Lvl21_Width         = 1;        // [LEVEL 21] Linienbreite (1-5)
extern ENUM_LINE_STYLE Lvl21_Style = STYLE_DOT  ; // [LEVEL 21] Linienart
extern string  Lvl21_Text          = "-Prev-Month-Low-"; // [LEVEL 21] Beschriftung (leer = keine)

extern string Note_Sig = "===== 75. SIGNALPFEILE 5/8/13 (NUR ANZEIGE) (Manager 54) =====";  // .
extern bool    Sig_Active          = false;     // [SIGNALS] Pfeile im Chart zeichnen? Handelt NICHTS, ist nur Anzeige
extern ENUM_MA_LINIE Sig_FastLine = MLIN_1; // [SIGNALS] Die schnelle Linie. Periode, Art und Preisbasis kommen aus deren Einstellungen
extern ENUM_MA_LINIE Sig_SlowLine = MLIN_2; // [SIGNALS] Die langsame Linie
extern bool    Sig_UseTrendLine    = true;     // [SIGNALS] Dritte Linie als Richtungsfilter? Long nur wenn die langsame ueber der dritten liegt
extern ENUM_MA_LINIE Sig_TrendLine = MLIN_3; // [SIGNALS] Die dritte Linie
extern bool    Sig_RequireClose    = true;     // [SIGNALS] Regel B: die Kerze muss auf der richtigen Seite schliessen? false = das Kreuzen allein genuegt
extern bool    Sig_CloseVsAll      = true;     // [SIGNALS] Regel B streng: die Kerze muss ueber (bzw. unter) ALLEN DREI Linien schliessen, so wie es die Strategie vorschreibt. false = es genuegt die schnelle Linie
extern ENUM_MA_TF Sig_Timeframe    = MATF_CURRENT; // [SIGNALS] Zeitrahmen der Auswertung. Chart = der des Charts
extern int     Sig_Bars            = 500;      // [SIGNALS] So viele Kerzen zurueck wird nach Signalen gesucht (10-2000)
extern color   Sig_BuyColor        = clrLimeGreen; // [SIGNALS] Farbe des Kauf-Pfeils
extern color   Sig_SellColor       = clrRed;   // [SIGNALS] Farbe des Verkauf-Pfeils
extern int     Sig_BuyArrowCode    = 233;      // [SIGNALS] Symbolnummer des Kauf-Pfeils (Wingdings, 233 = Pfeil hoch)
extern int     Sig_SellArrowCode   = 234;      // [SIGNALS] Symbolnummer des Verkauf-Pfeils (Wingdings, 234 = Pfeil runter)
extern int     Sig_ArrowWidth      = 2;        // [SIGNALS] Groesse der Pfeile (1-5)
extern bool    Sig_ArrowBackground = false;    // [SIGNALS] Pfeile hinter die Kerzen legen? false = davor
extern bool    Sig_Tooltip         = true;     // [SIGNALS] Kurzinfo anzeigen, wenn man mit der Maus ueber einem Pfeil steht?
extern ENUM_SIG_OFF Sig_OffsetMode = SIGOFF_ATR; // [SIGNALS] Woran der Abstand gemessen wird. 1 = Vielfaches des ATR (passt auf jedem Symbol) | 0 = feste Pips | 2 = Prozent der Kerzenspanne
extern double  Sig_OffsetATR       = 0.6;      // [SIGNALS] Nur bei Modus 1: so viele ATR unter dem Tief bzw. ueber dem Hoch
extern int     Sig_OffsetATRPeriod = 14;       // [SIGNALS] Nur bei Modus 1: Periode des ATR fuer den Abstand
extern double  Sig_OffsetPct       = 60;       // [SIGNALS] Nur bei Modus 2: so viel Prozent der Kerzenspanne als Abstand
extern bool    Sig_OffsetMinPips_Use = false;    // [SIGNALS] Untergrenze fuer den Pfeilabstand einschalten? Der Wert daneben bleibt auch im ausgeschalteten Zustand stehen
extern double  Sig_OffsetMinPips   = 0;        // [SIGNALS] Mindestabstand in Pips, gilt in jedem Modus (0 = keiner)
extern bool    Sig_ArrowAnchor     = true;     // [SIGNALS] Pfeil am richtigen Ende verankern: Kaufpfeil haengt UNTER dem Punkt, Verkaufpfeil steht DARUEBER. Ohne das setzt MT4 das Symbol mittig auf den Punkt und die halbe Grafik ragt in die Kerze
extern double  Sig_OffsetPips      = 2;        // [SIGNALS] Abstand des Pfeils zum Docht der Kerze in Pips
extern bool    Sig_ShowText        = false;    // [SIGNALS] Zusaetzlich einen Text an den Pfeil schreiben?
extern string  Sig_BuyText         = "-LONG-"; // [SIGNALS] Text am Kauf-Pfeil
extern string  Sig_SellText        = "-SHORT-"; // [SIGNALS] Text am Verkauf-Pfeil
extern int     Sig_TextSize        = 7;        // [SIGNALS] Schriftgroesse des Textes
extern bool    Sig_Alert           = false;     // [SIGNALS] Bei einem frischen Signal das kleine Alert-Fenster von MT4 zeigen? Einzelheiten weiter unten bei SIGNAL-ALARM
extern bool    Sig_Log             = false;    // [SIGNALS] Jedes gefundene Signal ins Journal schreiben?
extern bool    Sig_LogWait          = true;    // [SIGNALS] In den Journal schreiben, wenn auf die Kurshistorie gewartet wird, und melden sobald die Pfeile stehen
extern int     Sig_LogWaitSec       = 5;       // [SIGNALS] Mindestabstand zwischen zwei solchen Meldungen in Sekunden
extern bool    Sig_IncludeCurrent  = false;    // [SIGNALS] Auch die LAUFENDE Kerze bewerten? Signal kommt frueher, kann sich aber bis zum Kerzenschluss wieder aufloesen (Repaint)
extern bool    Sig_Alert_OnCurrent = false;    // [SIGNALS] Auch fuer die laufende Kerze Alarm geben? Nur sinnvoll mit Sig_IncludeCurrent. Meldet je Kerze und Richtung genau einmal
extern ENUM_SIG_RULE  Sig_RuleMode  = SIGR_DETAIL; // [SIGNALS] Welcher Regelsatz gilt? 0 = die einfachen Schalter oben (nur Kreuzungen) | 1 = die genauen Felder hier
extern ENUM_SIG_CROSS Sig_CrossMode = SIGX_ANY;    // [SIGNALS] Nur bei RuleMode 1: was ein Signal ausloest. 6 = Kreuzung ODER Durchschlagskerze, 1 = nur die Kreuzung wie im Video, 5 = nur Durchschlagskerzen
extern ENUM_SIG_CLOSE Sig_CloseMode = SIGC_ALL3;   // [SIGNALS] Nur bei RuleMode 1: wo die Kerze schliessen muss
extern bool    Sig_MinBodyPips_Use  = false;    // [SIGNALS] Mindestkerze in Pips einschalten? Fuer eine Angabe, die auf jedem Symbol dasselbe bedeutet, siehe Sig_MinBodyATR
extern double  Sig_MinBodyPips     = 0;        // [SIGNALS] Mindestgroesse des Kerzenkoerpers in Pips (0 = egal). Filtert Signale aus winzigen Kerzen weg
extern bool    Sig_OnlyOnChange    = false;    // [SIGNALS] Nach einem Long erst wieder ein Long, wenn dazwischen ein Short kam (und umgekehrt)? Raeumt Signal-Trauben auf
extern bool    Sig_Thin_Use        = false;    // [SIGNALS] Trauben ausduennen einschalten? Die Werte darunter bleiben auch im ausgeschalteten Zustand erhalten
extern ENUM_SIG_THIN Sig_Thin_Mode = SIGTH_EXTREME; // [SIGNALS] Wie ausgeduennt wird. Wirkt nur, wenn Sig_Thin_Use an ist
extern ENUM_SIG_KEEP Sig_Thin_Keep = SIGK_2;   // [SIGNALS] Wieviele Pfeile je Traube stehen bleiben duerfen. Bei Modus 3 und 4 ohne Wirkung - die Treppe behaelt jeden Pfeil, der weiterlaeuft
extern ENUM_SIG_WIN Sig_Thin_Window = SIGW_OFF; // [SIGNALS] Eine Traube endet zusaetzlich nach so vielen Kerzen (0 = erst beim Gegensignal)
extern bool    Sig_TimeFilter      = false;    // [FILTER] Nur Signale innerhalb einer Uhrzeitspanne zulassen? Gilt fuer beide Signale
extern string  Sig_TimeFrom        = "02:00";  // [FILTER] Beginn der Spanne als HH:MM (Zeit des Brokers)
extern string  Sig_TimeTo          = "21:59";  // [FILTER] Ende der Spanne als HH:MM
extern bool    Sig_MinBodyATR_Use  = false;    // [FILTER] Mindestkerze einschalten? Der Wert darunter bleibt auch im ausgeschalteten Zustand stehen
extern double  Sig_MinBodyATR      = 0.5;      // [FILTER] Mindestgroesse des Kerzenkoerpers als Vielfaches des ATR. 0.5 = der Koerper muss halb so gross sein wie der ATR
extern bool    Sig_Cooldown_Use    = false;    // [FILTER] Wartezeit nach einem Pfeil einschalten?
extern ENUM_SIG_WIN Sig_CooldownBars = SIGW_10; // [FILTER] Nach einem Pfeil so viele Kerzen lang keinen neuen mehr zulassen
extern bool    Sig_MinGapATR_Use   = false;    // [FILTER] Mindestabstand im Preis einschalten?
extern double  Sig_MinGapATR       = 1.0;      // [FILTER] Mindestabstand zum letzten Pfeil als Vielfaches des ATR
extern bool    Sig_FirstPerDay     = false;    // [FILTER] Nur das erste Signal eines Tages zulassen, den Rest des Tages nichts mehr
extern bool    Sig_PierceUseBody   = true;     // [SIGNALS] Durchschlagskerze am KOERPER messen (Eroeffnung bis Schluss)? false = am Docht, dann genuegt es, wenn der Docht die Linien beruehrt hat
extern ENUM_MA_LINIE Sig_Body_Line = MLIN_1; // [SIGNALS RULE 2] Die Linie, die zaehlt. Ab Werk Linie 1, die EMA 5
extern bool    Sig_Body_UseBody    = false;    // [SIGNALS RULE 2] Der ganze KOERPER muss auf der richtigen Seite liegen, also auch die Eroeffnung? Ab Werk aus - dann zaehlt allein der Schlusskurs
extern bool    Sig_Body_MustCross   = true;    // [SIGNALS RULE 2] Muss die Kerze die Linie durchqueren, also unter ihr eroeffnen und darueber schliessen (bzw. umgekehrt)?
extern bool    Sig_Body_OnlyFirst  = true;     // [SIGNALS RULE 2] Nur die ERSTE Kerze nach dem Seitenwechsel melden? false = jede Kerze auf der richtigen Seite bekommt einen Pfeil
extern bool    Sig_UseOsMA         = false;    // [SIGNALS] Signale zusaetzlich durch den OsMA bestaetigen lassen?
extern ENUM_SIG_OSMA Sig_OsMA_Mode = SIGOS_NORMAL; // [SIGNALS] Wie bestaetigt wird: 0 = Kauf ueber der Mittellinie | 1 = umgekehrt | 2 = nach der Richtung | 3 = Seite UND Richtung | 4 = fruehe Drehung, unter der Mittellinie und schon steigend | 5 = Nulldurchgang | 6 = U-Turn | 7 = Divergenz
extern bool    Sig_Div_Use         = false;    // [SIGNALS] Divergenz zwischen Kurs und OsMA zusaetzlich verlangen? Wirkt unabhaengig von Sig_UseOsMA
extern ENUM_SIG_WIN Sig_OsMA_DivBars = SIGW_20; // [SIGNALS] So viele Kerzen zurueck wird nach dem alten Extrempunkt gesucht. Gilt fuer Modus 7 und fuer Sig_Div_Use
extern bool    Sig_OsMA_MinDist_Use = false;    // [SIGNALS] Mindestabstand des OsMA zur Mittellinie einschalten? Ohne ihn zaehlt jeder Wert ueber bzw. unter null
extern double  Sig_OsMA_MinDistPips = 0;       // [SIGNALS] Mindestabstand des OsMA zur Mittellinie in Pips (0 = jeder Wert ueber bzw. unter null zaehlt)

extern string Note_Sig2 = "===== 76. ZWEITES SIGNAL (EIGENE LINIE) (Manager 55) =====";  // .
extern bool    Sig2_Active         = false;    // [SIGNAL 2] Zweites Signal einschalten?
extern ENUM_MA_LINIE Sig2_Line = MLIN_4; // [SIGNAL 2] Die Linie, die zaehlt. Ab Werk Linie 4, die EMA 21
extern bool    Sig2_UseBody        = false;    // [SIGNAL 2] Der ganze KOERPER muss auf der richtigen Seite liegen? false = allein der Schlusskurs zaehlt
extern bool    Sig2_MustCross      = true;     // [SIGNAL 2] Muss die Kerze die Linie durchqueren, also unter ihr eroeffnen und darueber schliessen (bzw. umgekehrt)?
extern bool    Sig2_OnlyFirst      = true;     // [SIGNAL 2] Nur die ERSTE Kerze nach dem Seitenwechsel melden?
extern bool    Sig2_OnlyOnChange   = false;    // [SIGNAL 2] Nach einem Long erst wieder ein Long, wenn dazwischen ein Short kam?
extern bool    Sig2_UseOsMA        = false;    // [SIGNAL 2] Auch dieses Signal durch den OsMA bestaetigen lassen?
extern ENUM_SIG_OSMA Sig2_OsMA_Mode = SIGOS_NORMAL; // [SIGNAL 2] Wie bestaetigt wird: 0 = Kauf ueber der Mittellinie | 1 = umgekehrt | 2 = nach der Richtung | 3 = Seite UND Richtung | 4 = fruehe Drehung | 5 = Nulldurchgang | 6 = U-Turn | 7 = Divergenz
extern bool    Sig2_Div_Use        = false;    // [SIGNAL 2] Divergenz zwischen Kurs und OsMA zusaetzlich verlangen? Wirkt unabhaengig von Sig2_UseOsMA
extern ENUM_SIG_WIN Sig2_OsMA_DivBars = SIGW_20; // [SIGNAL 2] So viele Kerzen zurueck wird nach dem alten Extrempunkt gesucht. Gilt fuer Modus 7 und fuer Sig2_Div_Use
extern bool    Sig2_OsMA_MinDist_Use = false;    // [SIGNAL 2] Mindestabstand des OsMA zur Mittellinie einschalten?
extern double  Sig2_OsMA_MinDistPips = 0;      // [SIGNAL 2] Mindestabstand des OsMA zur Mittellinie in Pips
extern double  Sig2_OffsetFactor   = 1.8;      // [SIGNAL 2] Abstand des Pfeils zur Kerze, als Vielfaches des Abstands vom ersten Signal. Groesser 1, damit sich die Pfeile beider Signale nicht ueberdecken
extern int     Sig2_BuyArrowCode   = 241;      // [SIGNAL 2] Zeichen des Kaufpfeils (Wingdings)
extern int     Sig2_SellArrowCode  = 242;      // [SIGNAL 2] Zeichen des Verkaufpfeils (Wingdings)
extern color   Sig2_BuyColor       = clrAqua;    // [SIGNAL 2] Farbe des Kaufpfeils
extern color   Sig2_SellColor      = clrMagenta; // [SIGNAL 2] Farbe des Verkaufpfeils
extern int     Sig2_ArrowWidth     = 2;        // [SIGNAL 2] Groesse der Pfeile (1 bis 5)
extern bool    Sig2_ShowText       = false;    // [SIGNAL 2] Zusaetzlich einen Text an den Pfeil schreiben?
extern string  Sig2_BuyText        = "-LONG 2-";  // [SIGNAL 2] Text am Kaufpfeil
extern string  Sig2_SellText       = "-SHORT 2-"; // [SIGNAL 2] Text am Verkaufpfeil
extern bool    Sig2_Alert          = false;    // [SIGNAL 2] Bei einem frischen Signal das Alert-Fenster von MT4 zeigen?
extern string  Sig2_Alert_TitleLong  = "-SIGNAL 2 BUY-";    // [SIGNAL 2] Ueberschrift der Meldung bei Kauf
extern string  Sig2_Alert_TitleShort = "-SIGNAL 2 SELL-"; // [SIGNAL 2] Ueberschrift der Meldung bei Verkauf
extern bool    Sig2_Thin_Use       = false;    // [SIGNAL 2] Trauben ausduennen einschalten? Die Werte darunter bleiben auch im ausgeschalteten Zustand erhalten
extern ENUM_SIG_THIN Sig2_Thin_Mode = SIGTH_EXTREME; // [SIGNAL 2] Wie ausgeduennt wird. Wirkt nur, wenn Sig2_Thin_Use an ist
extern ENUM_SIG_KEEP Sig2_Thin_Keep = SIGK_2;  // [SIGNAL 2] Wieviele Pfeile je Traube stehen bleiben duerfen. Bei Modus 3 und 4 ohne Wirkung
extern ENUM_SIG_WIN Sig2_Thin_Window = SIGW_OFF; // [SIGNAL 2] Eine Traube endet zusaetzlich nach so vielen Kerzen (0 = erst beim Gegensignal)
extern bool    Sig2_Cooldown_Use   = false;    // [SIGNAL 2] Wartezeit nach einem Pfeil einschalten?
extern ENUM_SIG_WIN Sig2_CooldownBars = SIGW_10; // [SIGNAL 2] Nach einem Pfeil so viele Kerzen lang keinen neuen mehr zulassen
extern bool    Sig2_MinGapATR_Use  = false;    // [SIGNAL 2] Mindestabstand im Preis einschalten?
extern double  Sig2_MinGapATR      = 1.0;      // [SIGNAL 2] Mindestabstand zum letzten Pfeil als Vielfaches des ATR
extern bool    Sig2_FirstPerDay    = false;    // [SIGNAL 2] Nur das erste Signal eines Tages zulassen

extern string Note_Sweep = "===== 77. LIQUIDITY SWEEP (ABGEHOLTE HOCHS/TIEFS) (Manager 56) =====";  // .
extern bool    Sweep_Active       = false;    // [SWEEP] Abgeholte Hochs und Tiefs suchen und markieren?
extern ENUM_MA_TF Sweep_Timeframe = MATF_CURRENT; // [SWEEP] Zeitrahmen der Suche. Chart = der des Charts
extern ENUM_SWP_SCAN Sweep_Bars   = SWPSC_300; // [SWEEP] So weit wird zurueck gesucht
extern ENUM_SWP_SWING Sweep_SwingBars = SWPS_3; // [SWEEP] Soviele Kerzen links UND rechts muss ein Swing-Punkt ueberragen. Groesser = weniger, aber bedeutendere Punkte
extern ENUM_SIG_WIN Sweep_MaxBars = SIGW_50;  // [SWEEP] Innerhalb so vieler Kerzen nach dem Swing-Punkt muss der Sweep passieren
extern bool    Sweep_RequireCloseBack = true; // [SWEEP] Muss die Kerze wieder auf der alten Seite SCHLIESSEN? true = nur echte Sweeps, false = auch Ausbrueche
extern bool    Sweep_DoHighs      = true;     // [SWEEP] Abgeholte HOCHS markieren?
extern bool    Sweep_DoLows       = true;     // [SWEEP] Abgeholte TIEFS markieren?
extern ENUM_SIG_KEEP Sweep_KeepCount = SIGK_1; // [SWEEP] Wieviele je Richtung stehen bleiben. 1 = nur der letzte
extern ENUM_SWP_KEEP Sweep_KeepMode = SWPK_NEW; // [SWEEP] WELCHE stehen bleiben, wenn es mehr gibt: 0 = die neuesten | 1 = die extremsten Niveaus | 2 = die mit dem weitesten Docht ueber das Niveau
extern bool    Sweep_ShowLine     = true;     // [SWEEP LINE] Linie auf dem abgeholten Niveau zeichnen?
extern color   Sweep_LineColorHigh = clrWhite;   // [SWEEP LINE] Farbe bei einem abgeholten HOCH
extern color   Sweep_LineColorLow  = clrWhite;   // [SWEEP LINE] Farbe bei einem abgeholten TIEF
extern int     Sweep_LineWidth    = 1;        // [SWEEP LINE] Dicke (1 bis 5)
extern ENUM_LINE_STYLE Sweep_LineStyle = STYLE_SOLID; // [SWEEP LINE] Linienart
extern bool    Sweep_LineToNow    = false;    // [SWEEP LINE] Linie bis zur aktuellen Kerze weiterziehen? false = sie endet an der Sweep-Kerze, wie in der Vorlage
extern bool    Sweep_ShowArrow    = true;     // [SWEEP ARROW] Pfeil an der Sweep-Kerze zeichnen?
extern int     Sweep_ArrowCodeHigh = 242;     // [SWEEP ARROW] Zeichen beim abgeholten HOCH (Wingdings). 242 = hohler Pfeil nach unten, 234 = derselbe GEFUELLT, 218 = kleiner gefuellter
extern int     Sweep_ArrowCodeLow  = 241;     // [SWEEP ARROW] Zeichen beim abgeholten TIEF. 241 = hohler Pfeil nach oben, 233 = derselbe GEFUELLT, 217 = kleiner gefuellter
extern color   Sweep_ArrowColorHigh = clrRed;    // [SWEEP ARROW] Farbe beim abgeholten HOCH
extern color   Sweep_ArrowColorLow  = clrLime;   // [SWEEP ARROW] Farbe beim abgeholten TIEF
extern int     Sweep_ArrowWidth   = 3;        // [SWEEP ARROW] Groesse (1 bis 5)
extern double  Sweep_ArrowOffsetATR = 1.2;    // [SWEEP ARROW] Abstand des Pfeils zur Kerze als Vielfaches des ATR
extern bool    Sweep_ShowBox      = true;     // [SWEEP BOX] Box um die Sweep-Kerze zeichnen?
extern ENUM_SWP_BOX Sweep_BoxMode = SWPB_FULL; // [SWEEP BOX] Was die Box umspannt: 0 = ganze Kerze | 1 = Docht auf der Sweep-Seite | 2 = nur der Koerper | 3 = Niveau bis Spitze (Zone aussen) | 4 = Docht auf der Gegenseite | 5 = Niveau bis zum anderen Kerzenende (Zone innen) | 6 = Niveau bis Schlusskurs
extern color   Sweep_BoxColorHigh = C'200,80,200';  // [SWEEP BOX] Farbe beim abgeholten HOCH
extern color   Sweep_BoxColorLow  = C'80,180,200';  // [SWEEP BOX] Farbe beim abgeholten TIEF
extern bool    Sweep_BoxFill      = true;     // [SWEEP BOX] Box ausfuellen? false = nur der Rahmen
extern int     Sweep_BoxBorderWidth = 1;      // [SWEEP BOX] Dicke des Rahmens (1 bis 5)
extern bool    Sweep_BoxBack      = true;     // [SWEEP BOX] Box HINTER die Kerzen legen? Sonst deckt sie sie zu
extern ENUM_SIG_WIN Sweep_ExtendBars = SIGW_3; // [SWEEP BOX] So viele Kerzen ueber die aktuelle hinaus wird die Box nach rechts verlaengert
extern ENUM_SWP_END Sweep_BoxEnd  = SWPE_NEVER; // [SWEEP BOX] Wann die Box aufhoert: 0 = nie | 1 = wenn eine Kerze jenseits des Niveaus schliesst | 2 = nach festen Kerzen | 3 = wenn die Spitze ueberboten wird
extern ENUM_SIG_WIN Sweep_EndBars = SIGW_20;  // [SWEEP BOX] Nur bei Modus 2: nach so vielen Kerzen endet die Box
extern bool    Sweep_HideEnded    = false;    // [SWEEP BOX] Beendete Boxen ganz ausblenden? false = sie enden nur an der Stelle und bleiben sichtbar
extern bool    Sweep_Alert        = false;    // [SWEEP] Bei einem frischen Sweep das Alert-Fenster von MT4 zeigen?
extern string  Sweep_Alert_High   = "-SWEEP: HIGH TAKEN-";  // [SWEEP] Ueberschrift der Meldung beim Hoch
extern string  Sweep_Alert_Low    = "-SWEEP: LOW TAKEN-";  // [SWEEP] Ueberschrift der Meldung beim Tief
extern bool    Sweep_Tooltip      = true;     // [SWEEP] Kurzinfo an Linie, Pfeil und Box haengen?

extern string Note_Xtr = "===== 78. EXTREMPUNKTE (HOECHSTE/TIEFSTE KERZE) (Manager 57) =====";  // .
extern bool    Xtr_Active         = false;    // [EXTREME] Hoechsten und tiefsten Punkt markieren?
extern ENUM_MA_TF Xtr_Timeframe   = MATF_CURRENT; // [EXTREME] Zeitrahmen der Suche. Chart = der des Charts
extern ENUM_SWP_SCAN Xtr_Bars     = SWPSC_300; // [EXTREME] Ueber so viele Kerzen wird der Extrempunkt gesucht
extern bool    Xtr_DoHigh         = true;     // [EXTREME] Den HOECHSTEN Punkt markieren?
extern bool    Xtr_DoLow          = true;     // [EXTREME] Den TIEFSTEN Punkt markieren?
extern bool    Xtr_UseRunning     = true;     // [EXTREME] Die laufende Kerze mitsuchen? true = ein neues Hoch/Tief zaehlt sofort, noch waehrend die Kerze laeuft. false = erst nach ihrem Schluss
extern bool    Xtr_ShowLine       = false;    // [EXTREME LINE] Zusaetzlich eine Linie genau auf der Spitze zeichnen?
extern color   Xtr_LineColorHigh  = clrRed;      // [EXTREME LINE] Farbe am HOCH
extern color   Xtr_LineColorLow   = clrLime;     // [EXTREME LINE] Farbe am TIEF
extern int     Xtr_LineWidth      = 1;        // [EXTREME LINE] Dicke (1 bis 5)
extern ENUM_LINE_STYLE Xtr_LineStyle = STYLE_DOT; // [EXTREME LINE] Linienart
extern bool    Xtr_LineOwnExtent   = false;   // [EXTREME LINE] Eigene Laenge fuer die Linie? false = sie folgt der Box
extern ENUM_SIG_WIN Xtr_LineExtendBars = SIGW_3; // [EXTREME LINE] Nur bei eigener Laenge: so viele Kerzen ueber die aktuelle hinaus. 0 = genau am Live-Kurs
extern bool    Xtr_LineFromLeft    = false;   // [EXTREME LINE] Nur bei eigener Laenge: schon am linken Rand des Rueckblicks beginnen?
extern bool    Xtr_ShowTip        = false;    // [EXTREME TIP] Einen Pfeil direkt an die Extremkerze setzen? Am HOCH ueber die Kerze, am TIEF darunter
extern int     Xtr_TipCodeHigh    = 242;      // [EXTREME TIP] Zeichen am HOCH (Wingdings). 242 = hohler Pfeil nach unten, 234 = derselbe GEFUELLT, 218 = kleiner gefuellter
extern int     Xtr_TipCodeLow     = 241;      // [EXTREME TIP] Zeichen am TIEF. 241 = hohler Pfeil nach oben, 233 = derselbe GEFUELLT, 217 = kleiner gefuellter
extern color   Xtr_TipColorHigh   = clrRed;   // [EXTREME TIP] Farbe am HOCH
extern color   Xtr_TipColorLow    = clrLime;  // [EXTREME TIP] Farbe am TIEF
extern int     Xtr_TipWidth       = 3;        // [EXTREME TIP] Groesse (1 bis 5)
extern double  Xtr_TipOffsetATR   = 0.8;      // [EXTREME TIP] Abstand des Pfeils zur Kerzenspitze als Vielfaches des ATR
extern bool    Xtr_ShowBox        = true;     // [EXTREME BOX] Box am Extrempunkt zeichnen?
extern ENUM_XTR_BOX Xtr_BoxMode   = XTRB_WICK_EXT; // [EXTREME BOX] Was die Box umspannt: 0 = ganze Kerze | 1 = immer der obere Docht | 2 = immer der untere Docht | 3 = nur der Koerper | 4 = Docht zur Extremseite | 5 = Docht zur Gegenseite | 6 = feste Hoehe in ATR
extern double  Xtr_BoxHeightATR   = 0.5;      // [EXTREME BOX] Nur bei Modus 6: Hoehe der Box ab der Spitze nach innen, als Vielfaches des ATR
extern color   Xtr_BoxColorHigh   = clrRed;      // [EXTREME BOX] Farbe am HOCH
extern color   Xtr_BoxColorLow    = clrLime;     // [EXTREME BOX] Farbe am TIEF
extern bool    Xtr_BoxFill        = true;     // [EXTREME BOX] Box ausfuellen? false = nur der Rahmen
extern int     Xtr_BoxBorderWidth = 1;        // [EXTREME BOX] Dicke des Rahmens (1 bis 5)
extern bool    Xtr_BoxBack        = true;     // [EXTREME BOX] Box HINTER die Kerzen legen? Sonst deckt sie sie zu
extern bool    Xtr_BoxFromLeft    = false;    // [EXTREME BOX] Box schon am linken Rand des Rueckblicks beginnen? false = sie beginnt an der Extremkerze
extern ENUM_SIG_WIN Xtr_ExtendBars = SIGW_3;  // [EXTREME BOX] So viele Kerzen ueber die aktuelle hinaus wird die Box nach rechts verlaengert
extern bool    Xtr_BoxMidline     = false;    // [EXTREME BOX] Gestrichelte Mittellinie IN die Box zeichnen? Sie laeuft genau ueber deren Breite, nicht weiter
extern color   Xtr_BoxMidColor    = clrWhite; // [EXTREME BOX] Farbe der Mittellinie
extern ENUM_LINE_STYLE Xtr_BoxMidStyle = STYLE_DASH; // [EXTREME BOX] Linienart der Mittellinie
extern int     Xtr_BoxMidWidth    = 1;        // [EXTREME BOX] Dicke der Mittellinie (1 bis 5)
extern bool    Xtr_ShowArrow      = true;     // [EXTREME ARROW] Pfeile an den Kerzen zeichnen, die sich an der Box entscheiden?
extern ENUM_XTR_ARW Xtr_ArrowRule = XTRA_TOUCH; // [EXTREME ARROW] Wann ein Pfeil kommt: 0 = dieselbe Kerze taucht ein und schliesst wieder draussen | 1 = Schluss auf der Gegenseite der Box | 2 = Schluss jenseits der Box (Ausbruch) | 3 = Schluss jenseits der Spitze | 4 = die Kerze DAVOR war drin, diese schliesst draussen
extern ENUM_XTR_SCOPE Xtr_ArrowScope = XTRS_AFTER; // [EXTREME ARROW] Wo gesucht wird: 0 = nur nach der Extremkerze | 1 = im ganzen Rueckblick
extern ENUM_XTR_PICK Xtr_ArrowPick = XTRP_NEW; // [EXTREME ARROW] Welche bleiben, wenn es mehr Treffer gibt: 0 = die neuesten | 1 = die ersten nach der Extremkerze | 2 = die extremsten Kerzen | 3 = die deutlichste Abweisung
extern ENUM_SIG_KEEP Xtr_ArrowMax = SIGK_3;   // [EXTREME ARROW] Hoechstens so viele Pfeile je Richtung
extern int     Xtr_ArrowCodeHigh  = 242;      // [EXTREME ARROW] Zeichen am HOCH (Wingdings). 242 = hohler Pfeil nach unten, 234 = derselbe GEFUELLT, 218 = kleiner gefuellter
extern int     Xtr_ArrowCodeLow   = 241;      // [EXTREME ARROW] Zeichen am TIEF. 241 = hohler Pfeil nach oben, 233 = derselbe GEFUELLT, 217 = kleiner gefuellter
extern color   Xtr_ArrowColorHigh = clrRed;      // [EXTREME ARROW] Farbe am HOCH
extern color   Xtr_ArrowColorLow  = clrLime;     // [EXTREME ARROW] Farbe am TIEF
extern int     Xtr_ArrowWidth     = 3;        // [EXTREME ARROW] Groesse (1 bis 5)
extern double  Xtr_ArrowOffsetATR = 1.2;      // [EXTREME ARROW] Abstand des Pfeils zur Kerze als Vielfaches des ATR
extern ENUM_XTR_ENT Xtr_EnterRef  = XTRE_WICK;  // [EXTREME ZONE] Was als Eintauchen gilt: 0 = der Docht genuegt | 1 = der Koerper muss hinein | 2 = der Schlusskurs muss drin liegen
extern ENUM_XTR_EXT Xtr_ExitRef   = XTRX_CLOSE; // [EXTREME ZONE] Was als Verlassen gilt: 0 = der Schlusskurs liegt draussen | 1 = der ganze Koerper | 2 = die ganze Kerze mit Docht
extern bool    Xtr_ArrowRearm     = false;    // [EXTREME ZONE] Nach jedem Pfeil erst wieder scharf, wenn eine Kerze erneut in die Box eingetaucht ist?
extern bool    Xtr_TouchMinPct_Use = false;   // [EXTREME ZONE] Mindesttiefe verlangen? Ohne sie zaehlt schon ein Streifschuss
extern double  Xtr_TouchMinPct    = 0;        // [EXTREME ZONE] So tief muss der Docht mindestens hinein, in Prozent der Boxhoehe
extern bool    Xtr_TouchMaxWickPct_Use = false; // [EXTREME ZONE] Hoechsttiefe fuer den DOCHT verlangen?
extern double  Xtr_TouchMaxWickPct = 100;     // [EXTREME ZONE] So tief darf der Docht hoechstens hinein, in Prozent der Boxhoehe
extern bool    Xtr_TouchMaxBodyPct_Use = false; // [EXTREME ZONE] Hoechsttiefe fuer den KOERPER verlangen?
extern double  Xtr_TouchMaxBodyPct = 100;     // [EXTREME ZONE] So tief darf der Koerper hoechstens hinein, in Prozent der Boxhoehe
extern ENUM_XTR_INV Xtr_Invalidate = XTRI_NEVER; // [EXTREME ZONE] Wann die Box ungueltig wird: 0 = nie | 1 = eine Kerze schliesst komplett durch | 2 = der Koerper dringt zu tief ein | 3 = der Docht dringt zu tief ein
extern double  Xtr_InvalidBodyPct = 50;       // [EXTREME ZONE] Nur bei Modus 2: ab dieser Eindringtiefe des Koerpers ist die Box verbraucht, in Prozent
extern double  Xtr_InvalidWickPct = 80;       // [EXTREME ZONE] Nur bei Modus 3: ab dieser Eindringtiefe des Dochtes ist die Box verbraucht, in Prozent
extern bool    Xtr_HideInvalid    = false;    // [EXTREME ZONE] Verbrauchte Box ganz ausblenden? false = sie endet nur an der Stelle und bleibt sichtbar
extern bool    Xtr_InvalidStopArrows = true;  // [EXTREME ZONE] Nach der Ungueltigkeit keine Pfeile mehr setzen?
extern bool    Xtr_ShowLabel      = false;    // [EXTREME TEXT] Kauf- bzw. Verkaufstext neben den Pfeil schreiben?
extern string  Xtr_Text_Buy       = "-BUY-";    // [EXTREME TEXT] Text am TIEF, also am gruenen Pfeil
extern string  Xtr_Text_Sell      = "-SELL-"; // [EXTREME TEXT] Text am HOCH, also am roten Pfeil
extern color   Xtr_LabelColorHigh = clrRed;      // [EXTREME TEXT] Farbe am HOCH
extern color   Xtr_LabelColorLow  = clrLime;     // [EXTREME TEXT] Farbe am TIEF
extern int     Xtr_LabelSize      = 8;        // [EXTREME TEXT] Schriftgroesse
extern bool    Xtr_ShowMarks      = false;    // [EXTREME MARKS] Kursmarken an den Boxkanten zeichnen?
extern bool    Xtr_MarkEntry      = true;     // [EXTREME MARKS] Einstiegsmarke zeichnen? Das ist die Kante, an der der Kurs die Box verlaesst
extern bool    Xtr_MarkStop       = true;     // [EXTREME MARKS] Stoppmarke zeichnen? Das ist die Kante am Extrempunkt, also Pivot High bzw. Pivot Low
extern bool    Xtr_MarkMid        = false;    // [EXTREME MARKS] Mittellinie der Box zeichnen? Das ist die gestrichelte Linie in der Vorlage
extern bool    Xtr_MarkTP_Use     = false;    // [EXTREME MARKS] Zielmarke zeichnen? Sie wird aus dem Abstand Einstieg/Stopp gerechnet
extern double  Xtr_MarkTP_R       = 2.0;      // [EXTREME MARKS] Vielfaches des Abstands Einstieg/Stopp fuer die Zielmarke
extern bool    Xtr_MarkRay        = true;     // [EXTREME MARKS] Strahl unendlich nach rechts? false = er endet nach der Zahl darunter
extern ENUM_SIG_WIN Xtr_MarkExtendBars = SIGW_3; // [EXTREME MARKS] Nur ohne Strahl: so viele Kerzen ueber die aktuelle hinaus. 0 = genau am Live-Kurs
extern color   Xtr_MarkColorEntry = clrLime;     // [EXTREME MARKS] Farbe der Einstiegsmarke, bei Long UND Short
extern color   Xtr_MarkColorStop  = clrRed;      // [EXTREME MARKS] Farbe der Stoppmarke, bei Long UND Short
extern color   Xtr_MarkColorMid   = clrWhite;    // [EXTREME MARKS] Farbe der Mittellinie
extern color   Xtr_MarkColorTP    = C'255,180,0'; // [EXTREME MARKS] Farbe der Zielmarke
extern int     Xtr_MarkWidth      = 1;        // [EXTREME MARKS] Dicke der Strahlen (1 bis 5)
extern ENUM_LINE_STYLE Xtr_MarkStyle = STYLE_SOLID; // [EXTREME MARKS] Linienart von Einstieg, Stopp und Ziel
extern ENUM_LINE_STYLE Xtr_MarkStyleMid = STYLE_DASH; // [EXTREME MARKS] Linienart der Mittellinie
extern bool    Xtr_MarkShowText   = true;     // [EXTREME MARKS] Text an das rechte Ende des Strahls schreiben?
extern bool    Xtr_MarkShowPrice  = true;     // [EXTREME MARKS] Den Kurs mit in den Text schreiben?
extern bool    Xtr_MarkTextTF     = true;     // [EXTREME MARKS] Den Zeitrahmen vor den Text setzen? Ergibt zum Beispiel -M5-LSOB-LONG-ENTRY-
extern string  Xtr_MarkTextPrefix = "-LSOB-"; // [EXTREME MARKS] Freier Vorsatz zwischen Zeitrahmen und Rolle. Leer lassen = kein Vorsatz
extern string  Xtr_Text_LongEntry  = "LONG-ENTRY-";     // [EXTREME MARKS] Text der Einstiegsmarke an der Box am TIEF
extern string  Xtr_Text_LongStop   = "LONG-STOPLOSS-";  // [EXTREME MARKS] Text der Stoppmarke an der Box am TIEF
extern string  Xtr_Text_ShortEntry = "SHORT-ENTRY-";    // [EXTREME MARKS] Text der Einstiegsmarke an der Box am HOCH
extern string  Xtr_Text_ShortStop  = "SHORT-STOP-";     // [EXTREME MARKS] Text der Stoppmarke an der Box am HOCH
extern string  Xtr_Text_Mid        = "MID-";          // [EXTREME MARKS] Text der Mittellinie
extern string  Xtr_Text_TP         = "TARGET-";           // [EXTREME MARKS] Text der Zielmarke
extern int     Xtr_MarkTextSize   = 8;        // [EXTREME MARKS] Schriftgroesse der Beschriftung
extern ENUM_SIG_WIN Xtr_MarkTextBars = SIGW_2; // [EXTREME MARKS] So viele Kerzen rechts von der laufenden Kerze steht der Text
extern bool    Xtr_Alert          = false;    // [EXTREME] Melden, wenn die zuletzt geschlossene Kerze einen Pfeil bekommt?
extern string  Xtr_Alert_High     = "-EXTREME: REACTION AT THE HIGH-";  // [EXTREME] Ueberschrift der Meldung am Hoch
extern string  Xtr_Alert_Low      = "-EXTREME: REACTION AT THE LOW-";  // [EXTREME] Ueberschrift der Meldung am Tief
extern bool    Xtr_Tooltip        = true;     // [EXTREME] Kurzinfo an Linie, Pfeil und Box haengen?
extern ENUM_SIG_SLOPE Sig_SlopeMode = SIGSL_OFF; // [SIGNALS] 0 = aus | 1 = die Linie muss in Signalrichtung zeigen | 2 = sie muss vorher gegenlaeufig gewesen sein und gedreht haben (U-Turn)
extern ENUM_MA_LINIE Sig_SlopeLine = MLIN_3; // [SIGNALS] Welche Linie geprueft wird. Ab Werk Linie 3, die langsamste der drei und damit die ruhigste
extern int     Sig_SlopeBars       = 3;        // [SIGNALS] Ueber so viele Kerzen wird die Neigung gemessen. Groesser = traeger, aber weniger Fehlsignale
extern bool    Sig_SlopeMinPips_Use = false;    // [SIGNALS] Mindestneigung einschalten? Ohne sie zaehlt jede noch so kleine Neigung
extern double  Sig_SlopeMinPips    = 0;        // [SIGNALS] Mindestneigung in Pips ueber diese Kerzen (0 = jede Neigung zaehlt)
extern bool    Sig_FilterLine_Use  = false;    // [SIGNALS] Trendfilter ueber eine lange Linie verwenden?
extern ENUM_MA_LINIE Sig_FilterLine = MLIN_7; // [SIGNALS] Die Filterlinie. Ab Werk Linie 7, die Periode 200
extern ENUM_SIG_FILT Sig_FilterLine_Ref = SIGF_CLOSE; // [SIGNALS] Was mit ihr verglichen wird: 0 = Schlusskurs der Signalkerze | 1 = die schnelle Linie | 2 = alle drei Signallinien
extern bool    Sig_FilterLine_MinPips_Use = false;    // [SIGNALS] Mindestabstand zur Filterlinie einschalten? Ohne ihn genuegt Beruehren
extern double  Sig_FilterLine_MinPips = 0;     // [SIGNALS] Mindestabstand zur Filterlinie in Pips (0 = beruehren genuegt)
extern bool    Sig_MarkPierce      = false;    // [SIGNALS] Durchschlagskerzen mit eigener Farbe und eigenem Symbol zeichnen?
extern color   Sig_PierceBuyColor  = clrAqua;  // [SIGNALS] Farbe des Kauf-Pfeils bei einer Durchschlagskerze
extern color   Sig_PierceSellColor = clrMagenta; // [SIGNALS] Farbe des Verkauf-Pfeils bei einer Durchschlagskerze
extern int     Sig_PierceBuyCode   = 241;      // [SIGNALS] Symbolnummer des Kauf-Pfeils bei einer Durchschlagskerze
extern int     Sig_PierceSellCode  = 242;      // [SIGNALS] Symbolnummer des Verkauf-Pfeils bei einer Durchschlagskerze

extern string Note_SigAlert = "===== 79. SIGNAL-ALARM (Manager 58) =====";  // .
extern bool    Sig_Alert_Sound     = false;    // [ALERT] Zusaetzlich einen Ton abspielen?
extern string  Sig_Alert_SoundFile = "alert.wav"; // [ALERT] Welche Klangdatei (liegt in MQL4/Sounds)
extern bool    Sig_Alert_Popup     = false;    // [ALERT] Zusaetzlich ein Fenster zum Wegklicken? ACHTUNG: haelt das Terminal an, bis geklickt wurde
extern bool    Sig_Alert_Push      = false;    // [ALERT] Push-Nachricht aufs Handy? Braucht die MetaQuotes-ID in den Terminal-Einstellungen
extern bool    Sig_Alert_Mail      = false;    // [ALERT] E-Mail verschicken? Braucht die Mail-Einstellungen im Terminal
extern string  Sig_Alert_TitleLong = "-LONG-SIGNAL-";  // [ALERT] Wie ein Kaufsignal genannt wird
extern string  Sig_Alert_TitleShort= "-SHORT-SIGNAL-"; // [ALERT] Wie ein Verkaufsignal genannt wird
extern string  Sig_Alert_Sep       = " | ";    // [ALERT] Trennzeichen zwischen den Angaben
extern bool    Sig_Alert_ShowSymbol= true;     // [ALERT] Symbol nennen?
extern bool    Sig_Alert_ShowTF    = true;     // [ALERT] Zeitrahmen nennen?
extern bool    Sig_Alert_ShowType  = true;     // [ALERT] Sagen, ob es eine Kreuzung oder eine Durchschlagskerze war?
extern bool    Sig_Alert_ShowPrice = true;     // [ALERT] Kurs nennen?
extern bool    Sig_Alert_ShowTime  = true;     // [ALERT] Uhrzeit der Signalkerze nennen?
extern string  Sig_Alert_LabelPrice= "-Entry: ";  // [ALERT] Beschriftung vor dem Kurs
extern string  Sig_Alert_LabelTime = "-Time: ";      // [ALERT] Beschriftung vor der Uhrzeit
extern string  Sig_Alert_TextCross = "-Cross-";   // [ALERT] Wie eine Kreuzung genannt wird
extern string  Sig_Alert_TextPierce= "-Pierce-"; // [ALERT] Wie eine Durchschlagskerze genannt wird

extern string Note_08 = "===== 80. STOP LOSS / TAKE PROFIT (Manager 64) =====";  // .
extern ENUM_SL_SRC SL_Quelle       = SLS_ATR; // [SL] Woran der Stop haengt
extern double      SL_Mult         = 1.0;     // [SL] SL-Faktor auf den ATR-Grundwert (1.0 = 1 R). Wirkt nur bei Quelle 1
extern ENUM_SL_FOLGE SL_ATR_Folge    = SAF_BLEIBT; // [SL] Nur Quelle 1: was der SL NACH dem Einstieg tut. 1 = bleibt, wie beim Einstieg gerechnet | 2 = folgt dem laufenden ATR, am Einstieg verankert (wie Manager V.241 Modus 2). Welche Kerze der ATR misst, stellt ATR_Schicht ein
extern bool        SL_ATR_Aufweiten = true;       // [SL] Nur Folge 2: darf der SL auch WEITER weg, wenn der ATR waechst? Nur solange er auf der Verlustseite steht, ab Break-Even nie. Achtung: weiter weg heisst mehr Verlust als der Stufenbetrag. false = nur enger
extern double      SL_Pips         = 200;     // [SL] feste Pips (nur Quelle 2)
extern int         SL_Swing_Kerzen = 10;      // [SL] Quelle 4 und 7: ueber so viele Kerzen wird das Swing-Tief bzw. -Hoch gesucht
extern double      SL_Puffer_Pips  = 2.0;     // [SL] Zusatzabstand hinter Swing, Einstiegs- oder Fremdkerze in Pips
extern ENUM_ATR_TF SL_TF_Kerze     = ATF_M15; // [SL] Quelle 6: Zeiteinheit der Kerze (z.B. M15-Kerze bei M1-Einstieg)
extern ENUM_KERZE_SCHICHT SL_TF_Kerze_Idx = KSH_GESCHLOSSEN; // [SL] Nur Quelle 6: welche Kerze Hoch bzw. Tief liefert
extern bool        TP_An           = true;    // [TP] Take-Profit setzen?
extern ENUM_TP_SRC TP_Quelle       = TPS_RR;  // [TP] Woraus der TP kommt. 1 = aus dem R:R der Leiter, dann stimmt das echte R:R immer
extern double      TP_Mult         = 2.0;     // [TP] TP-Faktor. Bei Quelle 2 auf die SL-Strecke, bei Quelle 3 auf den ATR-Grundwert
extern bool        Warnung_RR_Abweichung = true; // [TP] Melden, wenn das ECHTE Chance-Risiko-Verhaeltnis vom R:R der Leiter abweicht?

extern string Note_11 = "===== 81. OVERSHOOT-SCHUTZ (Manager 65) =====";  // .
extern bool   Overshoot_An       = true;  // [OVERSHOOT] Notbremse, wenn der Kurs den SL ueberspringt
extern int    Overshoot_GnadeSek = 180;   // [OVERSHOOT] Gnadenfrist in Sekunden, wie im Manager V.241. Steht der Kurs hinter dem SL, wird erst geschlossen, wenn er nach dieser Zeit noch dahinter steht. Kommt er zurueck, beginnt die Frist neu
extern bool   Overshoot_Hart_An  = true;  // [OVERSHOOT] Harte Notbremse: ab der Strecke unten wird SOFORT geschlossen, ohne Frist
extern ENUM_OS_HART Overshoot_HartArt = OSH_R; // [OVERSHOOT] Bezug der Notbremse. 1 = feste Pips | 2 = Vielfaches von 1 R (die SL-Strecke)
extern double Overshoot_HartR    = 3.0;   // [OVERSHOOT] Nur Art 2: so viele R gegen den Einstieg (Manager: 3.0)
extern double Overshoot_HartPips = 500;   // [OVERSHOOT] Nur Art 1: so viele Pips gegen den Einstieg

extern string Note_07 = "===== 82. ATR (Manager 66) =====";  // .
extern bool        ATR_An      = true;    // [ATR] ATR verwenden? Basis fuer SL, TP und alle Stufen
extern ENUM_ATR_TF ATR_Zeit    = ATF_M5;  // [ATR] Zeiteinheit des ATR - darf vom Chart abweichen
extern int         ATR_Periode = 14;      // [ATR] Periode (Standard 14)
extern ENUM_KERZE_SCHICHT ATR_Schicht = KSH_GESCHLOSSEN; // [ATR] Welche Kerze der ATR misst
extern ENUM_ATR_GLAETTUNG ATR_Glaettung = AG_WILDER; // [ATR] Glaettung wie im Manager V.241: 1 = Wilder (Standard-ATR) | 2 = einfacher Durchschnitt (SMA) | 3 = exponentieller Durchschnitt (EMA)

extern string Note_11b = "===== 83. SL VON HAND VERSCHIEBEN (SL/TP-SCHUTZ) (Manager 71) =====";  // .
extern ENUM_SL_HAND SL_Hand   = SLH_GESPERRT; // [SL PROTECTION] 1 = jede Aenderung von Hand wird zurueckgesetzt, in beide Richtungen (wie der Stopp-Halter im Manager) | 2 = nur enger ziehen erlaubt (wie die SL-Rueckholung) | 3 = frei
extern bool   TP_Schutz_An    = true;  // [SL PROTECTION] TP gegen Verschieben schuetzen? Naeher, weiter weg und geloescht wird zurueckgesetzt
extern double Schutz_TolPips  = 0;     // [SL PROTECTION] Toleranz in Pips, bevor zurueckgesetzt wird. 0 = Mindestwert: 2 Pips beim SL, 1 Pip beim TP
extern bool   Schutz_Log      = true;  // [SL PROTECTION] Jede Rueckholung ins Journal schreiben?

extern string Note_09 = "===== 84. SL AN DER KERZE (Manager 72) =====";  // .
extern ENUM_ATR_TF Kerze_Zeit   = ATF_M5;    // [CANDLE SL] Zeiteinheit der Kerzen
extern ENUM_GEGENKERZE Kerze_Anzahl = GGK_1; // [CANDLE SL] Welche Gegenkerze den Stop liefert
extern ENUM_ANCHOR Kerze_Anker  = ANC_DOCHT; // [CANDLE SL] Ankerpunkt
extern double      Kerze_Puffer = 0;         // [CANDLE SL] zusaetzlicher Abstand in Pips

extern string Note_STF = "===== 85. STUFEN-SYSTEM IM LAUFENDEN TRADE (Manager 70) =====";  // .
extern bool   Stufen_Aktiv        = false; // [STUFEN] BE-, Trailing- und Teilprofit-Stufen im laufenden Trade benutzen? Ab Werk AUS - dann verhaelt sich der EA wie V.46. Die Stufen hier sind NICHT die Risiko-Stufen der Leiter
extern bool   Stufen_BE_Nutzen    = true;  // [STUFEN] die 10 BE-Stufen benutzen? false = einfaches Break-Even aus Abschnitt 86
extern bool   Stufen_TS_Nutzen    = true;  // [STUFEN] die 10 Trailing-Stufen benutzen? false = einfaches Trailing aus Abschnitt 87
extern bool   Stufen_MitFrei      = true;  // [STUFEN] auch FREILAEUFER nachziehen? false = nur Positionen, die noch zur Leiter gehoeren
extern bool   Stufen_TeilAufrunden = false; // [STUFEN] Teil kleiner als das Mindest-Lot: false = der Teilschluss faellt aus | true = auf Mindest-Lot aufrunden
extern int    Stufen_TeilSperreSek = 0;     // [STUFEN] Sperrzeit in Sekunden nach einem Teilschluss - solange loest keine weitere Stufe einen Teilschluss aus. 0 = aus
extern bool   Stufen_Log          = true;  // [STUFEN] jede ausgeloeste Stufe und jede Verschiebung ins Protokoll schreiben?

extern string Note_LBE = "===== 86. EINFACHES BREAK-EVEN (Manager 75) =====";  // .
extern bool   LegBE_Aktiv   = true;  // [LEGACY BE] einfaches Break-Even benutzen? Wirkt nur, wenn Stufen_Aktiv an und Stufen_BE_Nutzen aus ist
extern bool   LegBE_InR     = true;  // [LEGACY BE] true = Werte als Vielfache von 1 R | false = Pips
extern double LegBE_Trigger = 1.5;   // [LEGACY BE] ab diesem Gewinn wird der SL gezogen (R bzw. Pips)
extern double LegBE_Shift   = 0.05;  // [LEGACY BE] SL auf Einstieg plus so viel (R bzw. Pips)

extern string Note_LTS = "===== 87. EINFACHES TRAILING (Manager 76) =====";  // .
extern bool   LegTS_Aktiv    = true;  // [LEGACY TS] einfaches Trailing benutzen? Wirkt nur, wenn Stufen_Aktiv an und Stufen_TS_Nutzen aus ist
extern bool   LegTS_InR      = true;  // [LEGACY TS] true = Werte als Vielfache von 1 R | false = Pips
extern double LegTS_Trigger  = 3.0;   // [LEGACY TS] ab diesem Gewinn folgt der SL dem Kurs (R bzw. Pips)
extern double LegTS_Abstand  = 1.0;   // [LEGACY TS] Abstand des SL zum Kurs (R bzw. Pips)
extern double LegTS_Schritt  = 0.01;  // [LEGACY TS] Mindestbewegung, bevor der SL nachgezogen wird (R bzw. Pips)

extern string Note_BE01 = "===== 88. BE-STUFE 1 (Manager 77) =====";  // .
extern bool   BE01_Aktiv   = true;  // [BE 1] Stufe benutzen?
extern bool   BE01_InR     = true;  // [BE 1] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE01_TrigPips = 150; // [BE 1] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE01_TrigR   = 1.50;  // [BE 1] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE01_SLPips  = 1;  // [BE 1] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE01_SLR     = 0.01;  // [BE 1] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE01_TeilAn  = true;  // [BE 1] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE01_TeilArt = TA_PROZENT; // [BE 1] Prozent der offenen Position oder feste Lots
extern double BE01_TeilWert = 25;   // [BE 1] Prozent bzw. Lots

extern string Note_BE02 = "===== 89. BE-STUFE 2 (Manager 78) =====";  // .
extern bool   BE02_Aktiv   = true;  // [BE 2] Stufe benutzen?
extern bool   BE02_InR     = true;  // [BE 2] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE02_TrigPips = 200; // [BE 2] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE02_TrigR   = 2.00;  // [BE 2] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE02_SLPips  = 100;  // [BE 2] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE02_SLR     = 1.00;  // [BE 2] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE02_TeilAn  = true;  // [BE 2] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE02_TeilArt = TA_PROZENT; // [BE 2] Prozent der offenen Position oder feste Lots
extern double BE02_TeilWert = 20;   // [BE 2] Prozent bzw. Lots

extern string Note_BE03 = "===== 90. BE-STUFE 3 (Manager 79) =====";  // .
extern bool   BE03_Aktiv   = true;  // [BE 3] Stufe benutzen?
extern bool   BE03_InR     = true;  // [BE 3] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE03_TrigPips = 300; // [BE 3] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE03_TrigR   = 3.00;  // [BE 3] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE03_SLPips  = 200;  // [BE 3] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE03_SLR     = 2.00;  // [BE 3] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE03_TeilAn  = true;  // [BE 3] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE03_TeilArt = TA_PROZENT; // [BE 3] Prozent der offenen Position oder feste Lots
extern double BE03_TeilWert = 15;   // [BE 3] Prozent bzw. Lots

extern string Note_BE04 = "===== 91. BE-STUFE 4 (Manager 80) =====";  // .
extern bool   BE04_Aktiv   = true;  // [BE 4] Stufe benutzen?
extern bool   BE04_InR     = true;  // [BE 4] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE04_TrigPips = 400; // [BE 4] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE04_TrigR   = 4.00;  // [BE 4] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE04_SLPips  = 300;  // [BE 4] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE04_SLR     = 3.00;  // [BE 4] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE04_TeilAn  = true;  // [BE 4] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE04_TeilArt = TA_PROZENT; // [BE 4] Prozent der offenen Position oder feste Lots
extern double BE04_TeilWert = 15;   // [BE 4] Prozent bzw. Lots

extern string Note_BE05 = "===== 92. BE-STUFE 5 (Manager 81) =====";  // .
extern bool   BE05_Aktiv   = true;  // [BE 5] Stufe benutzen?
extern bool   BE05_InR     = true;  // [BE 5] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE05_TrigPips = 500; // [BE 5] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE05_TrigR   = 5.00;  // [BE 5] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE05_SLPips  = 400;  // [BE 5] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE05_SLR     = 4.00;  // [BE 5] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE05_TeilAn  = true;  // [BE 5] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE05_TeilArt = TA_PROZENT; // [BE 5] Prozent der offenen Position oder feste Lots
extern double BE05_TeilWert = 10;   // [BE 5] Prozent bzw. Lots

extern string Note_BE06 = "===== 93. BE-STUFE 6 (Manager 82) =====";  // .
extern bool   BE06_Aktiv   = false;  // [BE 6] Stufe benutzen?
extern bool   BE06_InR     = true;  // [BE 6] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE06_TrigPips = 600; // [BE 6] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE06_TrigR   = 6.00;  // [BE 6] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE06_SLPips  = 500;  // [BE 6] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE06_SLR     = 5.00;  // [BE 6] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE06_TeilAn  = false;  // [BE 6] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE06_TeilArt = TA_PROZENT; // [BE 6] Prozent der offenen Position oder feste Lots
extern double BE06_TeilWert = 5;   // [BE 6] Prozent bzw. Lots

extern string Note_BE07 = "===== 94. BE-STUFE 7 (Manager 83) =====";  // .
extern bool   BE07_Aktiv   = false;  // [BE 7] Stufe benutzen?
extern bool   BE07_InR     = true;  // [BE 7] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE07_TrigPips = 700; // [BE 7] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE07_TrigR   = 7.00;  // [BE 7] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE07_SLPips  = 600;  // [BE 7] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE07_SLR     = 6.00;  // [BE 7] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE07_TeilAn  = false;  // [BE 7] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE07_TeilArt = TA_PROZENT; // [BE 7] Prozent der offenen Position oder feste Lots
extern double BE07_TeilWert = 5;   // [BE 7] Prozent bzw. Lots

extern string Note_BE08 = "===== 95. BE-STUFE 8 (Manager 84) =====";  // .
extern bool   BE08_Aktiv   = false;  // [BE 8] Stufe benutzen?
extern bool   BE08_InR     = true;  // [BE 8] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE08_TrigPips = 800; // [BE 8] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE08_TrigR   = 8.00;  // [BE 8] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE08_SLPips  = 700;  // [BE 8] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE08_SLR     = 7.00;  // [BE 8] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE08_TeilAn  = false;  // [BE 8] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE08_TeilArt = TA_PROZENT; // [BE 8] Prozent der offenen Position oder feste Lots
extern double BE08_TeilWert = 20;   // [BE 8] Prozent bzw. Lots

extern string Note_BE09 = "===== 96. BE-STUFE 9 (Manager 85) =====";  // .
extern bool   BE09_Aktiv   = false;  // [BE 9] Stufe benutzen?
extern bool   BE09_InR     = true;  // [BE 9] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE09_TrigPips = 900; // [BE 9] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE09_TrigR   = 9.00;  // [BE 9] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE09_SLPips  = 800;  // [BE 9] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE09_SLR     = 8.00;  // [BE 9] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE09_TeilAn  = false;  // [BE 9] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE09_TeilArt = TA_PROZENT; // [BE 9] Prozent der offenen Position oder feste Lots
extern double BE09_TeilWert = 20;   // [BE 9] Prozent bzw. Lots

extern string Note_BE10 = "===== 97. BE-STUFE 10 (Manager 86) =====";  // .
extern bool   BE10_Aktiv   = false;  // [BE 10] Stufe benutzen?
extern bool   BE10_InR     = true;  // [BE 10] true = Werte als Vielfache von 1 R | false = feste Pips
extern double BE10_TrigPips = 1000; // [BE 10] Ausloeser in Pips Gewinn (bei InR = false)
extern double BE10_TrigR   = 10.00;  // [BE 10] Ausloeser als Vielfaches von 1 R (bei InR = true)
extern double BE10_SLPips  = 900;  // [BE 10] SL auf Einstieg plus so viele Pips (bei InR = false)
extern double BE10_SLR     = 9.00;  // [BE 10] SL auf Einstieg plus so viel R (bei InR = true)
extern bool   BE10_TeilAn  = false;  // [BE 10] beim Ausloesen einen Teil schliessen?
extern ENUM_TEIL_ART BE10_TeilArt = TA_PROZENT; // [BE 10] Prozent der offenen Position oder feste Lots
extern double BE10_TeilWert = 20;   // [BE 10] Prozent bzw. Lots

extern string Note_TS01 = "===== 98. TS-STUFE 1 (Manager 87) =====";  // .
extern bool   TS01_Aktiv      = true;  // [TS 1] Stufe benutzen?
extern bool   TS01_InR        = true;  // [TS 1] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS01_StartPips  = 501; // [TS 1] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS01_StartR     = 5.01;  // [TS 1] Start ab so viel R Gewinn (bei InR = true)
extern double TS01_AbstandPips = 100;  // [TS 1] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS01_AbstandR   = 1.00;  // [TS 1] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS01_SchrittPips = 1;    // [TS 1] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS01_SchrittR   = 0.01;  // [TS 1] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS02 = "===== 99. TS-STUFE 2 (Manager 88) =====";  // .
extern bool   TS02_Aktiv      = true;  // [TS 2] Stufe benutzen?
extern bool   TS02_InR        = true;  // [TS 2] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS02_StartPips  = 600; // [TS 2] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS02_StartR     = 6.00;  // [TS 2] Start ab so viel R Gewinn (bei InR = true)
extern double TS02_AbstandPips = 80;  // [TS 2] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS02_AbstandR   = 0.80;  // [TS 2] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS02_SchrittPips = 1;    // [TS 2] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS02_SchrittR   = 0.01;  // [TS 2] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS03 = "===== 100. TS-STUFE 3 (Manager 89) =====";  // .
extern bool   TS03_Aktiv      = true;  // [TS 3] Stufe benutzen?
extern bool   TS03_InR        = true;  // [TS 3] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS03_StartPips  = 700; // [TS 3] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS03_StartR     = 7.00;  // [TS 3] Start ab so viel R Gewinn (bei InR = true)
extern double TS03_AbstandPips = 60;  // [TS 3] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS03_AbstandR   = 0.60;  // [TS 3] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS03_SchrittPips = 1;    // [TS 3] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS03_SchrittR   = 0.01;  // [TS 3] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS04 = "===== 101. TS-STUFE 4 (Manager 90) =====";  // .
extern bool   TS04_Aktiv      = true;  // [TS 4] Stufe benutzen?
extern bool   TS04_InR        = true;  // [TS 4] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS04_StartPips  = 800; // [TS 4] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS04_StartR     = 8.00;  // [TS 4] Start ab so viel R Gewinn (bei InR = true)
extern double TS04_AbstandPips = 40;  // [TS 4] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS04_AbstandR   = 0.40;  // [TS 4] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS04_SchrittPips = 1;    // [TS 4] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS04_SchrittR   = 0.01;  // [TS 4] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS05 = "===== 102. TS-STUFE 5 (Manager 91) =====";  // .
extern bool   TS05_Aktiv      = true;  // [TS 5] Stufe benutzen?
extern bool   TS05_InR        = true;  // [TS 5] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS05_StartPips  = 900; // [TS 5] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS05_StartR     = 9.00;  // [TS 5] Start ab so viel R Gewinn (bei InR = true)
extern double TS05_AbstandPips = 20;  // [TS 5] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS05_AbstandR   = 0.20;  // [TS 5] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS05_SchrittPips = 1;    // [TS 5] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS05_SchrittR   = 0.01;  // [TS 5] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS06 = "===== 103. TS-STUFE 6 (Manager 92) =====";  // .
extern bool   TS06_Aktiv      = true;  // [TS 6] Stufe benutzen?
extern bool   TS06_InR        = true;  // [TS 6] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS06_StartPips  = 1000; // [TS 6] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS06_StartR     = 10.00;  // [TS 6] Start ab so viel R Gewinn (bei InR = true)
extern double TS06_AbstandPips = 18;  // [TS 6] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS06_AbstandR   = 0.18;  // [TS 6] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS06_SchrittPips = 1;    // [TS 6] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS06_SchrittR   = 0.01;  // [TS 6] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS07 = "===== 104. TS-STUFE 7 (Manager 93) =====";  // .
extern bool   TS07_Aktiv      = true;  // [TS 7] Stufe benutzen?
extern bool   TS07_InR        = true;  // [TS 7] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS07_StartPips  = 1100; // [TS 7] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS07_StartR     = 11.00;  // [TS 7] Start ab so viel R Gewinn (bei InR = true)
extern double TS07_AbstandPips = 16;  // [TS 7] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS07_AbstandR   = 0.16;  // [TS 7] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS07_SchrittPips = 1;    // [TS 7] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS07_SchrittR   = 0.01;  // [TS 7] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS08 = "===== 105. TS-STUFE 8 (Manager 94) =====";  // .
extern bool   TS08_Aktiv      = true;  // [TS 8] Stufe benutzen?
extern bool   TS08_InR        = true;  // [TS 8] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS08_StartPips  = 1200; // [TS 8] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS08_StartR     = 12.00;  // [TS 8] Start ab so viel R Gewinn (bei InR = true)
extern double TS08_AbstandPips = 14;  // [TS 8] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS08_AbstandR   = 0.14;  // [TS 8] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS08_SchrittPips = 1;    // [TS 8] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS08_SchrittR   = 0.01;  // [TS 8] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS09 = "===== 106. TS-STUFE 9 (Manager 95) =====";  // .
extern bool   TS09_Aktiv      = true;  // [TS 9] Stufe benutzen?
extern bool   TS09_InR        = true;  // [TS 9] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS09_StartPips  = 1300; // [TS 9] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS09_StartR     = 13.00;  // [TS 9] Start ab so viel R Gewinn (bei InR = true)
extern double TS09_AbstandPips = 12;  // [TS 9] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS09_AbstandR   = 0.12;  // [TS 9] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS09_SchrittPips = 1;    // [TS 9] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS09_SchrittR   = 0.01;  // [TS 9] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_TS10 = "===== 107. TS-STUFE 10 (Manager 96) =====";  // .
extern bool   TS10_Aktiv      = true;  // [TS 10] Stufe benutzen?
extern bool   TS10_InR        = true;  // [TS 10] true = Werte als Vielfache von 1 R | false = feste Pips
extern double TS10_StartPips  = 1400; // [TS 10] Start ab so vielen Pips Gewinn (bei InR = false)
extern double TS10_StartR     = 14.00;  // [TS 10] Start ab so viel R Gewinn (bei InR = true)
extern double TS10_AbstandPips = 10;  // [TS 10] Abstand des SL zum Kurs in Pips (bei InR = false)
extern double TS10_AbstandR   = 0.10;  // [TS 10] Abstand des SL zum Kurs in R (bei InR = true)
extern double TS10_SchrittPips = 1;    // [TS 10] Mindestbewegung vor dem Nachziehen in Pips (bei InR = false)
extern double TS10_SchrittR   = 0.01;  // [TS 10] Mindestbewegung vor dem Nachziehen in R (bei InR = true)

extern string Note_PT = "===== 108. TEILPROFIT-LEITER (Manager 97) =====";  // .
extern bool   PT_Aktiv      = false; // [TEILPROFIT] Teilprofit-Leiter benutzen? Wirkt nur mit Stufen_Aktiv. Ab Werk aus
extern bool   PT_RestHalten = true;  // [TEILPROFIT] nie die letzte Position ganz schliessen. Bliebe weniger als das Mindest-Lot, faellt die Stufe aus
extern bool   PT01_Aktiv     = false; // [PT 1] Stufe benutzen?
extern ENUM_PT_AUSL  PT01_Ausl  = PTA_R; // [PT 1] Woran haengt der Ausloeser?
extern double PT01_AuslWert  = 1.00;  // [PT 1] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT01_Menge = PTM_PROZ_START; // [PT 1] Wieviel wird geschlossen?
extern double PT01_MengeWert = 10;    // [PT 1] Prozent bzw. Lots
extern bool   PT02_Aktiv     = false; // [PT 2] Stufe benutzen?
extern ENUM_PT_AUSL  PT02_Ausl  = PTA_R; // [PT 2] Woran haengt der Ausloeser?
extern double PT02_AuslWert  = 2.00;  // [PT 2] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT02_Menge = PTM_PROZ_START; // [PT 2] Wieviel wird geschlossen?
extern double PT02_MengeWert = 10;    // [PT 2] Prozent bzw. Lots
extern bool   PT03_Aktiv     = false; // [PT 3] Stufe benutzen?
extern ENUM_PT_AUSL  PT03_Ausl  = PTA_R; // [PT 3] Woran haengt der Ausloeser?
extern double PT03_AuslWert  = 3.00;  // [PT 3] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT03_Menge = PTM_PROZ_START; // [PT 3] Wieviel wird geschlossen?
extern double PT03_MengeWert = 10;    // [PT 3] Prozent bzw. Lots
extern bool   PT04_Aktiv     = false; // [PT 4] Stufe benutzen?
extern ENUM_PT_AUSL  PT04_Ausl  = PTA_R; // [PT 4] Woran haengt der Ausloeser?
extern double PT04_AuslWert  = 4.00;  // [PT 4] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT04_Menge = PTM_PROZ_START; // [PT 4] Wieviel wird geschlossen?
extern double PT04_MengeWert = 10;    // [PT 4] Prozent bzw. Lots
extern bool   PT05_Aktiv     = false; // [PT 5] Stufe benutzen?
extern ENUM_PT_AUSL  PT05_Ausl  = PTA_R; // [PT 5] Woran haengt der Ausloeser?
extern double PT05_AuslWert  = 5.00;  // [PT 5] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT05_Menge = PTM_PROZ_START; // [PT 5] Wieviel wird geschlossen?
extern double PT05_MengeWert = 10;    // [PT 5] Prozent bzw. Lots
extern bool   PT06_Aktiv     = false; // [PT 6] Stufe benutzen?
extern ENUM_PT_AUSL  PT06_Ausl  = PTA_R; // [PT 6] Woran haengt der Ausloeser?
extern double PT06_AuslWert  = 6.00;  // [PT 6] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT06_Menge = PTM_PROZ_START; // [PT 6] Wieviel wird geschlossen?
extern double PT06_MengeWert = 10;    // [PT 6] Prozent bzw. Lots
extern bool   PT07_Aktiv     = false; // [PT 7] Stufe benutzen?
extern ENUM_PT_AUSL  PT07_Ausl  = PTA_R; // [PT 7] Woran haengt der Ausloeser?
extern double PT07_AuslWert  = 7.00;  // [PT 7] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT07_Menge = PTM_PROZ_START; // [PT 7] Wieviel wird geschlossen?
extern double PT07_MengeWert = 10;    // [PT 7] Prozent bzw. Lots
extern bool   PT08_Aktiv     = false; // [PT 8] Stufe benutzen?
extern ENUM_PT_AUSL  PT08_Ausl  = PTA_R; // [PT 8] Woran haengt der Ausloeser?
extern double PT08_AuslWert  = 8.00;  // [PT 8] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT08_Menge = PTM_PROZ_START; // [PT 8] Wieviel wird geschlossen?
extern double PT08_MengeWert = 10;    // [PT 8] Prozent bzw. Lots
extern bool   PT09_Aktiv     = false; // [PT 9] Stufe benutzen?
extern ENUM_PT_AUSL  PT09_Ausl  = PTA_R; // [PT 9] Woran haengt der Ausloeser?
extern double PT09_AuslWert  = 9.00;  // [PT 9] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT09_Menge = PTM_PROZ_START; // [PT 9] Wieviel wird geschlossen?
extern double PT09_MengeWert = 10;    // [PT 9] Prozent bzw. Lots
extern bool   PT10_Aktiv     = false; // [PT 10] Stufe benutzen?
extern ENUM_PT_AUSL  PT10_Ausl  = PTA_R; // [PT 10] Woran haengt der Ausloeser?
extern double PT10_AuslWert  = 10.00;  // [PT 10] Ausloeser: Pips, Vielfaches von 1 R oder Betrag in Kontowaehrung
extern ENUM_PT_MENGE PT10_Menge = PTM_PROZ_START; // [PT 10] Wieviel wird geschlossen?
extern double PT10_MengeWert = 10;    // [PT 10] Prozent bzw. Lots

extern string Note_EZS = "===== 109. EINZELNE ORDER SCHLIESSEN BEI GEWINN/VERLUST (Manager 98) =====";  // .
extern bool   Einzel_Verlust_An = false; // [EINZEL] eine einzelne Position bei diesem Verlust schliessen?
extern double Einzel_Verlust    = 100.0; // [EINZEL] Verlust je Position in Kontowaehrung (positiv eintragen)
extern bool   Einzel_Gewinn_An  = false; // [EINZEL] eine einzelne Position bei diesem Gewinn schliessen?
extern double Einzel_Gewinn     = 100.0; // [EINZEL] Gewinn je Position in Kontowaehrung

extern string Note_ALS = "===== 110. ALLE POSITIONEN SCHLIESSEN BEI GEWINN/VERLUST (Manager 99) =====";  // .
extern bool   Alle_Verlust_An = false; // [ALLE] alle eigenen Positionen (alle Leitern) bei diesem Gesamtverlust schliessen?
extern double Alle_Verlust    = 100.0; // [ALLE] Gesamtverlust in Kontowaehrung (positiv eintragen)
extern bool   Alle_Gewinn_An  = false; // [ALLE] alle eigenen Positionen bei diesem Gesamtgewinn schliessen?
extern double Alle_Gewinn     = 100.0; // [ALLE] Gesamtgewinn in Kontowaehrung

extern string Note_TPW = "===== 111. TP AUFWEITEN UND SL AUFS ZIEL (Wunsch V.47) =====";  // .
extern bool   TPW_Aktiv = false; // [TP WEITER] TP weiter weg legen, sobald der Kurs TPW_AbR erreicht? Wichtig: TPW_AbR muss UNTER dem TP liegen, sonst schliesst der TP vorher
extern double TPW_AbR   = 1.8;   // [TP WEITER] ab so viel R Gewinn wird der TP verlegt
extern double TPW_AufR  = 5.0;   // [TP WEITER] neuer TP bei Einstieg plus so viel R
extern bool   SLZ_Aktiv = false; // [SL AUFS ZIEL] SL auf das Ziel sichern, sobald der Kurs SLZ_AbR erreicht?
extern double SLZ_AbR   = 2.2;   // [SL AUFS ZIEL] ab so viel R Gewinn wird der SL gezogen
extern double SLZ_AufR  = 2.0;   // [SL AUFS ZIEL] SL auf Einstieg plus so viel R. Bei R:R 1:2 sind 2 R genau das Ziel der Stufe (Defizit plus Zielgewinn)

extern string Note_FSL = "===== 112. SL FUER FREILAEUFER (Wunsch V.47) =====";  // .
extern bool   Frei_SL2BE = false;    // [FREILAEUFER] SL eines Freilaeufers automatisch sichern, damit er nicht mehr im Minus endet? Gilt fuer alle Leitern. Ab Werk AUS: im Backtest (Gold, TP 5 R) kostete es viel Gewinn, weil Freilaeufer sonst bis zum TP laufen
extern ENUM_FREI_SL Frei_SL_Art = FSL_BE; // [FREILAEUFER] 1 = Break-Even plus Puffer | 2 = Gewinn sichern (Frei_SL_R)
extern double Frei_SL_R  = 1.0;      // [FREILAEUFER] nur Art 2: SL auf Einstieg plus so viel R

extern string Note_12 = "===== 113. DASHBOARD (Manager 250) =====";  // .
extern bool   Dashboard_An        = true;        // [DASHBOARD] anzeigen?
extern int    Dashboard_X         = 20;          // [DASHBOARD] Abstand vom linken Rand
extern int    Dashboard_Y         = 20;          // [DASHBOARD] Abstand vom oberen Rand
extern int    Dashboard_Breite    = 655;         // [DASHBOARD] Breite in Pixeln. Mit Dashboard_BreiteAuto die MINDESTbreite, sonst fest
extern bool   Dashboard_BreiteAuto = true;       // [DASHBOARD] Panel automatisch breiter machen, sobald eine Zeile ueber den Rahmen liefe (z.B. eine lange Magic)? Knoepfe und Trennlinien wachsen mit. Aus = es gilt genau Dashboard_Breite. Wie Dashboard_AutoHoehe fuer die Hoehe
extern int    Dashboard_Hoehe     = 730;         // [DASHBOARD] Hoehe
extern int    Dashboard_Zeile     = 13;          // [DASHBOARD] Zeilenhoehe. Der Manager V.241 nutzt 14 (Dashboard_RowHeight)
extern color  Dashboard_BG        = C'10,10,10'; // [DASHBOARD] Hintergrund
extern color  Dashboard_Rahmen    = clrGold;     // [DASHBOARD] Rahmen
extern string Dashboard_Schrift   = "Consolas";  // [DASHBOARD] Schriftart
extern int    Dashboard_Groesse   = 8;           // [DASHBOARD] Schriftgroesse
extern int    Dashboard_TitelGroesse = 10;       // [DASHBOARD] Schriftgroesse des Titels -WEALTH-WARRIORS-EA-. 10 = wie bisher (Panelschrift 8 + 2). Der Manager V.241 nimmt 13. Die Panelschrift selbst stellt Dashboard_Groesse ein
extern bool   Dashboard_Kaesten  = true;         // [DASHBOARD] V.51: Titel und Ueberschriften (SETTINGS, RISK ...) MITTIG in einem Kasten, wie im ORB-Manager. false = wie bis V.50 links in der Trennlinie
extern color  Farbe_Kasten       = clrGold;      // [COLOR] V.51: Rahmen der Kaesten um Titel und Ueberschriften
extern color  Farbe_KastenBG     = C'10,10,10'; // [COLOR] V.51: Hintergrund in den Kaesten
extern color  Farbe_KastenText   = clrGold;      // [COLOR] V.51: Schrift der Ueberschriften im Kasten (der Titel behaelt Farbe_Titel)
extern int    Kasten_TitelGroesse = 12;          // [DASHBOARD] V.52: Schriftgroesse des Titels im Kasten-Stil (Dashboard_TitelGroesse gilt fuer den alten Stil)
extern int    Kasten_SchriftGroesse = 9;         // [DASHBOARD] V.52: Schriftgroesse der Ueberschriften im Kasten (SETTINGS, RISK ...). 0 = Dashboard_UeberschriftGroesse
extern int    Kasten_Luft        = 5;            // [DASHBOARD] V.52: Luft in Pixeln UEBER und UNTER jedem Ueberschrift-Kasten
extern int    Kasten_KopfAbstand = 6;            // [DASHBOARD] V.52: Abstand in Pixeln zwischen Titel, Knopfreihe und erster Zeile
extern int    Kasten_Polster     = 6;            // [DASHBOARD] V.51: Luft in Pixeln links und rechts zwischen Text und Kastenrahmen
extern int    Dashboard_UeberschriftGroesse = 0; // [DASHBOARD] Schriftgroesse der Ueberschriften in den Trennlinien (SETTINGS, RISK, LADDER ...). 0 = wie die Panelschrift (Dashboard_Groesse)
extern double Dashboard_ZeichenB  = 0;           // [DASHBOARD] Breite eines Zeichens in Pixeln, auch mit Komma, z.B. 6.5. 0 = der EA misst die Schrift (empfohlen)
extern int    Dashboard_LinieEndeKorr = 0;       // [DASHBOARD] Ende der Trennlinien von Hand verschieben, in PIXELN: + = laenger, - = kuerzer. Die Linie besteht aus Strichen und waechst nur um ganze Striche (rund 6-7 px)
extern ENUM_SPALTE2 Dashboard_Spalte2Modus = S2M_FEST_ALLE; // [DASHBOARD] Wo die zweite Spalte (Time, Currency, Spread ...) steht. 1 = fest, egal welche Bloecke offen sind
extern int    Dashboard_SpaltenLuecke = 45;      // [DASHBOARD] Nur Modus 1 und 2: Luft in Pixeln zwischen dem laengsten Wert links und der zweiten Spalte. V.33 hatte rund 150, V.34 bis V.38 35
extern int    Dashboard_Wert2Abstand = 105;      // [DASHBOARD] Nur Modus 1 und 2: Abstand Beschriftung -> Wert in Spalte 2, wie Dashboard_WertX in Spalte 1. Bleibt fest
extern int    Dashboard_StufenGroesse = 8;       // [DASHBOARD] Schriftgroesse in den Stufen-Knoepfen mit Einsatz und Gewinn (1:8.82/17.64). Die Leiter-Knoepfe darueber haben seit V.36 eine eigene Groesse
extern int    Dashboard_LeiterGroesse = 0;       // [DASHBOARD] Schriftgroesse in den Leiter-Knoepfen L1-S2-SHORT ueber den Stufen. 0 = wie die Knoepfe unten (Dashboard_Groesse)
extern ENUM_TEXT_RICHTUNG Text_Richtung = TR_LONGSHORT; // [DASHBOARD] Wie die Richtung geschrieben wird - in der Statuszeile, bei "Letzte St." und in den Rueckfragen
extern string Status_Pfeil  = "->";             // [DASHBOARD] Zeichen zwischen dem geschlossenen Trade und der naechsten Stufe in der Statuszeile
extern ENUM_KNOPF_ZAHL Stufen_Knopf_Zahlen = KZ_ZWEI; // [DASHBOARD] Betraege in den Stufenknoepfen: 1 = mit zwei Nachkommastellen (1:8.82/17.64) | 2 = ganze Zahlen gerundet (1:9/18). Links der Einsatz, rechts der Gewinn beim TP
extern bool   Leiter_Knoepfe_Zeigen    = true; // [DASHBOARD] Leiter-Knoepfe L1-S4, L2-S1 ... in einer Reihe UEBER den Stufenknoepfen zeigen? Nur bei mehr als einer Leiter
extern bool   Leiter_Umschalter_Zeigen = true; // [DASHBOARD] Umschalter "Leiter 1/5" unten als letzten Knopf zeigen? Nur bei mehr als einer Leiter. Sind beide aus, laesst sich die angezeigte Leiter nicht mehr wechseln
extern bool   Dashboard_AutoHoehe = true;        // [DASHBOARD] Hoehe aus der Zahl der Zeilen rechnen? false = Dashboard_Hoehe gilt
extern int    Dashboard_WertX     = 105;         // [DASHBOARD] Abstand Beschriftung -> Wert in Spalte 1
extern int    Dashboard_Spalte2X  = 350;         // [DASHBOARD] Beginn der zweiten Spalte in Pixeln. Gilt nur bei Dashboard_Spalte2Modus 3
extern int    Dashboard_Wert2X    = 455;         // [DASHBOARD] Beginn des Wertes in Spalte 2 in Pixeln. Gilt nur bei Dashboard_Spalte2Modus 3
extern int    Dashboard_KnopfH    = 18;          // [DASHBOARD] Hoehe der Knoepfe
extern int    Dashboard_KnopfLuecke = 4;         // [DASHBOARD] Luecke zwischen zwei Knoepfen - gilt WAAGERECHT UND SENKRECHT gleichermassen
extern int    Dashboard_KnopfSpalten= 5;         // [DASHBOARD] Wieviele Stufen-Knoepfe in einer Reihe stehen
extern int    Dashboard_Rand      = 7;           // [DASHBOARD] Innenrand links und rechts. Bestimmt zugleich die Knopfbreite, damit die Reihe MITTIG sitzt
extern int    Dashboard_BlockAbstand = 3;        // [DASHBOARD] Luft ueber UND unter dem Knopfblock, in Pixeln. Beide Seiten gleich - ungefaehr soviel wie zwischen zwei Knoepfen
extern int    Dashboard_FaktorDez = 4;           // [DASHBOARD] Nachkommastellen des Progressionsfaktors. Nullen am Ende fallen weg: 1.5000 wird zu 1.5
extern bool   Dashboard_ImmerVorn = true;        // [DASHBOARD] Panel vorn halten?
extern int    Dashboard_VornSek   = 30;          // [DASHBOARD] Pruefabstand dafuer (Sekunden). Bis V.45 waren es 3 - das Dashboard schob sich dabei staendig vor das OsMA-Feld
extern bool   Dashboard_VornBeiKlick = true;     // [DASHBOARD] Ein Klick ins Dashboard holt es sofort nach vorn, ohne die Sekunden abzuwarten. Ein Klick ins OsMA-Feld holt umgekehrt dieses nach vorn

extern string Note_12c = "===== 114. BESCHRIFTUNGEN =====";  // .
extern string Text_Restoffen = "-Freilaeufer:"; // [TEXT] Beschriftung der Zeile mit den Positionen ausserhalb der Leiter. Alternativ z.B. "-Restoffen:"
extern int    AllLeitern_Spalten = 4;    // [LABELS] ALL LADDERS: wieviele Spalten je Leiter. 2 = Ergebnis und Schwebend (wie bis V.44) | 3 = dazu der Durchgang | 4 = dazu Netto, also Durchgang plus Schwebend - was bei "jetzt zu" herauskaeme
extern string Text_AL_Durchgang = "|-Durchgang:"; // [TEXT] ALL LADDERS: Beschriftung der dritten Spalte (realisiert im laufenden Durchgang)
extern string Text_AL_Schwebend = "|-Schwebend:"; // [TEXT] ALL LADDERS: Beschriftung der Spalte mit dem Schwebenden
extern string Text_AL_Netto     = "|-Netto:";     // [TEXT] ALL LADDERS: Beschriftung der Netto-Spalte
extern string Text_Plan      = "-Plan:";       // [TEXT] Was die Stufe bringen bzw. kosten SOLLTE. Hiess bis V.15 "-Soll:"
extern string Text_Ergebnis  = "|-Ergebnis:";  // [TEXT] Was wirklich herauskam, inklusive Spread, Slippage, Kommission und Swap. Hiess bis V.15 "-Ist:"
extern string Text_Abweichung= "-Abweichung:"; // [TEXT] Ergebnis minus Plan. Plus heisst besser als geplant
extern string Text_ModTrenner = "-";            // [TEXT] Zeichen zwischen Modusnummer und Modusname. "-" ergibt 1-MANUELL, " - " ergibt 1 - MANUELL
extern string Text_ProzTrenner = "=";  // [DASHBOARD] Zeichen zwischen einem Betrag und seinem Prozentwert: -604.16-$=(-2.05-%)

extern string Note_12i = "===== 115. BLOECKE EINKLAPPEN =====";  // .
extern bool Block_Kopf_Zu    = false;  // [BLOCK 0] Kopf (Datum, Broker, Balance, Equity, Symbol) beim Start zugeklappt?
extern bool Block_Modi_Zu    = false;  // [BLOCK 1] Modi (Handel, Auto, Waechter, Zyklus-Ende, Richtung, Einstieg)
extern bool Block_Markt_Zu   = false;  // [BLOCK 2] Markt (ATR, SL, TP, R:R)
extern bool Block_Leiter_Zu  = false;  // [BLOCK 3] LEITER
extern bool Block_Session_Zu = false;  // [BLOCK 4] SESSION TARGET
extern bool Block_Tag_Zu     = false;  // [BLOCK 5] DAILY GOALS
extern bool Block_Stufen_Zu  = false;  // [BLOCK 6] die Stufenknoepfe selbst
extern bool Block_Letzt_Zu   = false;  // [BLOCK 7] letzter Trade (Plan, Ergebnis, Abweichung)
extern bool Block_Stat_Zu    = false;  // [BLOCK 8] STATISTIK
extern bool Block_Unten_Zu   = false;  // [BLOCK 9] unterer Bereich: Statuszeile und Aktionsknoepfe
extern bool Block_Leitern_Zu = false;  // [BLOCK 10] ACTIVE LADDERS - eine Zeile je Leiter, nur bei mehr als einer
extern bool Block_Alle_Zu    = false;  // [BLOCK 11] ALL LADDERS - alle Leitern zusammen, nur bei mehr als einer
extern int  Block_KnopfB     = 22;     // [BLOCK] Breite des Schalters an der Trennlinie. Schmaler als die Kopfknoepfe (33)
extern int  Block_KnopfH     = 11;     // [BLOCK] Hoehe des Schalters an der Trennlinie

extern string Note_13 = "===== 116. FARBEN =====";  // .
extern color Farbe_Titel    = clrGold;       // [COLOR] Titel -WEALTH-WARRIORS-EA-. Gold wie im Manager V.241 (Color_DashboardTitle) - so hebt er sich von den weissen Ueberschriften in den Trennlinien ab
extern color Farbe_Label    = clrWhite;      // [COLOR] Beschriftungen (die Werte dahinter bleiben farbig)
extern color Farbe_Wert     = clrWhite;      // [COLOR] Werte
extern color Farbe_Trenner  = C'60,60,60';   // [COLOR] Trennlinien
extern color Farbe_Ueberschrift = clrWhite;  // [COLOR] Ueberschriften in den Trennlinien: SETTINGS, RISK, LADDER, SESSION TARGET ... Die Striche selbst behalten Farbe_Trenner
extern color Farbe_Plus     = clrLimeGreen;  // [COLOR] Gewinn
extern color Farbe_Minus    = clrTomato;     // [COLOR] Verlust
extern color Farbe_Warnung  = clrGold;       // [COLOR] Warnung
extern color Farbe_StufeAn  = C'0,140,70';   // [COLOR] aktive Stufe (Knopf)
extern color Farbe_StufeAus = C'45,45,45';   // [COLOR] inaktive Stufe (Knopf)
extern color Farbe_StufeAnAuto = clrNONE;    // [COLOR] aktive Stufe im AUTOMATIK-Modus. clrNONE = dieselbe Farbe wie im Handmodus (Farbe_StufeAn). Die uebrigen Knoepfe bleiben gesperrt-grau
extern color Farbe_Buy      = C'0,130,60';   // [COLOR] BUY-Knopf
extern color Farbe_Sell     = C'180,40,40';  // [COLOR] SELL-Knopf
extern color Farbe_Gesperrt = C'35,35,35';   // [COLOR] gesperrter Knopf
extern color Farbe_KnopfRahmen = clrGold;    // [COLOR] Rahmen der Knoepfe. Getrennt vom Panel-Rahmen einstellbar
extern color Farbe_KopfKnopfAn  = C'0,140,70';  // [COLOR] Kopfleisten-Knopf eingeschaltet
extern color Farbe_KopfKnopfAus = C'55,55,55';  // [COLOR] Kopfleisten-Knopf ausgeschaltet
extern color Farbe_BlockKnopfZu = clrDodgerBlue; // [COLOR] Schalter der KNOPF-Bereiche STAGES und CONTROLS. Seit V.41 immer, auf- wie zugeklappt, damit sie sich von den Text-Bloecken abheben. CONTROLS bei Pause: rot (Farbe_Sell)

extern string Note_12d = "===== 117. BUTTON-LEISTE OBEN RECHTS (Manager 253) =====";  // .
extern bool Kopf_Zeigen      = true;   // [HEADER] Knopfleiste oben rechts im Panel anzeigen?
extern int  Kopf_KnopfB      = 33;     // [HEADER] Breite eines Kopf-Knopfes. UNGERADE Werte zentrieren die Beschriftung sauber - MT4 rundet beim Zentrieren ab
extern string Kopf_Text_Min  = "[-]";  // [HEADER] Beschriftung des Einklapp-Knopfes
extern string Kopf_Text_Max  = "[+]";  // [HEADER] Beschriftung im eingeklappten Zustand
extern int  Kopf_KnopfH      = 15;     // [HEADER] Hoehe eines Kopf-Knopfes
extern int  Kopf_Reihen      = 1;      // [HEADER] Auf wieviele Reihen die Kopfknoepfe verteilt werden (1 bis 3), rechtsbuendig wie im Manager V.241. Bei mehr als einer Reihe rueckt der Einklapp-Schalter des Kopfblocks nach links vor die Knoepfe
extern int  Kopf_RandOben    = 5;      // [HEADER] Abstand der Knoepfe zur oberen Panelkante. Im eingeklappten Zustand sitzen sie damit mittig
extern bool Kopf_Zeige_ON    = true;   // [HEADER] Knopf ON  - Handel scharf/aus
extern bool Kopf_Zeige_AUTO  = true;   // [HEADER] Knopf A   - Handelsmodus MANUELL / AUTOMATIK umschalten, wie der Knopf MAN/AUTO unten. Gruen = Automatik
extern bool Kopf_Zeige_X     = true;   // [HEADER] Knopf X   - alles schliessen
extern bool Kopf_Zeige_MIN   = true;   // [HEADER] Knopf [-] - Panel einklappen
extern bool Kopf_Zeige_EMA   = true;   // [HEADER] Knopf EMA - gleitenden Durchschnitt zeichnen
extern bool Kopf_Zeige_S     = true;   // [HEADER] Knopf S   - Kursskala festhalten
extern bool Kopf_Zeige_VW    = true;   // [HEADER] Knopf VW  - VWAP zeichnen
extern bool Kopf_Zeige_SIG   = true;   // [HEADER] Knopf SIG - Signalpfeile 5/8/13
extern bool Kopf_Zeige_LV    = true;   // [HEADER] Knopf L   - Kursmarken Tag/Woche/Monat
extern bool Kopf_Zeige_RR    = true;   // [HEADER] Knopf RR  - R-Level-Linien an den Signalpfeilen
extern bool Kopf_Zeige_BEL   = true;   // [HEADER] Knopf L2BE    - SL der ANGEZEIGTEN Leiter auf Break-Even plus Puffer
extern bool Kopf_Zeige_BEA   = true;   // [HEADER] Knopf A2BE    - SL ALLER Leitern auf Break-Even plus Puffer
extern bool Kopf_Zeige_TPL   = true;   // [HEADER] Knopf L-TP50  - Teilschluss der ANGEZEIGTEN Leiter (Teil_Knopf_Prozent)
extern bool Kopf_Zeige_TPA   = true;   // [HEADER] Knopf A-TP50  - Teilschluss ALLER Leitern
extern bool Kopf_Zeige_SLF   = true;   // [HEADER] Knopf L-SL   - SL der angezeigten Leiter freigeben oder wieder fixieren
extern bool Kopf_Zeige_TPF   = true;   // [HEADER] Knopf L-TP   - TP der angezeigten Leiter freigeben oder wieder fixieren
extern bool Kopf_Zeige_SLA   = true;   // [HEADER] Knopf A-SL   - SL ALLER Leitern freigeben oder wieder fixieren
extern bool Kopf_Zeige_TPFA  = true;   // [HEADER] Knopf A-TP   - TP ALLER Leitern freigeben oder wieder fixieren

extern string Note_12h = "===== 118. EINZELNE KNOEPFE (0 = gemeinsame Groesse, clrNONE = gemeinsame Farbe) (Manager 254) =====";  // .
extern int   KB_ON_B    = 0;        // [BUTTON ON] Breite. 0 = Kopf_KnopfB (Handel scharf/aus)
extern int   KB_ON_H    = 0;        // [BUTTON ON] Hoehe. 0 = Kopf_KnopfH
extern color KB_ON_An   = clrNONE;  // [BUTTON ON] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_ON_Aus  = clrNONE;  // [BUTTON ON] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_ON_Txt  = clrNONE;  // [BUTTON ON] Schriftfarbe. clrNONE = weiss
extern color KB_ON_Rah  = clrNONE;  // [BUTTON ON] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_AUTO_B   = 0;        // [BUTTON A] Breite. 0 = Kopf_KnopfB (Handelsmodus)
extern int   KB_AUTO_H   = 0;        // [BUTTON A] Hoehe. 0 = Kopf_KnopfH
extern color KB_AUTO_An  = clrNONE;  // [BUTTON A] Farbe bei AUTOMATIK. clrNONE = Farbe_KopfKnopfAn
extern color KB_AUTO_Aus = clrNONE;  // [BUTTON A] Farbe bei MANUELL. clrNONE = Farbe_KopfKnopfAus
extern color KB_AUTO_Txt = clrNONE;  // [BUTTON A] Schriftfarbe. clrNONE = weiss
extern color KB_AUTO_Rah = clrNONE;  // [BUTTON A] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_BEL_B    = 40;       // [BUTTON L2BE] Breite. 0 = Kopf_KnopfB
extern int   KB_BEL_H    = 0;        // [BUTTON L2BE] Hoehe. 0 = Kopf_KnopfH
extern color KB_BEL_An   = clrNONE;  // [BUTTON L2BE] Farbe, solange etwas offen ist. clrNONE = Farbe_KopfKnopfAn
extern color KB_BEL_Aus  = clrNONE;  // [BUTTON L2BE] Farbe ohne offene Position. clrNONE = Farbe_KopfKnopfAus
extern color KB_BEL_Txt  = clrNONE;  // [BUTTON L2BE] Schriftfarbe. clrNONE = weiss
extern color KB_BEL_Rah  = clrNONE;  // [BUTTON L2BE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_BEA_B    = 40;       // [BUTTON A2BE] Breite. 0 = Kopf_KnopfB
extern int   KB_BEA_H    = 0;        // [BUTTON A2BE] Hoehe. 0 = Kopf_KnopfH
extern color KB_BEA_An   = clrNONE;  // [BUTTON A2BE] Farbe, solange etwas offen ist
extern color KB_BEA_Aus  = clrNONE;  // [BUTTON A2BE] Farbe ohne offene Position
extern color KB_BEA_Txt  = clrNONE;  // [BUTTON A2BE] Schriftfarbe
extern color KB_BEA_Rah  = clrNONE;  // [BUTTON A2BE] Rahmenfarbe
extern int   KB_TPL_B    = 40;       // [BUTTON L-TP50] Breite. 0 = Kopf_KnopfB
extern int   KB_TPL_H    = 0;        // [BUTTON L-TP50] Hoehe. 0 = Kopf_KnopfH
extern color KB_TPL_An   = clrNONE;  // [BUTTON L-TP50] Farbe, solange etwas offen ist
extern color KB_TPL_Aus  = clrNONE;  // [BUTTON L-TP50] Farbe ohne offene Position
extern color KB_TPL_Txt  = clrNONE;  // [BUTTON L-TP50] Schriftfarbe
extern color KB_TPL_Rah  = clrNONE;  // [BUTTON L-TP50] Rahmenfarbe
extern int   KB_TPA_B    = 40;       // [BUTTON A-TP50] Breite. 0 = Kopf_KnopfB
extern int   KB_TPA_H    = 0;        // [BUTTON A-TP50] Hoehe. 0 = Kopf_KnopfH
extern color KB_TPA_An   = clrNONE;  // [BUTTON A-TP50] Farbe, solange etwas offen ist
extern color KB_TPA_Aus  = clrNONE;  // [BUTTON A-TP50] Farbe ohne offene Position
extern color KB_TPA_Txt  = clrNONE;  // [BUTTON A-TP50] Schriftfarbe
extern color KB_TPA_Rah  = clrNONE;  // [BUTTON A-TP50] Rahmenfarbe
extern int   KB_SLF_B    = 44;       // [BUTTON L-SL] Breite. 0 = Kopf_KnopfB
extern int   KB_SLF_H    = 0;        // [BUTTON L-SL] Hoehe. 0 = Kopf_KnopfH
extern color KB_SLF_An   = clrNONE;  // [BUTTON L-SL] Farbe, solange der SL FIXIERT ist. clrNONE = Farbe_KopfKnopfAn
extern color KB_SLF_Aus  = clrNONE;  // [BUTTON L-SL] Farbe, solange der SL FREI ist. clrNONE = gelb (Farbe_Warnung)
extern color KB_SLF_Txt  = clrNONE;  // [BUTTON L-SL] Schriftfarbe. clrNONE = weiss
extern color KB_SLF_Rah  = clrNONE;  // [BUTTON L-SL] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_TPF_B    = 44;       // [BUTTON L-TP] Breite. 0 = Kopf_KnopfB
extern int   KB_TPF_H    = 0;        // [BUTTON L-TP] Hoehe. 0 = Kopf_KnopfH
extern color KB_TPF_An   = clrNONE;  // [BUTTON L-TP] Farbe, solange der TP FIXIERT ist
extern color KB_TPF_Aus  = clrNONE;  // [BUTTON L-TP] Farbe, solange der TP FREI ist. clrNONE = gelb
extern color KB_TPF_Txt  = clrNONE;  // [BUTTON L-TP] Schriftfarbe
extern color KB_TPF_Rah  = clrNONE;  // [BUTTON L-TP] Rahmenfarbe
extern int   KB_SLA_B    = 44;       // [BUTTON A-SL] Breite. 0 = Kopf_KnopfB
extern int   KB_SLA_H    = 0;        // [BUTTON A-SL] Hoehe. 0 = Kopf_KnopfH
extern color KB_SLA_An   = clrNONE;  // [BUTTON A-SL] Farbe, solange ueberall fixiert ist
extern color KB_SLA_Aus  = clrNONE;  // [BUTTON A-SL] Farbe, sobald eine Leiter frei ist. clrNONE = gelb
extern color KB_SLA_Txt  = clrNONE;  // [BUTTON A-SL] Schriftfarbe
extern color KB_SLA_Rah  = clrNONE;  // [BUTTON A-SL] Rahmenfarbe
extern int   KB_TPFA_B   = 44;       // [BUTTON A-TP] Breite. 0 = Kopf_KnopfB
extern int   KB_TPFA_H   = 0;        // [BUTTON A-TP] Hoehe. 0 = Kopf_KnopfH
extern color KB_TPFA_An  = clrNONE;  // [BUTTON A-TP] Farbe, solange ueberall fixiert ist
extern color KB_TPFA_Aus = clrNONE;  // [BUTTON A-TP] Farbe, sobald eine Leiter frei ist
extern color KB_TPFA_Txt = clrNONE;  // [BUTTON A-TP] Schriftfarbe
extern color KB_TPFA_Rah = clrNONE;  // [BUTTON A-TP] Rahmenfarbe
extern int   KB_EMA_B    = 0;        // [BUTTON EMA] Breite. 0 = Kopf_KnopfB (EMA-Linie)
extern int   KB_EMA_H    = 0;        // [BUTTON EMA] Hoehe. 0 = Kopf_KnopfH
extern color KB_EMA_An   = clrNONE;  // [BUTTON EMA] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_EMA_Aus  = clrNONE;  // [BUTTON EMA] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_EMA_Txt  = clrNONE;  // [BUTTON EMA] Schriftfarbe. clrNONE = weiss
extern color KB_EMA_Rah  = clrNONE;  // [BUTTON EMA] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_VW_B    = 0;        // [BUTTON VW] Breite. 0 = Kopf_KnopfB (VWAP-Linie)
extern int   KB_VW_H    = 0;        // [BUTTON VW] Hoehe. 0 = Kopf_KnopfH
extern color KB_VW_An   = clrNONE;  // [BUTTON VW] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_VW_Aus  = clrNONE;  // [BUTTON VW] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_VW_Txt  = clrNONE;  // [BUTTON VW] Schriftfarbe. clrNONE = weiss
extern color KB_VW_Rah  = clrNONE;  // [BUTTON VW] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_X_B    = 0;        // [BUTTON X] Breite. 0 = Kopf_KnopfB (alles schliessen)
extern int   KB_X_H    = 0;        // [BUTTON X] Hoehe. 0 = Kopf_KnopfH
extern color KB_X_An   = clrNONE;  // [BUTTON X] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_X_Aus  = clrNONE;  // [BUTTON X] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_X_Txt  = clrNONE;  // [BUTTON X] Schriftfarbe. clrNONE = weiss
extern color KB_X_Rah  = clrNONE;  // [BUTTON X] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_S_B    = 0;        // [BUTTON S] Breite. 0 = Kopf_KnopfB (Kursskala festhalten)
extern int   KB_S_H    = 0;        // [BUTTON S] Hoehe. 0 = Kopf_KnopfH
extern color KB_S_An   = clrNONE;  // [BUTTON S] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_S_Aus  = clrNONE;  // [BUTTON S] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_S_Txt  = clrNONE;  // [BUTTON S] Schriftfarbe. clrNONE = weiss
extern color KB_S_Rah  = clrNONE;  // [BUTTON S] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_MIN_B    = 0;        // [BUTTON MIN] Breite. 0 = Kopf_KnopfB (Panel einklappen)
extern int   KB_MIN_H    = 0;        // [BUTTON MIN] Hoehe. 0 = Kopf_KnopfH
extern color KB_MIN_An   = clrNONE;  // [BUTTON MIN] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_MIN_Aus  = clrNONE;  // [BUTTON MIN] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_MIN_Txt  = clrNONE;  // [BUTTON MIN] Schriftfarbe. clrNONE = weiss
extern color KB_MIN_Rah  = clrNONE;  // [BUTTON MIN] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_SIG_B    = 0;       // [BUTTON SIG] Breite. 0 = Kopf_KnopfB (Signalpfeile)
extern int   KB_SIG_H    = 0;       // [BUTTON SIG] Hoehe. 0 = Kopf_KnopfH
extern color KB_SIG_An   = clrNONE; // [BUTTON SIG] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_SIG_Aus  = clrNONE; // [BUTTON SIG] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_SIG_Txt  = clrNONE; // [BUTTON SIG] Schriftfarbe. clrNONE = weiss
extern color KB_SIG_Rah  = clrNONE; // [BUTTON SIG] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_LV_B    = 0;       // [BUTTON LV] Breite. 0 = Kopf_KnopfB (Kursmarken)
extern int   KB_LV_H    = 0;       // [BUTTON LV] Hoehe. 0 = Kopf_KnopfH
extern color KB_LV_An   = clrNONE; // [BUTTON LV] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_LV_Aus  = clrNONE; // [BUTTON LV] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_LV_Txt  = clrNONE; // [BUTTON LV] Schriftfarbe. clrNONE = weiss
extern color KB_LV_Rah  = clrNONE; // [BUTTON LV] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_RR_B    = 0;       // [BUTTON RR] Breite. 0 = Kopf_KnopfB (R-Level-Linien)
extern int   KB_RR_H    = 0;       // [BUTTON RR] Hoehe. 0 = Kopf_KnopfH
extern color KB_RR_An   = clrNONE; // [BUTTON RR] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_RR_Aus  = clrNONE; // [BUTTON RR] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_RR_Txt  = clrNONE; // [BUTTON RR] Schriftfarbe. clrNONE = weiss
extern color KB_RR_Rah  = clrNONE; // [BUTTON RR] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_BUY_B  = 0;        // [BUTTON BUY] Breite. 0 = gemeinsame Breite (Kaufen)
extern int   KA_BUY_H  = 0;        // [BUTTON BUY] Hoehe. 0 = Dashboard_KnopfH
extern color KA_BUY_F  = clrNONE;  // [BUTTON BUY] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_BUY_T  = clrNONE;  // [BUTTON BUY] Schriftfarbe. clrNONE = die bisherige
extern color KA_BUY_R  = clrNONE;  // [BUTTON BUY] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_SELL_B  = 0;        // [BUTTON SELL] Breite. 0 = gemeinsame Breite (Verkaufen)
extern int   KA_SELL_H  = 0;        // [BUTTON SELL] Hoehe. 0 = Dashboard_KnopfH
extern color KA_SELL_F  = clrNONE;  // [BUTTON SELL] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_SELL_T  = clrNONE;  // [BUTTON SELL] Schriftfarbe. clrNONE = die bisherige
extern color KA_SELL_R  = clrNONE;  // [BUTTON SELL] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_MODE_B  = 0;        // [BUTTON MODE] Breite. 0 = gemeinsame Breite (Hand/Automatik)
extern int   KA_MODE_H  = 0;        // [BUTTON MODE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_MODE_F  = clrNONE;  // [BUTTON MODE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_MODE_T  = clrNONE;  // [BUTTON MODE] Schriftfarbe. clrNONE = die bisherige
extern color KA_MODE_R  = clrNONE;  // [BUTTON MODE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_PAUSE_B  = 0;        // [BUTTON PAUSE] Breite. 0 = gemeinsame Breite (Pause/Weiter)
extern int   KA_PAUSE_H  = 0;        // [BUTTON PAUSE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_PAUSE_F  = clrNONE;  // [BUTTON PAUSE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_PAUSE_T  = clrNONE;  // [BUTTON PAUSE] Schriftfarbe. clrNONE = die bisherige
extern color KA_PAUSE_R  = clrNONE;  // [BUTTON PAUSE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_CLOSE_B  = 0;        // [BUTTON CLOSE] Breite. 0 = gemeinsame Breite (alles schliessen)
extern int   KA_CLOSE_H  = 0;        // [BUTTON CLOSE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_CLOSE_F  = clrNONE;  // [BUTTON CLOSE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_CLOSE_T  = clrNONE;  // [BUTTON CLOSE] Schriftfarbe. clrNONE = die bisherige
extern color KA_CLOSE_R  = clrNONE;  // [BUTTON CLOSE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_RESET_B  = 0;        // [BUTTON RESET] Breite. 0 = gemeinsame Breite (zuruecksetzen)
extern int   KA_RESET_H  = 0;        // [BUTTON RESET] Hoehe. 0 = Dashboard_KnopfH
extern color KA_RESET_F  = clrNONE;  // [BUTTON RESET] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_RESET_T  = clrNONE;  // [BUTTON RESET] Schriftfarbe. clrNONE = die bisherige
extern color KA_RESET_R  = clrNONE;  // [BUTTON RESET] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_TOLOG_B  = 0;        // [BUTTON TOLOG] Breite. 0 = gemeinsame Breite (auf die logische Stufe)
extern int   KA_TOLOG_H  = 0;        // [BUTTON TOLOG] Hoehe. 0 = Dashboard_KnopfH
extern color KA_TOLOG_F  = clrNONE;  // [BUTTON TOLOG] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_TOLOG_T  = clrNONE;  // [BUTTON TOLOG] Schriftfarbe. clrNONE = die bisherige
extern color KA_TOLOG_R  = clrNONE;  // [BUTTON TOLOG] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen

extern int   KA_RSTALL_B  = 0;       // [BUTTON RESET ALL] Breite. 0 = passend zur Beschriftung (alle Leitern und Statistik)
extern int   KA_RSTALL_H  = 0;       // [BUTTON RESET ALL] Hoehe. 0 = Dashboard_KnopfH
extern color KA_RSTALL_F  = clrNONE; // [BUTTON RESET ALL] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_RSTALL_T  = clrNONE; // [BUTTON RESET ALL] Schriftfarbe. clrNONE = die bisherige
extern color KA_RSTALL_R  = clrNONE; // [BUTTON RESET ALL] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen

extern string Note_14 = "===== 119. RUECKFRAGEN (Manager 269) =====";  // .
extern bool Frage_Buy      = true;   // [CONFIRM] vor dem Kauf nachfragen?
extern bool Frage_Sell     = true;   // [CONFIRM] vor dem Verkauf nachfragen?
extern ENUM_FRAGE_STUFE Frage_Stufe = FS_IMMER; // [CONFIRM] wann beim Stufenwechsel nachgefragt wird
extern bool Frage_Reset    = true;   // [CONFIRM] vor dem Zuruecksetzen nachfragen?
extern bool Frage_CloseAll = true;   // [CONFIRM] vor dem Schliessen aller Trades nachfragen?
extern bool Frage_CloseLeiter = true;// [CONFIRM] Knopf CLOSE unten - NUR die angezeigte Leiter schliessen. Der Kopfknopf X nimmt alle Leitern und haengt an Frage_CloseAll
extern bool Frage_Pause    = false;  // [CONFIRM] vor PAUSE / WEITER nachfragen? Ab Werk aus - der Knopf soll schnell gehen
extern bool Frage_Kopf_ON  = true;   // [CONFIRM] Kopfknopf ON  - Handel scharf/aus
extern bool Frage_Kopf_EMA = true;   // [CONFIRM] Kopfknopf EMA - Linie ein/aus
extern bool Frage_Kopf_VW  = true;   // [CONFIRM] Kopfknopf VW  - VWAP ein/aus
extern bool Frage_Kopf_S   = true;   // [CONFIRM] Kopfknopf S   - Kursskala festhalten
extern bool Frage_Kopf_SIG = true;   // [CONFIRM] Kopfknopf SIG - Signalpfeile ein/aus
extern bool Frage_Kopf_LV  = true;   // [CONFIRM] Kopfknopf L   - Kursmarken ein/aus
extern bool Frage_Kopf_RR  = true;   // [CONFIRM] Kopfknopf RR  - R-Level-Linien ein/aus
extern bool Frage_Kopf_OSMA= true;   // [CONFIRM] Knopf OsMA unten rechts - OsMA-Feld ein/aus
extern bool Frage_Modus    = true;   // [CONFIRM] vor dem Umschalten Hand/Automatik nachfragen?

extern bool Frage_Logisch   = true;  // [CONFIRM] Knopf "-> N" - zurueck auf die logische Stufe
extern bool Frage_ResetAlle = true;  // [CONFIRM] Knopf RESET ALL - alle Leitern und die Statistik
extern bool Frage_Leiter    = false; // [CONFIRM] Leiter-Knoepfe und Umschalter "Leiter 1/5" - eine andere Leiter anzeigen. Ab Werk aus: es wird nur die Anzeige gewechselt, gehandelt wird nichts
extern bool Frage_Minimieren= false; // [CONFIRM] Kopfknopf [-] - Panel ein- und ausklappen. Ab Werk aus, den Knopf drueckt man oft
extern bool Frage_Zuklappen = false; // [CONFIRM] Schalter an den Trennlinien - Block ein- und ausklappen. Ab Werk aus, die Schalter klickt man oft
extern bool   Frage_OrderArt = true;          // [CONFIRM] Knoepfe M / L / K - Order-Art umstellen, mit Erklaerung, was BUY und SELL danach tun
extern bool   Frage_BE       = true;          // [CONFIRM] Knoepfe L2BE und A2BE - SL auf Break-Even setzen
extern bool   Frage_TeilKnopf = true;         // [CONFIRM] Knoepfe L-TP50 und A-TP50 - Teilschluss von Hand
extern bool   Frage_SLFrei   = true;          // [CONFIRM] Knoepfe L-SL und L-TP - Linie freigeben oder wieder fixieren
extern bool   Hinweis_OrderArtAktiv = true;   // [CONFIRM] Knoepfe M / L / K - Hinweisfenster, wenn die gedrueckte Order-Art SCHON eingestellt ist, mit denselben Angaben wie beim Umstellen
extern string Text_Frage_M   = "";            // [CONFIRM] Eigener Text fuer die Rueckfrage bei M. Leer = der Text des EA. "|" macht einen Zeilenumbruch
extern string Text_Frage_L   = "";            // [CONFIRM] Eigener Text fuer die Rueckfrage bei L. Leer = der Text des EA. "|" macht einen Zeilenumbruch
extern string Text_Frage_K   = "";            // [CONFIRM] Eigener Text fuer die Rueckfrage bei K. Leer = der Text des EA. "|" macht einen Zeilenumbruch
extern bool   Frage_Ausrichten     = true;       // [CONFIRM] In den Rueckfragen die Werte je Absatz auf eine Linie setzen? Gemessen in der Schrift des Fensters
extern bool   Frage_SpalteGlobal   = true;       // [CONFIRM] Die Werte im GANZEN Fenster auf EINE Linie bringen? Bis V.44 wurde je Absatz ausgerichtet - kurze Beschriftungen wie "Defizit:" standen damit viel weiter links als lange wie "Zuletzt gespielt:". false = wieder je Absatz
extern int    Frage_SpalteExtra    = 3;          // [CONFIRM] Soviele Leerzeichen Luft zwischen der laengsten Beschriftung und der Wertespalte
extern string Frage_Schrift        = "Segoe UI"; // [CONFIRM] Schrift der Windows-Rueckfragen. Windows 10 und 11 nehmen Segoe UI
extern int    Frage_SchriftGroesse = 9;          // [CONFIRM] Groesse dieser Schrift in Punkt. Windows nimmt 9

extern string Note_OSP_Panel = "===== 120. OSMA-FENSTER IM UNTEREN CHARTBEREICH (Manager 272) =====";  // .
extern bool    OSP_Show            = false;    // [OSMA PANEL] Anzeige einschalten? Zeichnet den OsMA als eigenes Feld ueber die volle Chartbreite unten
extern int     OSP_Height          = 120;     // [OSMA PANEL] Hoehe des Feldes in Bildpunkten
extern bool    OSP_Ziehen          = true;    // [OSMA PANEL] Oberkante mit der Maus ziehen und das Feld so hoeher oder niedriger machen? Die Hoehe wird gespeichert
extern int     OSP_Hoehe_Schritt   = 20;      // [OSMA PANEL] Schrittweite der beiden Hoehen-Knoepfe in Bildpunkten
extern bool    OSP_Btn_Hoehe_Zeigen = true;   // [OSMA PANEL] Die beiden kleinen Knoepfe + und - neben dem OsMA-Schalter zeigen?
extern bool    OSP_VornBeiKlick    = true;    // [OSMA PANEL] Ein Klick ins Feld holt es vor das Dashboard
extern int     OSP_BottomOffset    = 0;       // [OSMA PANEL] Abstand vom unteren Chartrand in Bildpunkten
extern int     OSP_LeftMargin      = 0;       // [OSMA PANEL] Abstand vom linken Chartrand in Bildpunkten
extern int     OSP_RightMargin     = 0;       // [OSMA PANEL] Abstand vom rechten Chartrand in Bildpunkten (z.B. 60 laesst die Preisskala frei)
extern bool    OSP_InFront         = true;    // [OSMA PANEL] Feld VOR dem Dashboard zeichnen? false = es rutscht dahinter - MT4 kennt aber nur eine Ebene, es liegt dann auch hinter den Kerzen
extern bool    OSP_KeepClearOfDash = false;   // [OSMA PANEL] Statt dahinter: das Feld neben dem Dashboard aufhoeren lassen. Bleibt vor den Kerzen und ueberdeckt das Dashboard trotzdem nicht
extern int     OSP_DashClearGap    = 10;      // [OSMA PANEL] Nur bei OSP_KeepClearOfDash: Abstand zwischen Dashboard und Feld in Bildpunkten
extern int     OSP_Fast            = 12;      // [OSMA PANEL] schneller EMA (Standard 12)
extern int     OSP_Slow            = 26;      // [OSMA PANEL] langsamer EMA (Standard 26)
extern int     OSP_Signal          = 9;       // [OSMA PANEL] Signalperiode (Standard 9)
extern ENUM_MA_TF OSP_Timeframe    = MATF_CURRENT;     // [OSMA PANEL] Zeitrahmen des OsMA. 0 = derselbe wie der Chart
extern ENUM_APPLIED_PRICE OSP_Price = PRICE_CLOSE;     // [OSMA PANEL] Preisbasis
extern int     OSP_MaxBars         = 400;     // [OSMA PANEL] hoechstens so viele Kerzen zeichnen (begrenzt den Rechenaufwand)
extern bool    OSP_BarAutoWidth    = true;    // [OSMA PANEL] Balkenbreite automatisch an den Kerzenabstand anpassen - dann werden die Balken beim Hineinzoomen breiter
extern double  OSP_BarWidthFactor  = 0.7;     // [OSMA PANEL] Anteil des Kerzenabstands, den ein Balken ausfuellt (0.7 = 70 Prozent). Nur bei BarAutoWidth
extern int     OSP_BarWidth        = 3;       // [OSMA PANEL] feste Breite eines Balkens in Bildpunkten. Gilt nur, wenn BarAutoWidth AUS ist
extern int     OSP_Padding         = 10;      // [OSMA PANEL] Luft zwischen Balkenspitze und Feldrand in Bildpunkten
extern color   OSP_BgColor         = C'16,18,24';   // [OSMA PANEL] Hintergrundfarbe des Feldes
extern color   OSP_BorderColor     = clrDimGray;    // [OSMA PANEL] Rahmenfarbe
extern bool    OSP_ShowMidline     = true;       // [OSMA PANEL] Mittellinie (Nulllinie) ueberhaupt zeichnen?
extern color   OSP_MidlineColor    = clrGray;       // [OSMA PANEL] Farbe der Mittellinie (Nulllinie)
extern int     OSP_MidlineThickness = 1;         // [OSMA PANEL] Dicke der Mittellinie in Bildpunkten (1 bis 5)
extern ENUM_OSP_LINE OSP_MidlineStyle = OSPL_SOLID; // [OSMA PANEL] Linienart der Mittellinie: 0 = durchgezogen | 1 = gestrichelt | 2 = gepunktet
extern color   OSP_ColorAbove      = C'0,200,120';  // [OSMA PANEL] Balkenfarbe ueber der Mittellinie
extern color   OSP_ColorBelow      = C'220,60,80';  // [OSMA PANEL] Balkenfarbe unter der Mittellinie
extern bool    OSP_ColorByDirection= false;   // [OSMA PANEL] zusaetzlich nach Richtung faerben: steigende und fallende Balken unterschiedlich
extern color   OSP_ColorAboveWeak  = C'0,120,80';   // [OSMA PANEL] fallender Balken ueber der Mittellinie (nur bei ColorByDirection)
extern color   OSP_ColorBelowWeak  = C'140,40,55';  // [OSMA PANEL] steigender Balken unter der Mittellinie (nur bei ColorByDirection)
extern bool    OSP_ShowTitle       = true;    // [OSMA PANEL] Beschriftung oben links im Feld anzeigen (Name, Perioden, Zeitrahmen, aktueller Wert)
extern string  OSP_TitleName       = "OsMA";  // [OSMA PANEL] Name am Anfang der Kopfzeile
extern string  OSP_TitleSep        = " | ";   // [OSMA PANEL] Trennzeichen zwischen den vier Teilen der Kopfzeile
extern string  OSP_TitleWrapL      = "-";     // [OSMA PANEL] Zeichen VOR jedem Teil der Kopfzeile
extern string  OSP_TitleWrapR      = "-";     // [OSMA PANEL] Zeichen HINTER jedem Teil der Kopfzeile
extern string  OSP_ValueWrapL      = "";      // [OSMA PANEL] Zeichen VOR dem Zahlenwert. Leer lassen, sonst liest sich ein Strich wie ein Minuszeichen
extern string  OSP_ValueWrapR      = "";      // [OSMA PANEL] Zeichen HINTER dem Zahlenwert
extern bool    OSP_ValueShowSign   = true;    // [OSMA PANEL] Bei Werten ueber null ein + davorsetzen, damit die Zahl nie zweideutig aussieht
extern color   OSP_TitleColor      = clrSilver;     // [OSMA PANEL] Farbe der Beschriftung
extern int     OSP_TitleSize       = 8;       // [OSMA PANEL] Schriftgroesse der Beschriftung
extern int     OSP_TitleXOffset    = 6;       // [OSMA PANEL] Beschriftung waagerecht verschieben, gemessen vom linken Feldrand (Bildpunkte)
extern int     OSP_TitleYOffset    = 3;       // [OSMA PANEL] Beschriftung senkrecht verschieben, gemessen von der Oberkante des Feldes
extern bool    OSP_ShowScale       = true;    // [OSMA PANEL] Skalenwerte am rechten Rand anzeigen
extern int     OSP_ScaleDigits     = 5;       // [OSMA PANEL] Nachkommastellen der Skalenwerte
extern color   OSP_ScaleColor      = clrSilver;  // [OSMA PANEL] Farbe der oberen und unteren Skalenzahl
extern color   OSP_ScaleMidColor   = clrGray;    // [OSMA PANEL] Farbe der Zahl an der Mittellinie
extern int     OSP_ScaleSize       = 8;          // [OSMA PANEL] Schriftgroesse der Skalenzahlen
extern int     OSP_ScaleXOffset    = 70;         // [OSMA PANEL] Abstand der Skalenzahlen vom rechten Feldrand in Bildpunkten
extern string  OSP_ScaleMidText    = "0.0";      // [OSMA PANEL] Text an der Mittellinie
extern string  OSP_ScalePlus       = "+";        // [OSMA PANEL] Vorzeichen vor der oberen Skalenzahl
extern string  OSP_ScaleMinus      = "-";        // [OSMA PANEL] Vorzeichen vor der unteren Skalenzahl
extern bool    OSP_ShowGridLines   = false;      // [OSMA PANEL] Waagerechte Striche auf Hoehe der oberen und unteren Skalenzahl zeichnen? Ab Werk aus - dann sieht das Feld aus wie im IndikatorTrader-EA
extern color   OSP_GridColor       = C'50,54,64'; // [OSMA PANEL] Farbe dieser Striche
extern int     OSP_GridThickness   = 1;          // [OSMA PANEL] Dicke dieser Striche in Bildpunkten
extern ENUM_OSP_LINE OSP_GridStyle = OSPL_SOLID; // [OSMA PANEL] Linienart der beiden Gitterlinien: 0 = durchgezogen | 1 = gestrichelt | 2 = gepunktet
extern int     OSP_DashLength      = 6;          // [OSMA PANEL] Laenge eines Strichs bei gestrichelt, in Bildpunkten
extern int     OSP_DashGap         = 4;          // [OSMA PANEL] Luecke zwischen zwei Strichen bzw. Punkten, in Bildpunkten
extern bool    OSP_ShowSignalText  = true;    // [OSMA PANEL] unten im Feld anzeigen, was bei den Signalpfeilen gerade eingestellt ist
extern string  OSP_Text_Above      = "above the midline";  // [OSMA PANEL] Vierter Teil der Kopfzeile, wenn der OsMA ueber null steht
extern string  OSP_Text_Below      = "below the midline";  // [OSMA PANEL] Vierter Teil der Kopfzeile, wenn er darunter steht
extern string  OSP_Text_Paused     = "-managing paused-the power button is OFF-"; // [OSMA PANEL] Text unten im Feld, wenn der Power-Knopf aus ist
extern string  OSP_Text_SigPrefix  = "-Signals: ";  // [OSMA PANEL] Vorsatz vor dem Signalzustand unten im Feld
extern color   OSP_StatusColor     = clrSilver;  // [OSMA PANEL] Farbe der Zeile unten im Feld
extern int     OSP_StatusSize      = 8;          // [OSMA PANEL] Schriftgroesse der Zeile unten im Feld
extern int     OSP_StatusXOffset   = 6;          // [OSMA PANEL] Zeile unten waagerecht verschieben, gemessen vom linken Feldrand
extern int     OSP_StatusYOffset   = -16;        // [OSMA PANEL] Zeile unten senkrecht verschieben, gemessen von der UNTERkante des Feldes (negativ = nach oben)
extern bool    OSP_StatusUseOwnSep = false;      // [OSMA PANEL] Eigenes Trennzeichen fuer die Zeile unten verwenden, statt des Trennzeichens der Dashboard-Signalzeile? Ab Werk aus - die Zeile sieht dann aus wie im Dashboard
extern string  OSP_StatusSep       = "  ---  ";  // [OSMA PANEL] Dieses Trennzeichen steht dann zwischen den einzelnen Werten
extern int     OSP_RefreshSec      = 1;       // [OSMA PANEL] Mindestabstand zwischen zwei Auffrischungen in Sekunden
extern bool    OSP_GeoDebounce     = true;    // [OSMA PANEL] Beim Wechsel auf einen anderen Chart und zurueck meldet MT4 die Chartflaeche kurz zu klein. Dann wartet das Feld, statt zu springen
extern int     OSP_GeoSettleMs     = 350;     // [OSMA PANEL] so lange muss eine kleiner gewordene Chartflaeche unveraendert bleiben, bevor das Feld ihr glaubt (Millisekunden)
extern int     OSP_GeoTolerance    = 12;      // [OSMA PANEL] ab so vielen Bildpunkten Unterschied gilt eine kleiner gewordene Chartflaeche als verdaechtig

extern string Note_OSP_Button = "===== 121. OSMA-KNOPF (Manager 273) =====";  // .
extern bool    OSP_Btn_Show        = true;    // [OSMA BUTTON] Knopf zum Ein- und Ausblenden des OsMA-Feldes anzeigen
extern bool    OSP_Btn_AlignRight  = true;    // [OSMA BUTTON] Knopf rechts ausrichten? Links sitzt das Dashboard im Weg
extern int     OSP_Btn_X           = 8;       // [OSMA BUTTON] Abstand vom Chartrand in Bildpunkten
extern int     OSP_Btn_YOverPanel  = 4;       // [OSMA BUTTON] Abstand des Knopfes ueber der Oberkante des Feldes
extern int     OSP_Btn_Width       = 65;      // [OSMA BUTTON] Breite
extern int     OSP_Btn_Height      = 18;      // [OSMA BUTTON] Hoehe
extern int     OSP_Btn_FontSize    = 8;       // [OSMA BUTTON] Schriftgroesse
extern string  OSP_Btn_TextOn      = "OsMA ON";    // [OSMA BUTTON] Beschriftung wenn das Feld sichtbar ist
extern string  OSP_Btn_TextOff     = "OsMA OFF";   // [OSMA BUTTON] Beschriftung wenn das Feld ausgeblendet ist
extern color   OSP_Btn_ColorOn     = clrDarkGreen; // [OSMA BUTTON] Hintergrund im Zustand AN
extern color   OSP_Btn_ColorOff    = clrDarkRed;   // [OSMA BUTTON] Hintergrund im Zustand AUS
extern color   OSP_Btn_TextColor   = clrWhite;     // [OSMA BUTTON] Schriftfarbe (wird von Button_TextColor_Uniform uebergangen)

extern string Note_17 = "===== 122. STARTFENSTER (Manager 293) =====";  // .
extern bool   Popup_1_Zeigen = true;                   // [WINDOW 1] Versionsfenster beim Start zeigen? Erscheint als ERSTES
extern ENUM_POPUP_STYLE Popup_1_Stil = POPUP_MODAL;    // [WINDOW 1] Stil. 1 = blockierend, muss weggeklickt werden
extern bool   Popup_2_Zeigen = true;                   // [WINDOW 2] Uebersicht der EIGENEN Einstellungen zeigen? Erscheint als ZWEITES
extern ENUM_POPUP_STYLE Popup_2_Stil = POPUP_ALERT;    // [WINDOW 2] Stil. 2 = Alert, blockiert nicht
extern bool   Popup_3_Zeigen = true;                   // [WINDOW 3] Erklaerung der Modi zeigen? Erscheint als DRITTES
extern ENUM_POPUP_STYLE Popup_3_Stil = POPUP_ALERT;    // [WINDOW 3] Stil
extern bool   Popup_4_Zeigen = true;                   // [WINDOW 4] "Dashboard erklaert": was jede Zeile und jeder Knopf bedeutet. Erscheint als VIERTES
extern ENUM_POPUP_STYLE Popup_4_Stil = POPUP_ALERT;    // [WINDOW 4] Stil
extern bool   Popup_5_Zeigen = true;                   // [WINDOW 5] "So stellst du es ein": die wichtigsten Einstellungen je Arbeitsweise. Erscheint als FUENFTES
extern ENUM_POPUP_STYLE Popup_5_Stil = POPUP_ALERT;    // [WINDOW 5] Stil
extern bool   Popup_BeiTFWechsel = false;              // [WINDOW] Auch bei einem Wechsel der Zeiteinheit oder des Symbols erneut zeigen?
extern int    Popup_SperreMin    = 0;                  // [WINDOW] Innerhalb so vieler Minuten nicht erneut zeigen. 0 = jedes Mal
extern string Popup_Umbruch      = "|";                // [WINDOW] Zeichen im Text, das zu einem Zeilenumbruch wird

extern string Note_12b = "===== 123. EINHEITEN IM DASHBOARD (Manager 296) =====";  // .
extern bool   Zeige_Einheit    = true;   // [UNIT] Nachsatz hinter Betraegen und Prozentwerten anzeigen?
extern string Einheit_Geld     = "-$";   // [UNIT] Nachsatz hinter Geldbetraegen, z.B. -$ oder -EUR. Leer = Kontowaehrung des Kontos
extern string Einheit_Prozent  = "-%";   // [UNIT] Nachsatz hinter Prozentwerten
extern string Einheit_Pips     = "-P";   // [UNIT] Nachsatz hinter Pip-Werten
extern string Einheit_Faktor   = "-x";   // [UNIT] Nachsatz hinter dem Profit-Faktor. Er ist ein Verhaeltnis (Gewinne durch Verluste), kein Prozentwert. Leer = ohne Nachsatz
extern bool   Zeige_Vorzeichen = true;   // [UNIT] Bei ERGEBNISWERTEN ein "+" vor positive Zahlen setzen? Bestaende wie Balance, Equity oder Initial Capital bleiben immer ohne Vorzeichen

extern string Note_SPT = "===== 124. SPREAD (Manager 299) =====";  // .
extern bool   Dashboard_SpreadTag_Zeigen = true; // [SPREAD] Zeile "-Spread-Tag:" unter dem Spread zeigen: kleinster, groesster und durchschnittlicher Spread des Tages (Serverzeit), wie im Manager V.241. Beginnt um Mitternacht neu, ueberlebt einen Neustart

extern string Note_MKR = "===== 125. HANDELSPFEILE IM CHART (Manager 320) =====";  // .
extern bool   Handels_Pfeile   = true;       // [ARROWS] MT4 zeichnet beim Eroeffnen, beim Verschieben von SL/TP und beim Schliessen seine Pfeile und Striche. AUS = MT4 zeichnet gar nichts
extern ENUM_MARKER_MODUS Marker_Aufraeumen = MKA_ALLES; // [ARROWS] Was weggeraeumt wird, sobald die Position zu ist. Angefasst werden NUR Tickets mit den eigenen Magic Numbers auf diesem Symbol
extern int    Marker_PruefSek  = 3;          // [ARROWS] Wie oft nachgesehen wird, in Sekunden. Wie im Manager V.241
extern int    Marker_Standzeit = 0;          // [ARROWS] Pfeile verschwinden nach so vielen Sekunden, auch wenn die Position noch laeuft. 0 = erst wenn sie zu ist
extern bool   Marker_NurNeueste = true;      // [ARROWS] Solange die Position laeuft, nur den NEUESTEN SL- und den neuesten TP-Strich stehen lassen? Die alten verschwinden nach einer Verschiebung
extern bool   Marker_BeimEntfernen_Alle = false; // [ARROWS] Beim Entfernen des EA auch die Pfeile OFFENER Positionen wegraeumen? Beim Wechsel der Zeiteinheit nie
extern bool   Marker_Log       = false;      // [ARROWS] Ins Journal schreiben, wieviele Pfeile weggeraeumt wurden

extern string Note_RRLValues = "===== 126. R-LEVEL: STUFENWERTE (Manager 321) =====";  // .
extern bool    RRL_LevelsMaster    = true;                               // [R-LEVEL VALUES] Sammelschalter fuer ALLE Ziel-Stufen. false = keine einzige Stufe, Einstiegs- und Stopplinie bleiben
extern ENUM_RRL_LABEL RRL_LabelMode = RRLB_AUTO;                         // [R-LEVEL VALUES] Woher die Beschriftung kommt, wenn ein Stufenwert geaendert wurde
extern double  RRL_V_N20           = -2.0;                               // [R-LEVEL VALUES] Wert der Stufe, die ab Werk -2 R ist (Schalter RRL_L_N20 unter 27)
extern double  RRL_V_N15           = -1.5;                               // [R-LEVEL VALUES] Wert der Stufe, die ab Werk -1.5 R ist (Schalter RRL_L_N15 unter 27)
extern double  RRL_V_N10           = -1.0;                               // [R-LEVEL VALUES] Wert der Stufe, die ab Werk -1 R ist (Schalter RRL_L_N10 unter 27)
extern double  RRL_V_MID           = -0.5;                               // [R-LEVEL VALUES] Wert der Stufe, die ab Werk -0.5 R ist, im Chart SL/2 (Schalter RRL_L_MID unter 27)
extern double  RRL_V_05            = 0.5;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 0.5 R ist (Schalter RRL_L_05 unter 27)
extern double  RRL_V_10            = 1.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 1 R ist (Schalter RRL_L_10 unter 27)
extern double  RRL_V_15            = 1.5;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 1.5 R ist (Schalter RRL_L_15 unter 27)
extern double  RRL_V_20            = 2.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 2 R ist (Schalter RRL_L_20 unter 27)
extern double  RRL_V_25            = 2.5;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 2.5 R ist (Schalter RRL_L_25 unter 27)
extern double  RRL_V_30            = 3.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 3 R ist (Schalter RRL_L_30 unter 27)
extern double  RRL_V_40            = 4.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 4 R ist (Schalter RRL_L_40 unter 27)
extern double  RRL_V_50            = 5.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 5 R ist (Schalter RRL_L_50 unter 27)
extern double  RRL_V_60            = 6.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 6 R ist (Schalter RRL_L_60 unter 27)
extern double  RRL_V_70            = 7.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 7 R ist (Schalter RRL_L_70 unter 27)
extern double  RRL_V_80            = 8.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 8 R ist (Schalter RRL_L_80 unter 27)
extern double  RRL_V_90            = 9.0;                                // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 9 R ist (Schalter RRL_L_90 unter 27)
extern double  RRL_V_100           = 10.0;                               // [R-LEVEL VALUES] Wert der Stufe, die ab Werk 10 R ist (Schalter RRL_L_100 unter 27)

extern string Note_LFresh = "===== 127. KURSMARKEN FRISCH HALTEN (Manager 326) =====";  // .
extern bool    LFresh_Active       = true;                               // [PRICE LEVELS FRESH] Vor dem Zeichnen pruefen, ob Tages-, Wochen- und Monatsreihe aktuell sind? false = wie bis V.214
extern int     LFresh_CheckSec     = 3;                                  // [PRICE LEVELS FRESH] Wie oft geprueft wird, in Sekunden. Dazwischen gilt der gemerkte Wert
extern bool    LFresh_Day          = true;                               // [PRICE LEVELS FRESH] Die Marken aus der Tagesreihe pruefen?
extern bool    LFresh_Week         = true;                               // [PRICE LEVELS FRESH] Die Marken aus der Wochenreihe pruefen? Wirkt vor allem Montagfrueh
extern bool    LFresh_Month        = true;                               // [PRICE LEVELS FRESH] Die Marken aus der Monatsreihe pruefen? Wirkt vor allem am Monatsersten
extern ENUM_TIMEFRAMES LFresh_RebuildTF = PERIOD_M5;                     // [PRICE LEVELS FRESH] Aus diesem Timeframe wird der laufende TAG zusammengerechnet
extern ENUM_TIMEFRAMES LFresh_RebuildTF_Big = PERIOD_H1;                 // [PRICE LEVELS FRESH] Aus diesem Timeframe werden laufende WOCHE und laufender MONAT zusammengerechnet. Groesser = weniger Rechenarbeit
extern bool    LFresh_UseBid       = true;                               // [PRICE LEVELS FRESH] Den laufenden Kurs in die Hoch- und Tief-Marken der laufenden Periode einrechnen?
extern bool    LFresh_WidenOnly    = true;                               // [PRICE LEVELS FRESH] Hoch- und Tief-Marken nur nach aussen verschieben, nie nach innen
extern bool    LFresh_Log          = false;                              // [PRICE LEVELS FRESH] Ins Journal schreiben, wann eine Reihe hinterherhing

extern string Note_DashTip = "===== 128. TOOLTIPS (Manager 328) =====";  // .
extern bool    DashTip_Hide        = false;                              // [TOOLTIP] Den gelben Kasten mit dem Objektnamen beim Ueberfahren der Dashboard-Texte unterdruecken? false = wie bis V.214

extern string Note_12j = "===== 129. UHRZEIT GEGEN PC-UHR (Manager 333) =====";  // .
extern bool   ClockDiff_Show         = true;  // [CLOCK] Hinter der Uhrzeit anzeigen, wie weit die Brokerzeit von der PC-Uhr abweicht? Wie im Manager V.241: Chart 22:18, PC 21:18 gibt 22:18-{-PC+1H-}-
extern string ClockDiff_Open         = "-{-"; // [CLOCK] Zeichen VOR der Angabe
extern string ClockDiff_Label        = "PC";  // [CLOCK] Wogegen gemessen wird
extern string ClockDiff_HourChar     = "H";   // [CLOCK] Zeichen fuer Stunde. Angehaengte Minuten kommen zweistellig dahinter
extern string ClockDiff_Close        = "-}-"; // [CLOCK] Zeichen NACH der Angabe
extern int    ClockDiff_MinMinutes   = 0;     // [CLOCK] Erst ab dieser Abweichung in Minuten anzeigen. 0 = immer, auch +0H
extern bool   ClockDiff_HideWhenZero = false; // [CLOCK] Die Angabe ganz weglassen, solange beide Uhren gleich gehen?

extern string Note_15 = "===== 130. PROTOKOLL =====";  // .
extern bool Log_An       = true;   // [LOG] ins Journal schreiben?
extern bool Log_Datei    = true;   // [LOG] zusaetzlich in eine CSV-Datei?
extern bool Log_Detail   = false;  // [LOG] ausfuehrlich (jede Pruefung)?
extern bool Report_Monat = true;   // [LOG] Monatsbericht beim Beenden ausgeben?

extern string Note_16 = "===== 131. STATISTIK =====";  // .
extern ENUM_DD_BEZUG DD_Bezug = DDB_LEITER;  // [STATISTICS] Worauf sich MAX DD bezieht. 1 = nur die eigene Leiter, Prozent dann vom LEITERKAPITAL (empfohlen) | 2 = das ganze Konto, Prozent vom Kontostand
extern bool Warnung_Sitzung = true;          // [STATISTICS] Melden, wenn die letzte Sitzung nicht sauber beendet wurde (Absturz, Stromausfall)?

//==================================================================
//  KONSTANTEN UND GLOBALE ZUSTAENDE
//==================================================================
#define WW_MAX_STUFEN   20
#define WW_MAX_SLOTS    10
#define WW_PRE          "WW_"      // Namensraum aller Chart-Objekte
#define WW_MAX_HIST     512        // Ringpuffer fuer die Trade-Historie
#define WW_VERSION      "V.52"
#define WW_DATUM        "20.12.2026"
//--- Nur die Ziffern, fuer das enge Kommentarfeld: "18" statt "V.18".
#define WW_VNR          "52"
#define WW_TITEL        "-WEALTH-WARRIORS-EA-V.52-"
//--- Nummer des Zustandsformats. Steigt, sobald Felder dazukommen.
//--- Passt die gespeicherte Nummer nicht, wird die Statistik sauber neu
//--- begonnen statt halb geerbt - sonst stehen Geldwerte aus einer
//--- aelteren Fassung neben Zaehlern, die bei Null anfangen.
#define WW_STATEVER     29

//--- V.42: Breite des Panels. Mit Dashboard_BreiteAuto waechst sie ueber
//--- Dashboard_Breite hinaus, sobald eine Zeile sonst ueber den Rahmen liefe.
//--- Schmaler als Dashboard_Breite wird das Panel nie.
int g_breiteAuto = 0;
int PanelBreite()
  {
   if(Dashboard_BreiteAuto && g_breiteAuto > Dashboard_Breite) return g_breiteAuto;
   return Dashboard_Breite;
  }

//--- STAND EINER LEITER.
//---
//--- Bis V.28 gab es genau eine Leiter, ihr Stand lag in globalen
//--- Variablen. Statt diese nun ueberall zu Feldern umzubauen - rund
//--- dreissig Stueck, quer durch Leiter-Maschine, Waechter und
//--- Dashboard - wird der Stand EIN- UND AUSGELAGERT. Die gesamte
//--- bestehende Logik bleibt damit Zeile fuer Zeile unveraendert; sie
//--- arbeitet immer auf "der" Leiter, und davor wird der richtige
//--- Slot hineingeladen.
//---
//--- Nicht hier drin stehen die KONTOWEITEN Groessen: Gesamt, Tag,
//--- Statistik, Rueckgang, Sitzung. Die gelten fuer alle Slots
//--- zusammen.
struct WWSlotStand
  {
   int      aktStufe;
   int      letzteStufe;
   int      durchgang;
   int      durchgAbg;
   int      verlusteSerie;
   int      zyklusTrades;
   int      logischeStufe;
   double   defizit;
   double   zyklusPL;
   bool     zyklusHatteVerlust;
   int      letztTicket;
   int      letztTyp;
   double   letztLots;
   double   letztSoll;
   double   letztIst;
   double   letztKurs;   // V.46: Schlusskurs, fuer den Mindestabstand in Pips
   bool     letztGewonnen;
   int      freilaeufer;
   int      warteTyp;
   int      warteArt;
   datetime warteKerze;
   datetime warteSeit;
   int      letzteRichtung;
   datetime autoAbKerze;
   int      pvBuy;
   int      pvSell;
   int      pvWunsch;
   double   pvHoch;
   double   pvTief;
   datetime pvKerze;
   int      dbHoch;
   int      dbTief;
   bool     warOben;
   bool     warUnten;
   bool     dbLetzteOben;
   double   dbNiveauH;
   double   dbNiveauT;
   datetime dbKerze;
   //--- Seit V.30. Die Ticketliste gehoert zur Leiter: bis V.29 blieb
   //--- sie beim Umschalten die des VORIGEN Slots, und eine freie
   //--- Leiter wurde mit "es laeuft bereits eine Leiter-Position"
   //--- abgelehnt.
   int      offeneTickets[64];
   int      offeneAnz;
   int      letztStufeZu;
   datetime zyklusStart;
   int      bekannt[64];
   int      bekanntAnz;
   double   letzterVerlust;
   double   zyklusLetzt;
   double   zyklenSumme;
   int      vorherStufe;
   int      vorherWie;
   double   kapLeiter;
   int      limitTk;
   datetime limitSeit;
  };

//--- Ein abgeschlossener Trade, wie ihn die Statistik braucht.
struct WWTrade
  {
   int      ticket;
   int      stufe;
   int      durchgang;
   int      typ;           // OP_BUY / OP_SELL
   double   lots;
   double   sollRisiko;    // was die Stufe riskieren sollte
   double   istErgebnis;   // was wirklich herauskam (inkl. Kosten)
   datetime zeitAuf;
   datetime zeitZu;
  };

WWTrade  g_hist[WW_MAX_HIST];
int      g_histAnz   = 0;      // belegte Plaetze im Ringpuffer
int      g_histKopf  = 0;      // naechster Schreibplatz

//--- Leiter
double g_leiterDrift = 0.0;     // groesste Abweichung durch die Rundung in %
double g_stufe[WW_MAX_STUFEN];  // Betraege der Stufen (1-basiert ueber Index-1)
int    g_stufenN     = 10;      // wirksame Stufenzahl
double g_faktor      = 1.5;     // (R+1)/R
//--- V.43: gerade gueltiger SL-Abstand in Kurspunkten. Wird beim Verwalten
//--- und beim Zeichnen gesetzt; die Leiter braucht ihn fuer Kapital_MaxAuto,
//--- darf aber das Markt-Modul nicht kennen (es entsteht erst spaeter).
double g_slDist      = 0.0;
//--- V.43: der Teilschluss-Knopf hat gerade gedeckt - der Rest darf zum
//--- Freilaeufer werden, auch wenn es im Durchgang keinen Verlust gab.
bool   g_teilKnopfDeckung = false;
//--- V.44: Je Leiter: ist der SL bzw. der TP gerade von Hand freigegeben?
//--- Solange frei, holt der SL/TP-Schutz nichts zurueck und "SL folgt ATR"
//--- laesst die Leiter in Ruhe. Beim Fixieren wird der Stand uebernommen.
bool   g_slFrei[WW_MAX_SLOTS];
bool   g_tpFrei[WW_MAX_SLOTS];
double g_rWert       = 2.0;     // R aus dem Dropdown

//--- Laufender Zustand
int    g_aktStufe    = 1;       // aktive Stufe
int    g_letzteStufe = 0;       // zuletzt gehandelte Stufe
int    g_letztStufeZu = 0;      // Stufe des zuletzt GESCHLOSSENEN Trades
datetime g_zyklusStart = 0;     // seit wann der laufende Durchgang laeuft
double g_letzterVerlust = 0.0;  // Betrag des letzten Einzelverlusts (PlusStop_Regel 3)
double g_zyklusLetzt  = 0.0;    // Ergebnis des zuletzt BEENDETEN Durchgangs
double g_zyklenSumme  = 0.0;    // Summe aller beendeten Durchgaenge
int    g_vorherStufe  = 0;      // aktive Stufe VOR der letzten Handaenderung
int    g_vorherWie    = 0;      // 0 keine | 1 Stufenknopf | 2 Knopf -> N | 3 RESET
double g_kapLeiter    = 0.0;    // eingefrorenes Kapital dieser Leiter (Kontostand), 0 = frei
double g_kapGebaut    = -1.0;   // Kapital, mit dem die Stufen zuletzt gerechnet wurden
double g_letztBuchung = 0.0;    // Summe der zuletzt verbuchten Schliessungen
int      g_limitTk   = 0;       // Ticket des Limit-Auftrags dieser Leiter, 0 = keiner
datetime g_limitSeit = 0;       // seit wann er liegt
int    g_tagDurchgaenge = 0;    // heute beendete Durchgaenge, ueber alle Leitern
int    g_durchgang   = 1;       // laufender Durchgang
int    g_durchgAbg   = 0;       // abgeschlossene Durchgaenge
double g_defizit     = 0.0;     // offener Verlust des Durchgangs (positiv = Schuld)
double g_zyklusPL    = 0.0;     // realisiertes Ergebnis im laufenden Durchgang
double g_gesamtPL    = 0.0;     // realisiertes Ergebnis seit Start
double g_tagPL       = 0.0;     // realisiertes Ergebnis heute
double g_tagStartBal = 0.0;     // V.47: Kontostand zu Beginn des Handelstages
int    g_verlusteSerie = 0;     // Verluste in Folge
bool   g_pause       = false;   // EA angehalten?
string g_pauseGrund  = "";
bool   g_zyklusHatteVerlust = false; // gab es in diesem Durchgang einen Verlust?
                                     // Nur dann ist "Defizit gedeckt" ein Ereignis
int    g_freilaeufer = 0;            // offene Positionen ausserhalb der Leiter
int    g_zyklusTrades = 0;           // abgeschlossene Stufen im laufenden Durchgang
int    g_logischeStufe = 1;          // was die Leiter-Logik vorschlaegt
bool   g_letztGewonnen = false;      // Ergebnis der zuletzt geschlossenen Stufe
bool   g_minimiert  = false;         // Panel eingeklappt?
bool   g_emaAn      = true;          // EMA-Linie sichtbar?
bool   g_vwapAn     = true;          // VWAP-Linie sichtbar?
bool   g_skalaFix   = false;         // Kursskala festgehalten?
bool   g_handelAn   = true;          // Kopfknopf ON

//--- Letzter Trade (fuer die Soll/Ist-Anzeige)
int    g_letztTicket = 0;
int    g_letztTyp    = -1;      // OP_BUY / OP_SELL des zuletzt GESCHLOSSENEN Trades
double g_letztLots   = 0.0;
double g_letztSoll   = 0.0;
double g_letztIst    = 0.0;
double g_letztKurs   = 0.0;    // V.46: Schlusskurs des zuletzt geschlossenen Trades

//--- Statistik
int    g_anzTrades = 0, g_anzWins = 0, g_anzLoss = 0;
double g_summeGewinn = 0.0, g_summeVerlust = 0.0;
double g_peakEquity  = 0.0, g_maxDD = 0.0, g_maxDDPct = 0.0;
//--- Zeiten und Zaehler. g_eaStart ueberlebt den Neustart, g_sitzStart
//--- gilt nur fuer die laufende Sitzung.
datetime g_eaStart    = 0;
datetime g_sitzStart  = 0;
double   g_sitzPL     = 0.0;   // realisiert seit dem Start dieser Sitzung
double   g_gesamtBeiStart = 0.0;
int      g_sitzLeitern = 0;    // in dieser Sitzung fertige Durchgaenge
int      g_leiternBeiStart = 0;
bool     g_sitzSauber = true;  // war die VORIGE Sitzung sauber beendet?

//--- Vorgemerkter Einstieg, wenn nur der Spread im Weg war.
//--- Ueberlebt den Neustart bewusst NICHT: eine Order, die vor Stunden
//--- gewollt war, soll nicht ungefragt beim Hochfahren losgehen.
int      g_warteTyp  = -1;     // OP_BUY / OP_SELL / -1 = nichts vorgemerkt
datetime g_warteSeit = 0;
//--- WARUM gewartet wird: 0 = der Spread ist zu hoch, 1 = es soll erst
//--- die naechste Kerze aufmachen. g_warteKerze haelt die Kerze, die
//--- beim Knopfdruck lief - wechselt sie, wird eroeffnet.
int      g_warteArt   = 0;
datetime g_warteKerze = 0;
//--- Womit BUY und SELL gerade eroeffnen. Wird mitgespeichert.
int      g_orderArt   = OA_MARKT;
//--- Timer wie im Manager V.241.
bool     g_timerOK       = false;
int      g_timerVersuche = 0;
bool     g_timerMs       = false;
//--- Letzter Aufraeum-Lauf der Handelspfeile, in Millisekunden der PC-Uhr.
//--- NICHT TimeCurrent: die Serverzeit steht, solange keine Ticks kommen.
uint     g_markerMs      = 0;
//--- Letzter Verwaltungslauf im Timer, ebenfalls nach der PC-Uhr.
uint     g_verwMs        = 0;
//--- VWAP-Signale: zuletzt gerechnete Kerze, erster Lauf (ohne Alarm), gezeichnet?
datetime g_vwsBar        = 0;
bool     g_vwsErster     = true;
bool     g_vwsDa         = false;

//--- Automatik-Einstieg.
int      g_letzteRichtung = OP_BUY;  // fuer den Wechselmodus
datetime g_autoAbKerze    = 0;       // ab dieser Kerze wird wieder gezaehlt

//--- Einstieg ueber Stop-Orders am Pivot. Die Zustaende stehen HIER
//--- oben und nicht beim Pivot-Modul: PruefeAutomatik() setzt
//--- g_pvWunsch und ist frueher deklariert - MQL4 kennt keine
//--- Vorwaertsverweise auf Variablen.
int      g_pvBuy    = 0;     // Ticket des BUYSTOP
int      g_pvSell   = 0;     // Ticket des SELLSTOP
int      g_pvWunsch = -1;    // -1 = nichts | OP_BUY | OP_SELL | 2 = beide
double   g_pvHoch   = 0.0;
double   g_pvTief   = 0.0;
datetime g_pvKerze  = 0;     // Kerze, in der zuletzt aufgegeben wurde
//--- Durchbruchszaehler je Seite. Sie werden zurueckgesetzt, sobald
//--- sich das Pivot-Niveau selbst aendert - sonst zaehlten sie
//--- Durchbrueche eines laengst ueberholten Niveaus mit.
int      g_dbHoch   = 0;     // wie oft das Pivot-Hoch durchbrochen wurde
int      g_dbTief   = 0;
bool     g_warOben  = false; // Zustand der letzten Pruefung
bool     g_warUnten = false;
bool     g_dbLetzteOben = true;  // welche Seite zuletzt durchbrochen wurde
double   g_dbNiveauH = 0.0;  // Niveau, auf das sich die Zaehler beziehen
double   g_dbNiveauT = 0.0;
datetime g_dbKerze  = 0;     // zuletzt geprueft auf dieser Kerze

//--- Zugeklappte Bloecke. 0 bis 10, siehe die Eingaben in Abschnitt 115.
//--- 9 = unterer Bereich (Statuszeile und Aktionsknoepfe), 10 = ACTIVE LADDERS.
#define WW_BLOECKE 12
bool g_zuBlock[WW_BLOECKE];

//--- Offene Tickets der GELADENEN Leiter. Steht hier oben, weil die
//--- Slot-Funktionen darunter sie mit ein- und auslagern.
int      g_offeneTickets[64];
int      g_offeneAnz    = 0;

//--- Merkliste der zuletzt gesehenen offenen Tickets, ebenfalls JE
//--- LEITER. Bis V.29 stand sie global beim Waechter: in der Slot-
//--- Schleife hielt sie beim Pruefen von Leiter s die Tickets der
//--- VORIGEN Leiter. Schliessungen wurden dadurch nie verbucht.
int      g_bekannt[64];
int      g_bekanntAnz   = 0;

//--- Die Leitern. g_slotAkt sagt, welcher Stand gerade in den globalen
//--- Variablen liegt; g_magicAkt ist seine Magic Number.
WWSlotStand g_slot[WW_MAX_SLOTS];
int g_slotAkt     = 0;   // geladener Slot
int g_slotAnzeige = 0;   // welcher im Dashboard gezeigt wird
int g_magicAkt    = 0;   // Magic des geladenen Slots

//--- Wieviele Slots wirklich laufen.
int SlotsAktiv()
  {
   int n = Slots_Anzahl;
   if(n < 1) n = 1;
   if(n > WW_MAX_SLOTS) n = WW_MAX_SLOTS;
   return n;
  }

//--- Magic eines Slots. Slot 0 behaelt die eingestellte Magic, damit
//--- ein bestehender Chart mit einem Slot unveraendert weiterlaeuft.
int SlotMagic(int i) { return Magic + i; }

//--- Richtungssperre eines Slots.
//--- Eigene Einstellungen einer Leiter, 0 = gemeinsam.
int LeiterRichtungRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_Richtung;
      case 1: return (int)Leiter2_Richtung;
      case 2: return (int)Leiter3_Richtung;
      case 3: return (int)Leiter4_Richtung;
      case 4: return (int)Leiter5_Richtung;
      case 5: return (int)Leiter6_Richtung;
      case 6: return (int)Leiter7_Richtung;
      case 7: return (int)Leiter8_Richtung;
      case 8: return (int)Leiter9_Richtung;
      case 9: return (int)Leiter10_Richtung;
     }
   return 0;
  }
int LeiterEinstiegRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_Einstieg;
      case 1: return (int)Leiter2_Einstieg;
      case 2: return (int)Leiter3_Einstieg;
      case 3: return (int)Leiter4_Einstieg;
      case 4: return (int)Leiter5_Einstieg;
      case 5: return (int)Leiter6_Einstieg;
      case 6: return (int)Leiter7_Einstieg;
      case 7: return (int)Leiter8_Einstieg;
      case 8: return (int)Leiter9_Einstieg;
      case 9: return (int)Leiter10_Einstieg;
     }
   return 0;
  }

//--- V.46: Eigene Werte einer Leiter fuer Pause, Umkehr und Ausloesung.
int LeiterWarteKerzenRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_WarteKerzen;
      case 1: return (int)Leiter2_WarteKerzen;
      case 2: return (int)Leiter3_WarteKerzen;
      case 3: return (int)Leiter4_WarteKerzen;
      case 4: return (int)Leiter5_WarteKerzen;
      case 5: return (int)Leiter6_WarteKerzen;
      case 6: return (int)Leiter7_WarteKerzen;
      case 7: return (int)Leiter8_WarteKerzen;
      case 8: return (int)Leiter9_WarteKerzen;
      case 9: return (int)Leiter10_WarteKerzen;
     }
   return 0;
  }
double LeiterMinPipsRoh(int i)
  {
   switch(i)
     {
      case 0: return (double)Leiter1_MinPips;
      case 1: return (double)Leiter2_MinPips;
      case 2: return (double)Leiter3_MinPips;
      case 3: return (double)Leiter4_MinPips;
      case 4: return (double)Leiter5_MinPips;
      case 5: return (double)Leiter6_MinPips;
      case 6: return (double)Leiter7_MinPips;
      case 7: return (double)Leiter8_MinPips;
      case 8: return (double)Leiter9_MinPips;
      case 9: return (double)Leiter10_MinPips;
     }
   return 0;
  }
int LeiterAbstandModusRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_AbstandModus;
      case 1: return (int)Leiter2_AbstandModus;
      case 2: return (int)Leiter3_AbstandModus;
      case 3: return (int)Leiter4_AbstandModus;
      case 4: return (int)Leiter5_AbstandModus;
      case 5: return (int)Leiter6_AbstandModus;
      case 6: return (int)Leiter7_AbstandModus;
      case 7: return (int)Leiter8_AbstandModus;
      case 8: return (int)Leiter9_AbstandModus;
      case 9: return (int)Leiter10_AbstandModus;
     }
   return 0;
  }
int LeiterUmkehrRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_Umkehr;
      case 1: return (int)Leiter2_Umkehr;
      case 2: return (int)Leiter3_Umkehr;
      case 3: return (int)Leiter4_Umkehr;
      case 4: return (int)Leiter5_Umkehr;
      case 5: return (int)Leiter6_Umkehr;
      case 6: return (int)Leiter7_Umkehr;
      case 7: return (int)Leiter8_Umkehr;
      case 8: return (int)Leiter9_Umkehr;
      case 9: return (int)Leiter10_Umkehr;
     }
   return 0;
  }
int LeiterAusloesungRoh(int i)
  {
   switch(i)
     {
      case 0: return (int)Leiter1_Ausloesung;
      case 1: return (int)Leiter2_Ausloesung;
      case 2: return (int)Leiter3_Ausloesung;
      case 3: return (int)Leiter4_Ausloesung;
      case 4: return (int)Leiter5_Ausloesung;
      case 5: return (int)Leiter6_Ausloesung;
      case 6: return (int)Leiter7_Ausloesung;
      case 7: return (int)Leiter8_Ausloesung;
      case 8: return (int)Leiter9_Ausloesung;
      case 9: return (int)Leiter10_Ausloesung;
     }
   return 0;
  }

//--- V.46: WIRKSAME Werte - die eigene Einstellung, sonst die gemeinsame.
int    EffWarteKerzen(int i) { int k = LeiterWarteKerzenRoh(i); return (k > 0   ? k : Auto_WarteKerzen); }
double EffMinPips(int i)     { double p = LeiterMinPipsRoh(i);  return (p > 0.0 ? p : Auto_MinPips); }
int    EffAbstandModus(int i){ int m = LeiterAbstandModusRoh(i);return (m > 0   ? m : (int)Auto_AbstandModus); }
int    EffUmkehr(int i)      { int u = LeiterUmkehrRoh(i);      return (u > 0   ? u : (int)Pivot_Umkehr); }
int    EffAusloesung(int i)  { int a = LeiterAusloesungRoh(i);  return (a > 0   ? a : (int)Pivot_Ausloesung); }

//--- WIRKSAME Richtung einer Leiter (1..11): ihre eigene, sonst die
//--- gemeinsame. Danach richtet sich die Automatik.
int EffRichtung(int i)
  {
   int r = LeiterRichtungRoh(i);
   return (r > 0 ? r : (int)Auto_Richtung);
  }

//--- WIRKSAME Einstiegsart einer Leiter (1..3).
int EffEinstieg(int i)
  {
   int e = LeiterEinstiegRoh(i);
   return (e > 0 ? e : (int)Einstieg_Art);
  }

//--- Knopfsperre einer Leiter.
//--- ACHTUNG: gesperrt wird NUR ueber die EIGENE Einstellung der Leiter.
//--- Auto_Richtung steht ab Werk auf "nur Long" - wuerde die geerbte
//--- Einstellung sperren, waere der SELL-Knopf auf ALLEN Leitern zu.
int SlotRichtung(int i)
  {
   int r = LeiterRichtungRoh(i);
   if(r == (int)LR_LONG)  return (int)SR_LONG;
   if(r == (int)LR_SHORT) return (int)SR_SHORT;
   return (int)SR_BEIDE;
  }

//--- Darf dieser Slot in diese Richtung?
bool SlotDarf(int i, int typ)
  {
   int r = SlotRichtung(i);
   if(r == (int)SR_LONG)  return (typ == OP_BUY);
   if(r == (int)SR_SHORT) return (typ == OP_SELL);
   return true;
  }

//--- Den Stand der Leiter aus den globalen Variablen wegsichern.
void SlotSichern(int i)
  {
   if(i < 0 || i >= WW_MAX_SLOTS) return;
   g_slot[i].aktStufe      = g_aktStufe;
   g_slot[i].letzteStufe   = g_letzteStufe;
   g_slot[i].durchgang     = g_durchgang;
   g_slot[i].durchgAbg     = g_durchgAbg;
   g_slot[i].verlusteSerie = g_verlusteSerie;
   g_slot[i].zyklusTrades  = g_zyklusTrades;
   g_slot[i].logischeStufe = g_logischeStufe;
   g_slot[i].defizit       = g_defizit;
   g_slot[i].zyklusPL      = g_zyklusPL;
   g_slot[i].zyklusHatteVerlust = g_zyklusHatteVerlust;
   g_slot[i].letztTicket   = g_letztTicket;
   g_slot[i].letztTyp      = g_letztTyp;
   g_slot[i].letztLots     = g_letztLots;
   g_slot[i].letztSoll     = g_letztSoll;
   g_slot[i].letztIst      = g_letztIst;
   g_slot[i].letztKurs     = g_letztKurs;
   g_slot[i].letztGewonnen = g_letztGewonnen;
   g_slot[i].freilaeufer   = g_freilaeufer;
   g_slot[i].warteTyp      = g_warteTyp;
   g_slot[i].warteSeit     = g_warteSeit;
   g_slot[i].warteArt      = g_warteArt;
   g_slot[i].warteKerze    = g_warteKerze;
   g_slot[i].letzteRichtung= g_letzteRichtung;
   g_slot[i].autoAbKerze   = g_autoAbKerze;
   g_slot[i].pvBuy         = g_pvBuy;
   g_slot[i].pvSell        = g_pvSell;
   g_slot[i].pvWunsch      = g_pvWunsch;
   g_slot[i].pvHoch        = g_pvHoch;
   g_slot[i].pvTief        = g_pvTief;
   g_slot[i].pvKerze       = g_pvKerze;
   g_slot[i].dbHoch        = g_dbHoch;
   g_slot[i].dbTief        = g_dbTief;
   g_slot[i].warOben       = g_warOben;
   g_slot[i].warUnten      = g_warUnten;
   g_slot[i].dbLetzteOben  = g_dbLetzteOben;
   g_slot[i].dbNiveauH     = g_dbNiveauH;
   g_slot[i].dbNiveauT     = g_dbNiveauT;
   g_slot[i].dbKerze       = g_dbKerze;
   for(int k = 0; k < 64; k++) g_slot[i].offeneTickets[k] = g_offeneTickets[k];
   g_slot[i].offeneAnz     = g_offeneAnz;
   g_slot[i].letztStufeZu  = g_letztStufeZu;
   g_slot[i].zyklusStart   = g_zyklusStart;
   for(int kb = 0; kb < 64; kb++) g_slot[i].bekannt[kb] = g_bekannt[kb];
   g_slot[i].bekanntAnz     = g_bekanntAnz;
   g_slot[i].letzterVerlust = g_letzterVerlust;
   g_slot[i].zyklusLetzt    = g_zyklusLetzt;
   g_slot[i].zyklenSumme    = g_zyklenSumme;
   g_slot[i].vorherStufe    = g_vorherStufe;
   g_slot[i].vorherWie      = g_vorherWie;
   g_slot[i].kapLeiter      = g_kapLeiter;
   g_slot[i].limitTk        = g_limitTk;
   g_slot[i].limitSeit      = g_limitSeit;
  }

//--- Und wieder hineinholen.
void SlotLaden(int i)
  {
   if(i < 0 || i >= WW_MAX_SLOTS) return;
   g_slotAkt  = i;
   g_magicAkt = SlotMagic(i);
   g_aktStufe      = g_slot[i].aktStufe;
   g_letzteStufe   = g_slot[i].letzteStufe;
   g_durchgang     = g_slot[i].durchgang;
   g_durchgAbg     = g_slot[i].durchgAbg;
   g_verlusteSerie = g_slot[i].verlusteSerie;
   g_zyklusTrades  = g_slot[i].zyklusTrades;
   g_logischeStufe = g_slot[i].logischeStufe;
   g_defizit       = g_slot[i].defizit;
   g_zyklusPL      = g_slot[i].zyklusPL;
   g_zyklusHatteVerlust = g_slot[i].zyklusHatteVerlust;
   g_letztTicket   = g_slot[i].letztTicket;
   g_letztTyp      = g_slot[i].letztTyp;
   g_letztLots     = g_slot[i].letztLots;
   g_letztSoll     = g_slot[i].letztSoll;
   g_letztIst      = g_slot[i].letztIst;
   g_letztKurs     = g_slot[i].letztKurs;
   g_letztGewonnen = g_slot[i].letztGewonnen;
   g_freilaeufer   = g_slot[i].freilaeufer;
   g_warteTyp      = g_slot[i].warteTyp;
   g_warteSeit     = g_slot[i].warteSeit;
   g_warteArt      = g_slot[i].warteArt;
   g_warteKerze    = g_slot[i].warteKerze;
   g_letzteRichtung= g_slot[i].letzteRichtung;
   g_autoAbKerze   = g_slot[i].autoAbKerze;
   g_pvBuy         = g_slot[i].pvBuy;
   g_pvSell        = g_slot[i].pvSell;
   g_pvWunsch      = g_slot[i].pvWunsch;
   g_pvHoch        = g_slot[i].pvHoch;
   g_pvTief        = g_slot[i].pvTief;
   g_pvKerze       = g_slot[i].pvKerze;
   g_dbHoch        = g_slot[i].dbHoch;
   g_dbTief        = g_slot[i].dbTief;
   g_warOben       = g_slot[i].warOben;
   g_warUnten      = g_slot[i].warUnten;
   g_dbLetzteOben  = g_slot[i].dbLetzteOben;
   g_dbNiveauH     = g_slot[i].dbNiveauH;
   g_dbNiveauT     = g_slot[i].dbNiveauT;
   g_dbKerze       = g_slot[i].dbKerze;
   for(int k = 0; k < 64; k++) g_offeneTickets[k] = g_slot[i].offeneTickets[k];
   g_offeneAnz     = g_slot[i].offeneAnz;
   g_letztStufeZu  = g_slot[i].letztStufeZu;
   g_zyklusStart   = g_slot[i].zyklusStart;
   for(int kb = 0; kb < 64; kb++) g_bekannt[kb] = g_slot[i].bekannt[kb];
   g_bekanntAnz     = g_slot[i].bekanntAnz;
   g_letzterVerlust = g_slot[i].letzterVerlust;
   g_zyklusLetzt    = g_slot[i].zyklusLetzt;
   g_zyklenSumme    = g_slot[i].zyklenSumme;
   g_vorherStufe    = g_slot[i].vorherStufe;
   g_vorherWie      = g_slot[i].vorherWie;
   g_kapLeiter      = g_slot[i].kapLeiter;
   g_limitTk        = g_slot[i].limitTk;
   g_limitSeit      = g_slot[i].limitSeit;
   //--- Beim Kontostand hat jede Leiter ihr eigenes Kapital.
   LeiterPruefen();
  }

//--- Umschalten: den laufenden Stand wegsichern, den neuen laden.
void SlotWechsel(int i)
  {
   if(i < 0 || i >= WW_MAX_SLOTS || i == g_slotAkt) return;
   SlotSichern(g_slotAkt);
   SlotLaden(i);
  }

//--- Einen Slot auf Anfang setzen.
void SlotLeeren(int i)
  {
   if(i < 0 || i >= WW_MAX_SLOTS) return;
   g_slot[i].aktStufe = 1;       g_slot[i].letzteStufe = 0;
   g_slot[i].durchgang = 1;      g_slot[i].durchgAbg = 0;
   g_slot[i].verlusteSerie = 0;  g_slot[i].zyklusTrades = 0;
   g_slot[i].logischeStufe = 1;  g_slot[i].defizit = 0.0;
   g_slot[i].zyklusPL = 0.0;     g_slot[i].zyklusHatteVerlust = false;
   g_slot[i].letztTicket = 0;    g_slot[i].letztLots = 0.0;
   g_slot[i].letztTyp = -1;
   g_slot[i].letztSoll = 0.0;    g_slot[i].letztIst = 0.0;
   g_slot[i].letztGewonnen = false;
   g_slot[i].freilaeufer = 0;
   g_slot[i].warteTyp = -1;      g_slot[i].warteSeit = 0;
   g_slot[i].letzteRichtung = OP_BUY;
   g_slot[i].autoAbKerze = 0;
   g_slot[i].pvBuy = 0;          g_slot[i].pvSell = 0;
   g_slot[i].pvWunsch = -1;      g_slot[i].pvHoch = 0.0;
   g_slot[i].pvTief = 0.0;       g_slot[i].pvKerze = 0;
   g_slot[i].dbHoch = 0;         g_slot[i].dbTief = 0;
   g_slot[i].warOben = false;    g_slot[i].warUnten = false;
   g_slot[i].dbLetzteOben = true;
   g_slot[i].dbNiveauH = 0.0;    g_slot[i].dbNiveauT = 0.0;
   g_slot[i].dbKerze = 0;
   g_slot[i].offeneAnz = 0;
   g_slot[i].letztStufeZu = 0;
   g_slot[i].zyklusStart = 0;
   g_slot[i].bekanntAnz = 0;
   g_slot[i].letzterVerlust = 0.0;
   g_slot[i].zyklusLetzt = 0.0;  g_slot[i].zyklenSumme = 0.0;
   g_slot[i].vorherStufe = 0;    g_slot[i].vorherWie = 0;
   g_slot[i].kapLeiter = 0.0;
   g_slot[i].limitTk = 0;        g_slot[i].limitSeit = 0;
  }
double g_startBalance= 0.0;
double g_startEquity = 0.0;

//--- Technik
datetime g_tagStempel   = 0;
datetime g_letzteVorn   = 0;
int      g_letzteObjAnz = 0;
double   g_pip          = 0.0;
int      g_digits       = 5;
int      g_fileHandle   = INVALID_HANDLE;
bool     g_initOK       = false;
string   g_sym          = "";
string   g_hinweis      = "";     // Kurzmeldung fuer das Dashboard
color    g_hinweisFarbe = clrGold;

//==================================================================
//  CHART-GRAFIK AUS DEM MANAGER V.241: GLOBALE
//==================================================================
//--- Stehen HIER oben, weil das Speichern (CState) die Knopfstaende
//--- braucht - MQL4 kennt keine Vorwaertsverweise auf Variablen.
int    g_emaPreset = 1;          // 1..5, siehe EMA_Preset
#define RRL_MAX_SETS 200
#define MA_COUNT 11
#define LVL_COUNT 21

bool   g_MAOn=true; bool g_SigOn=true; bool g_LvlOn=true;
datetime g_rrlSet[RRL_MAX_SETS]; int g_rrlSetN=0;
double g_rrlEntry[RRL_MAX_SETS]; double g_rrlSL[RRL_MAX_SETS]; int g_rrlDir[RRL_MAX_SETS];
datetime g_lfStamp[3];
bool     g_lfValid[3];
bool     g_lfLag[3];
double   g_lfO[3],g_lfH[3],g_lfL[3];
int g_MASeg[MA_COUNT];
bool     g_MACreated=false;
datetime g_MALastBar[MA_COUNT];
int      g_MALastPer[MA_COUNT];
int      g_MALastTf[MA_COUNT];
int      g_MALastMeth[MA_COUNT];
int      g_MALastBars[MA_COUNT];
datetime g_SigLastBar=0;
int      g_SigDrawn=0;
int      g_SigScanned=0;
datetime g_SigWaitLog=0;
datetime g_SwpLastBar=0;
datetime g_SwpAlertHigh=0;
datetime g_SwpAlertLow=0;
bool     g_SwpDrawn=false;
datetime g_XtrLastBar=0;
datetime g_XtrAlertHigh=0;
datetime g_XtrAlertLow=0;
bool     g_XtrDrawn=false;
datetime g_SigAlertBar=0;
datetime g_Sig2AlertBar=0;
int      g_Sig2AlertDir=0;
int      g_SigAlertDir=0;
bool     g_OspOn         = true;   // Schaltzustand des OsMA-Knopfes
bool     g_OspDrawn      = false;
string   g_OspSig        = "";     // Fingerabdruck der zuletzt gezeichneten Lage
int      g_OspBarObj     = 0;      // Anzahl angelegter Balken-Objekte
int      g_OspBar0Obj    = -1;     // Objektnummer des Balkens der laufenden Kerze
int      g_OspBar0X      = 0;
double   g_OspScale      = 0;      // Skalenmaximum des zuletzt gezeichneten Feldes
int      g_OspMidY       = 0;
int      g_OspHalf       = 0;
uint     g_OspLastMs     = 0;
int      g_OspLastChartW = 0;
int      g_OspLastChartH = 0;
int      g_OspGoodW      = 0;
int      g_OspGoodH      = 0;
int      g_OspPendW      = 0;
int      g_OspPendH      = 0;
uint     g_OspPendMs     = 0;

bool   g_RRLOn = true;   // Schaltzustand der R-Level-Linien (stand im Manager hinter g_VwapOn)

//==================================================================
//  TICKET-MERKDATEN
//  Stehen bewusst VOR den Klassen: CHandel braucht die Freilaeufer-
//  Pruefung, ist aber frueher deklariert als die Leiter-Maschine.
//  Alles laeuft ueber GlobalVariables des Terminals und ueberlebt
//  damit einen Neustart von MT4.
//==================================================================
//--- Vorsatz aller Global Variables. Im Strategietester ein EIGENER: ein
//--- Backtest darf nie den Stand des Live-Charts beschreiben. Bis V.34 nutzten
//--- Tester und Chart denselben Namen - ein Backtest mit V.31 ab dem
//--- 01.07.2026 hinterliess sehr wahrscheinlich den EA-Start 01.07.
string WW_GVPre() { return ((IsTesting() || IsOptimization()) ? "WWBT_" : "WW_"); }

string WW_TKey(int ticket, string was)
  {
   return WW_GVPre() + IntegerToString(Magic) + "_T" + IntegerToString(ticket) + "_" + was;
  }
double WW_TGet(int ticket, string was, double vorgabe)
  {
   string k = WW_TKey(ticket, was);
   if(!GlobalVariableCheck(k)) return vorgabe;
   return GlobalVariableGet(k);
  }
void WW_TSet(int ticket, string was, double wert)
  {
   GlobalVariableSet(WW_TKey(ticket, was), wert);
  }
//--- FREILAEUFER: eine Position, die nach einem Teil-Schluss weiterlaeuft,
//--- obwohl ihr Durchgang bereits als beendet gilt. Ihr Ergebnis zaehlt
//--- in Gesamt und Statistik, aber nicht mehr in das Defizit der Leiter.
bool WW_IstFreilaeufer(int ticket) { return (WW_TGet(ticket, "FR", 0.0) > 0.5); }

//--- V.47: Steht in einer Farbe "keine eigene Farbe"? MT4 speichert clrNONE
//--- in Set-Dateien als -16777216 (0xFF000000) und liest das beim Laden als
//--- SCHWARZ zurueck - bis V.46 waren danach fast alle Kopfknoepfe schwarz.
//--- Jeder Wert mit gesetztem obersten Byte gilt darum wie clrNONE.
bool FarbeLeer(color c) { return (c == clrNONE || ((uint)c & 0xFF000000) != 0); }

//==================================================================
//  SL/TP-SCHUTZ: KURSE JE TICKET MERKEN
//==================================================================
//--- Merkt SL und TP so, wie sie gerade im Markt stehen. Aufgerufen,
//--- sobald der EA SELBST einen Stop gesetzt oder verschoben hat - dann
//--- gilt der neue Wert als gewollt und wird nicht zurueckgeholt.
//--- Gemerkt werden KURSE, nicht Abstaende: aus dem laufenden ATR neu
//--- gerechnet, wuerde der Stop mit jedem Takt wandern.
void SchutzMerke(int ticket)
  {
   if(ticket <= 0) return;
   if(!OrderSelect(ticket, SELECT_BY_TICKET)) return;
   WW_TSet(ticket, "SLP", OrderStopLoss());
   WW_TSet(ticket, "TPP", OrderTakeProfit());
  }

//--- Kurzname des Assets fuer den Order-Kommentar: die ersten Buchstaben
//--- des Symbols, gross geschrieben. BTCUSD -> BTC, XAUUSD.r -> XAU.
string AssetKurz()
  {
   int anz = Kommentar_AssetZeichen;
   if(anz < 1) anz = 1;
   if(anz > 8) anz = 8;
   string s = "";
   for(int i = 0; i < StringLen(g_sym) && StringLen(s) < anz; i++)
     {
      ushort c = StringGetCharacter(g_sym, i);
      if((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z'))
         s = s + ShortToString(c);
     }
   StringToUpper(s);
   return s;
  }

//==================================================================
//  TEXTBAUSTEINE
//==================================================================

//--- Modusnummer und Modusname zusammensetzen. Bis V.11 stand ueberall
//--- " - " fest im Text; jetzt bestimmt Text_ModTrenner die Luft
//--- dazwischen, und zwar an allen vierzig Stellen zugleich.
string ModTxt(int nr, string txt)
  {
   return StringConcatenate(IntegerToString(nr), Text_ModTrenner, txt);
  }

//--- Kommazahl ohne ueberfluessige Nullen am Ende: 1.5000 wird zu 1.5,
//--- 1.3333 bleibt 1.3333. Nur fuer den Progressionsfaktor gedacht -
//--- Geldbetraege behalten ihre zwei Stellen.
string ZahlKurz(double v, int dez)
  {
   if(dez < 0) dez = 0;
   if(dez > 8) dez = 8;
   string t = DoubleToString(v, dez);
   if(dez == 0 || StringFind(t, ".") < 0) return t;
   int i = StringLen(t) - 1;
   while(i > 0 && StringSubstr(t, i, 1) == "0") i--;
   if(StringSubstr(t, i, 1) == ".") i--;
   return StringSubstr(t, 0, i + 1);
  }

//==================================================================
//  MODUL: PROTOKOLL
//==================================================================
class CLogger
  {
public:
   //--- Eine Zeile ins Journal und optional in die CSV-Datei.
   void Schreib(string text)
     {
      if(!Log_An) return;
      Print("[WW] ", text);
      if(Log_Datei && g_fileHandle != INVALID_HANDLE)
        {
         FileWrite(g_fileHandle, TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS), text);
         FileFlush(g_fileHandle);
        }
     }
   //--- Nur wenn der ausfuehrliche Modus an ist.
   void Detail(string text)
     {
      if(Log_Detail) Schreib(text);
     }
   //--- CSV oeffnen. Ein Dateiname je Symbol und Magic, damit mehrere
   //--- Instanzen sich nicht gegenseitig ueberschreiben.
   void Oeffne()
     {
      if(!Log_Datei) return;
      string name = "WW_EA_" + g_sym + "_" + IntegerToString(Magic) + ".csv";
      g_fileHandle = FileOpen(name, FILE_CSV|FILE_READ|FILE_WRITE|FILE_SHARE_READ, ';');
      if(g_fileHandle == INVALID_HANDLE)
        {
         Print("[WW] Protokolldatei konnte nicht geoeffnet werden: ", GetLastError());
         return;
        }
      FileSeek(g_fileHandle, 0, SEEK_END);
     }
   void Schliesse()
     {
      if(g_fileHandle != INVALID_HANDLE)
        {
         FileClose(g_fileHandle);
         g_fileHandle = INVALID_HANDLE;
        }
     }
  };
CLogger Log;

//==================================================================
//  MODUL: SYMBOL-HILFEN
//  Alles, was von Digits, Point, Lotstufe und Tickwert abhaengt.
//==================================================================
class CSymbolHelper
  {
public:
   //--- Ein Pip ist bei 3 und 5 Nachkommastellen das Zehnfache eines Points.
   double PipSize()
     {
      int d = (int)MarketInfo(g_sym, MODE_DIGITS);
      double pt = MarketInfo(g_sym, MODE_POINT);
      if(d == 3 || d == 5) return pt * 10.0;
      return pt;
     }
   double MinLot()  { return MarketInfo(g_sym, MODE_MINLOT); }
   double MaxLot()
     {
      double m = MarketInfo(g_sym, MODE_MAXLOT);
      if(MaxLotGrenze > 0 && MaxLotGrenze < m) return MaxLotGrenze;
      return m;
     }
   double LotStep()
     {
      double s = MarketInfo(g_sym, MODE_LOTSTEP);
      if(s <= 0) s = 0.01;
      return s;
     }
   //--- Auf die Lotstufe des Brokers runden.
   double NormLot(double lot)
     {
      double s = LotStep();
      double r = MathFloor(lot / s + 0.0000001) * s;
      int dig = (s >= 1.0 ? 0 : (s >= 0.1 ? 1 : 2));
      return NormalizeDouble(r, dig);
     }
   //--- Mindestabstand des Brokers fuer SL und TP, in Kurspunkten.
   double StopLevelPreis()
     {
      return MarketInfo(g_sym, MODE_STOPLEVEL) * MarketInfo(g_sym, MODE_POINT);
     }
   //--- Wieviel Geld ein Lot ueber eine Kursstrecke verliert bzw. gewinnt.
   //--- Ueber TICKVALUE/TICKSIZE, damit es auf jedem Symbol stimmt.
   double GeldProLot(double preisDistanz)
     {
      double tv = MarketInfo(g_sym, MODE_TICKVALUE);
      double ts = MarketInfo(g_sym, MODE_TICKSIZE);
      if(ts <= 0) ts = MarketInfo(g_sym, MODE_POINT);
      if(ts <= 0 || tv <= 0) return 0.0;
      return (preisDistanz / ts) * tv;
     }
   int Spread() { return (int)MarketInfo(g_sym, MODE_SPREAD); }

   //--- Wieviele Points ist ein Pip auf diesem Symbol? 10 bei drei und
   //--- fuenf Nachkommastellen, sonst 1.
   double PointsProPip()
     {
      int d = (int)MarketInfo(g_sym, MODE_DIGITS);
      return ((d == 3 || d == 5) ? 10.0 : 1.0);
     }
   //--- Einen Wert in die Einheit umrechnen, die MODE_SPREAD liefert.
   double InPoints(double wert, ENUM_SPREAD_UNIT einheit)
     {
      if(einheit == SPU_PIPS) return wert * PointsProPip();
      return wert;
     }
   //--- Welches Preset passt zum Symbol? Greift bei Auswahl 1.
   ENUM_SPREAD_PRESET PresetAusName()
     {
      string u = g_sym;
      StringToUpper(u);
      if(StringFind(u, "BTC") >= 0 || StringFind(u, "BITCOIN") >= 0) return SPP_BTC;
      if(StringFind(u, "XAU") >= 0 || StringFind(u, "GOLD")    >= 0) return SPP_GOLD;
      if(StringFind(u, "GBP") >= 0)                                  return SPP_GBP;
      return SPP_EIGEN;
     }
   //--- Hoechster erlaubter Spread in Points. 0 heisst: kein Filter.
   double SpreadGrenze()
     {
      ENUM_SPREAD_PRESET p = Spread_Preset;
      if(p == SPP_AUS)  return 0.0;
      if(p == SPP_AUTO) p = PresetAusName();

      switch(p)
        {
         case SPP_BTC:   return InPoints(Spread_BTC,   Spread_BTC_Einheit);
         case SPP_GBP:   return InPoints(Spread_GBP,   Spread_GBP_Einheit);
         case SPP_GOLD:  return InPoints(Spread_GOLD,  Spread_GOLD_Einheit);
         case SPP_EIGEN: return InPoints(Spread_Eigen, Spread_Eigen_Einheit);
        }
      return 0.0;
     }
   //--- Klartext fuer das Dashboard, z.B. "1 - auto (Gold)".
   string SpreadPresetText()
     {
      if(Spread_Preset == SPP_AUS) return "0 - aus";
      string name = "";
      ENUM_SPREAD_PRESET p = Spread_Preset;
      if(p == SPP_AUTO)
        {
         p = PresetAusName();
         name = "1 - auto ";
        }
      switch(p)
        {
         case SPP_BTC:   return name + (name == "" ? "3 - " : "") + "BTC";
         case SPP_GBP:   return name + (name == "" ? "4 - " : "") + "GBP";
         case SPP_GOLD:  return name + (name == "" ? "5 - " : "") + "Gold";
         case SPP_EIGEN: return name + (name == "" ? "2 - " : "") + "eigen";
        }
      return "?";
     }
  };
CSymbolHelper Sym;

//==================================================================
//  MODUL: LEITER
//  Erzeugt die Stufenbetraege aus Kapital bzw. Startbetrag.
//==================================================================
class CLadder
  {
public:
   //--- R-Wert des Dropdowns.
   double RWert(ENUM_RR rr)
     {
      switch(rr)
        {
         case RR_0_5: return 0.5;
         case RR_1_0: return 1.0;
         case RR_1_5: return 1.5;
         case RR_2_0: return 2.0;
         case RR_2_5: return 2.5;
         case RR_3_0: return 3.0;
         case RR_4_0: return 4.0;
         case RR_5_0: return 5.0;
         case RR_6_0: return 6.0;
        }
      return 2.0;
     }
   //--- Klartext fuer das Dashboard, z.B. "1:2 (200%)".
   string RText(ENUM_RR rr)
     {
      double r = RWert(rr);
      string s = DoubleToString(r, (r == MathRound(r) ? 0 : 1));
      return "1:" + s + " (" + DoubleToString(r * 100.0, 0) + "%)";
     }
   //--- Geometrische Summe (f^N - 1) / (f - 1).
   //--- Genau die Zahl, die im Sheet als "387.24 min." steht.
   double GeomSumme(double f, int n)
     {
      if(n <= 0) return 0.0;
      if(MathAbs(f - 1.0) < 0.0000001) return (double)n;
      return (MathPow(f, n) - 1.0) / (f - 1.0);
     }
   //--- Baut die Leiter neu auf. Wird bei Init und nach jeder
   //--- Aenderung ueber das Dashboard gerufen.
   void Baue()
     {
      g_rWert  = RWert(ChanceRisiko);
      g_faktor = (g_rWert + 1.0) / g_rWert;

      g_stufenN = StufenAnzahl;
      if(g_stufenN < 2)             g_stufenN = 2;
      if(g_stufenN > WW_MAX_STUFEN) g_stufenN = WW_MAX_STUFEN;

      double a1 = 0.0;
      if(LeiterQuelle == LAD_KAPITAL)
        {
         double G = GeomSumme(g_faktor, g_stufenN);
         //--- Bis V.29 stand hier das VOLLE Kapital - auch mit
         //--- Slots_KapitalTeilen rechnete jede Leiter mit der ganzen
         //--- Summe, geteilt wurde nur die Anzeige.
         g_kapGebaut = KapitalBasis();
         a1 = (G > 0.0 ? g_kapGebaut / G : 0.0);
        }
      else
         a1 = Startbetrag;   // gilt auch als Basis im manuellen Modus

      int dez = Leiter_Dezimalen;
      if(dez < 0) dez = 0;
      if(dez > 8) dez = 8;

      //--- Jede Stufe entsteht aus dem UNGERUNDETEN a1. Gerundet wird
      //--- erst der fertige Betrag - so pflanzt sich der Rundungsfehler
      //--- nicht von Stufe zu Stufe fort.
      g_leiterDrift = 0.0;

      for(int i = 0; i < WW_MAX_STUFEN; i++)
        {
         double exakt = (i < g_stufenN ? a1 * MathPow(g_faktor, i) : 0.0);
         double wert  = exakt;
         double eigen = Override(i + 1);
         if(eigen > 0.0) wert = eigen;
         g_stufe[i] = NormalizeDouble(wert, dez);

         //--- Wie weit liegt der gerundete Betrag von der exakten
         //--- Rechnung weg? Der groesste Wert wird gemerkt.
         if(i < g_stufenN && eigen <= 0.0 && exakt > 0.0)
           {
            double d = MathAbs(g_stufe[i] - exakt) / exakt * 100.0;
            if(d > g_leiterDrift) g_leiterDrift = d;
           }
        }
     }
   //--- Eigener Betrag einer Stufe, 0 = keiner gesetzt.
   double Override(int nr)
     {
      switch(nr)
        {
         case  1: return Stufe01_Betrag;
         case  2: return Stufe02_Betrag;
         case  3: return Stufe03_Betrag;
         case  4: return Stufe04_Betrag;
         case  5: return Stufe05_Betrag;
         case  6: return Stufe06_Betrag;
         case  7: return Stufe07_Betrag;
         case  8: return Stufe08_Betrag;
         case  9: return Stufe09_Betrag;
         case 10: return Stufe10_Betrag;
         case 11: return Stufe11_Betrag;
         case 12: return Stufe12_Betrag;
         case 13: return Stufe13_Betrag;
         case 14: return Stufe14_Betrag;
         case 15: return Stufe15_Betrag;
         case 16: return Stufe16_Betrag;
         case 17: return Stufe17_Betrag;
         case 18: return Stufe18_Betrag;
         case 19: return Stufe19_Betrag;
         case 20: return Stufe20_Betrag;
        }
      return 0.0;
     }
   //--- Betrag einer Stufe (1-basiert).
   double Betrag(int nr)
     {
      if(nr < 1 || nr > g_stufenN) return 0.0;
      return g_stufe[nr - 1];
     }
   //--- Summe aller wirksamen Stufen.
   double Summe()
     {
      double s = 0.0;
      for(int i = 0; i < g_stufenN; i++) s += g_stufe[i];
      return s;
     }
   //--- WIN PROFIT: konstanter Gewinn je Durchgang = Stufe1 * R.
   //--- Im Manager das Feld "Win Profit" (Sheet: 17.21).
   double Zielgewinn() { return Betrag(1) * g_rWert; }

   //--- CAPITAL FINAL: Kapital nach einem erfolgreichen Durchgang.
   double CapitalFinal() { return KapitalBasis() + SessionGewinn(); }

   //--- ACCOUNT GAIN: Gewinn eines Durchgangs in Prozent des Kapitals.
   double AccountGainPct()
     {
      double k = KapitalBasis();
      if(k <= 0.0) return 0.0;
      return SessionGewinn() / k * 100.0;
     }

   //--- Worauf sich alles bezieht. Bei Quelle 2 und 3 gibt der Nutzer kein
   //--- Kapital vor - dann ist die Summe der Stufen die ehrliche Basis.
   //--- Kapital EINER Leiter.
   //---
   //--- Mit Slots_KapitalTeilen bekommt jeder Slot seinen Anteil, das
   //--- GESAMTRISIKO bleibt damit gleich, egal wieviele Leitern laufen.
   //--- Ohne die Teilung bekommt jeder Slot die volle Leiter - bei drei
   //--- Slots steht dann das Dreifache im Risiko.
   double KapitalBasis()
     {
      if(LeiterQuelle == LAD_KAPITAL)
        {
         //--- Beim Kontostand gilt waehrend eines laufenden Durchgangs der
         //--- eingefrorene Wert. Sonst wuerden nach einem Verlust alle
         //--- Stufen kleiner, und die naechste deckte das Defizit nicht mehr.
         if(Kapital_Quelle == KQ_KONTO && g_kapLeiter > 0.0) return g_kapLeiter;
         double k = KapitalLive();
         if(k > 0.0) return k;
        }
      return Summe();
     }
   //--- Kapital, das eine Leiter JETZT bekaeme: fester Betrag oder Anteil
   //--- vom Kontostand, mit Slots_KapitalTeilen durch die Zahl der Leitern.
   double KapitalLive()
     {
      double k = Kapital;
      if(Kapital_Quelle == KQ_KONTO)
         k = AccountBalance() * Kapital_KontoPct / 100.0;
      if(Slots_KapitalTeilen && SlotsAktiv() > 1) k /= (double)SlotsAktiv();
      //--- V.43: nicht mehr Kapital, als die oberste Stufe in Lot umsetzen
      //--- kann. Sonst wird sie beim Senden auf das Broker-Maximum gekappt
      //--- und deckt das Defizit nicht mehr.
      if(Kapital_MaxAuto)
        {
         double grenze = KapitalNachLotGrenze();
         if(grenze > 0.0 && k > grenze) k = grenze;
        }
      return k;
     }
   //--- Groesstes Kapital je Leiter, bei dem die letzte Stufe unter dem
   //--- Broker-Maximum bleibt:  a_N = MaxLot x Geld je Lot ueber die
   //--- SL-Strecke, zurueck auf a1 und mal die geometrische Summe.
   double KapitalNachLotGrenze()
     {
      if(g_slDist <= 0.0 || g_stufenN < 1) return 0.0;
      double proLot = Sym.GeldProLot(g_slDist);
      double maxL   = Sym.MaxLot();
      if(proLot <= 0.0 || maxL <= 0.0) return 0.0;
      double aN = maxL * proLot;
      double a1 = aN / MathPow(g_faktor, g_stufenN - 1);
      return a1 * GeomSumme(g_faktor, g_stufenN);
     }
   //--- Was insgesamt im Risiko steht, ueber alle Slots.
   double KapitalGesamt() { return KapitalBasis() * (double)SlotsAktiv(); }

   //--- MINDESTKAPITAL. Die erste Stufe muss mindestens Mindest_Stufe1
   //--- gross sein - das Erbe aus dem Binaeroptions-Handel, wo unter
   //--- einem Dollar nichts geht. Weil Stufe1 = Kapital / G ist, folgt:
   //---     Mindestkapital = G * Mindest_Stufe1
   //--- Genau die Zahl, die im Manager hinter Initial Capital steht
   //--- (bei 3333 / 13 / 1:2 sind das 387.24).
   double MindestKapital()
     {
      if(Mindest_Stufe1 <= 0.0) return 0.0;
      return GeomSumme(g_faktor, g_stufenN) * Mindest_Stufe1;
     }
   //--- Reicht das eingestellte Kapital dafuer?
   bool KapitalReicht()
     {
      if(Mindest_Stufe1 <= 0.0) return true;
      return (Betrag(1) >= Mindest_Stufe1 - 0.0000001);
     }

   //--- MIN. W/R: wie oft muss getroffen werden, damit die Leiter aufgeht?
   //--- Ein Gewinn auf N Trades. Im Manager die Notiz "8% W/R".
   //--- MIN. W/R aus dem Blatt: WIN TRADES geteilt durch TOTAL TRADES.
   //--- Bei 1 Treffer auf 13 Stufen sind das die "8% W/R" des Blatts.
   double MinWinratePct()
     {
      if(g_stufenN <= 0) return 0.0;
      return WinTrades() * 100.0 / (double)g_stufenN;
     }
   //--- Wieviele Treffer eine Session braucht. Begrenzt auf die Stufenzahl.
   double WinTrades()
     {
      int w = Gewinn_Trades;
      if(w < 1) w = 1;
      if(w > g_stufenN) w = g_stufenN;
      return (double)w;
     }
   //--- WIN PROFIT des Blatts. Das ist der Gewinn einer ganzen Session,
   //--- also Gewinn_Trades mal dem Zielgewinn eines Durchgangs.
   //--- ACHTUNG: Zielgewinn() bleibt der Wert EINES Durchgangs und wird
   //--- von der Leiter-Logik benutzt. Hier wird nur geplant, nicht
   //--- gehandelt - sonst wuerde Gewinn_Trades das Zyklus-Ende verschieben.
   double SessionGewinn() { return Zielgewinn() * WinTrades(); }
   //--- Tagesziel in Geld. Prozent beziehen sich auf das Leiterkapital.
   double TagesZielBetrag()
     {
      if(Tagesziel_Wert <= 0.0) return 0.0;
      if(Tagesziel_Art == UNIT_PROZENT)
         return KapitalBasis() * Tagesziel_Wert / 100.0;
      return Tagesziel_Wert;
     }
   //--- SESSIONS REQUIRED: wieviele volle Sessions das Tagesziel braucht.
   int TagesSessions()
     {
      double ziel = TagesZielBetrag();
      double pro  = SessionGewinn();
      if(ziel <= 0.0 || pro <= 0.0) return 0;
      return (int)MathCeil(ziel / pro - 0.0000001);
     }
   //--- ACCOUNT GAIN des Tagesziel-Blocks. Das Blatt schreibt dort
   //--- "est." und meint schlicht das Ziel selbst, NICHT
   //--- Sessions mal Session-Gewinn. Genauso gerechnet, damit die Zahl
   //--- mit dem Blatt uebereinstimmt.
   double TagesGainPct()
     {
      double k = KapitalBasis();
      if(k <= 0.0) return 0.0;
      return TagesZielBetrag() / k * 100.0;
     }
   double TagesCapitalFinal() { return KapitalBasis() + TagesZielBetrag(); }

   //--- STOP LOSS: Kapitalstand, ab dem der Schutz greift.
   double StopLossNiveau()
     {
      double basis = (Schutz_KapitalStop_Basis == SB_KAPITAL
                      ? KapitalBasis() : g_startBalance);
      return basis * (1.0 - Schutz_KapitalStop_Pct / 100.0);
     }
  };
CLadder Leiter;

//--- Die Stufen haengen am Kapital der GELADENEN Leiter. Beim Kontostand
//--- hat jede Leiter ihr eigenes, eingefrorenes Kapital - dann muss beim
//--- Umschalten neu gerechnet werden. Rechnet nur, wenn sich das Kapital
//--- wirklich geaendert hat.
void LeiterPruefen()
  {
   if(LeiterQuelle != LAD_KAPITAL) return;
   double k = Leiter.KapitalBasis();
   if(MathAbs(k - g_kapGebaut) < 0.005) return;
   Leiter.Baue();
  }

//==================================================================
//  MODUL: ZUSTAND SPEICHERN UND WIEDERHERSTELLEN
//  Ueber GlobalVariables des Terminals, damit ein Neustart von MT4
//  den Stand nicht verliert. Schluessel traegt Symbol und Magic,
//  darum stoeren sich mehrere Instanzen nicht.
//==================================================================
class CState
  {
private:
   //--- Schluesselname einer Groesse.
   //--- Der Schluessel haengt an der Magic des GELADENEN Slots. Damit
   //--- bekommt jede Leiter von selbst ihren eigenen Satz, ohne dass
   //--- am Speichern und Wiederherstellen etwas geaendert werden muss.
   //---
   //--- Die kontoweiten Groessen (Gesamt, Tag, Statistik, Rueckgang)
   //--- landen dadurch in JEDEM Slot-Satz. Das ist Absicht: sie sind
   //--- ueberall derselbe Wert, gelesen wird beim Start aus Slot 1.
   string Key(string was)
     {
      return WW_GVPre() + IntegerToString(SlotMagic(g_slotAkt)) + "_" + g_sym + "_" + was;
     }
public:
   //--- Dieselbe Namensbildung fuer Herzschlag und Sauber-Kennzeichen,
   //--- die ausserhalb der Klasse gesetzt werden.
   string KeyP(string was) { return Key(was); }
   void Speichere()
     {
      GlobalVariableSet(Key("STUFE"),    (double)g_aktStufe);
      GlobalVariableSet(Key("LETZTST"),  (double)g_letzteStufe);
      GlobalVariableSet(Key("LSTZU"),    (double)g_letztStufeZu);
      GlobalVariableSet(Key("ZYKSTART"), (double)g_zyklusStart);
      GlobalVariableSet(Key("LVERL"),    g_letzterVerlust);
      GlobalVariableSet(Key("ZYKLETZT"), g_zyklusLetzt);
      GlobalVariableSet(Key("ZYKSUM"),   g_zyklenSumme);
      GlobalVariableSet(Key("VORST"),    (double)g_vorherStufe);
      GlobalVariableSet(Key("VORWIE"),   (double)g_vorherWie);
      GlobalVariableSet(Key("KAPL"),     g_kapLeiter);
      GlobalVariableSet(Key("LIMTK"),    (double)g_limitTk);
      GlobalVariableSet(Key("LIMSEIT"),  (double)g_limitSeit);
      GlobalVariableSet(Key("DURCHG"),   (double)g_durchgang);
      GlobalVariableSet(Key("DURCHGAB"), (double)g_durchgAbg);
      GlobalVariableSet(Key("DEFIZIT"),  g_defizit);
      GlobalVariableSet(Key("ZYKPL"),    g_zyklusPL);
      GlobalVariableSet(Key("GESPL"),    g_gesamtPL);
      GlobalVariableSet(Key("TAGPL"),    g_tagPL);
      GlobalVariableSet(Key("TAGSTMP"),  (double)g_tagStempel);
      GlobalVariableSet(Key("SERIE"),    (double)g_verlusteSerie);
      GlobalVariableSet(Key("HATVRL"),   (g_zyklusHatteVerlust ? 1.0 : 0.0));
      GlobalVariableSet(Key("ZYKTRD"),   (double)g_zyklusTrades);
      GlobalVariableSet(Key("LOGST"),    (double)g_logischeStufe);
      GlobalVariableSet(Key("EMA"),      (g_emaAn  ? 1.0 : 0.0));
      GlobalVariableSet(Key("ORDART"),   (double)g_orderArt);
      //--- Knopfstaende der Chart-Grafik, dazu die Eingabe beim Speichern.
      GlobalVariableSet(Key("EMAPRE"),   (double)g_emaPreset);
      GlobalVariableSet(Key("EMAPRE_E"), (double)EMA_Preset);
      GlobalVariableSet(Key("SIGON"),    (g_SigOn ? 1.0 : 0.0));
      GlobalVariableSet(Key("SIGON_E"),  (Sig_Active ? 1.0 : 0.0));
      GlobalVariableSet(Key("LVLON"),    (g_LvlOn ? 1.0 : 0.0));
      GlobalVariableSet(Key("LVLON_E"),  (Lvl_Master_Active ? 1.0 : 0.0));
      GlobalVariableSet(Key("RRLON"),    (g_RRLOn ? 1.0 : 0.0));
      GlobalVariableSet(Key("RRLON_E"),  (RRL_Active ? 1.0 : 0.0));
      GlobalVariableSet(Key("OSPON"),    (g_OspOn ? 1.0 : 0.0));
      GlobalVariableSet(Key("OSPON_E"),  (OSP_Show ? 1.0 : 0.0));
      GlobalVariableSet(Key("OSPH"),     (double)g_ospHoehe);
      GlobalVariableSet(Key("VWAP"),     (g_vwapAn ? 1.0 : 0.0));
      GlobalVariableSet(Key("MINI"),     (g_minimiert ? 1.0 : 0.0));
      GlobalVariableSet(Key("HANDAN"),   (g_handelAn ? 1.0 : 0.0));
      //--- Statistik. Fehlte bis V.10: die Geldwerte ueberlebten den
      //--- Neustart, die Zaehler nicht - dann stand "Heute 70.33" neben
      //--- "Trades 0".
      GlobalVariableSet(Key("ANZTR"),    (double)g_anzTrades);
      GlobalVariableSet(Key("ANZW"),     (double)g_anzWins);
      GlobalVariableSet(Key("ANZL"),     (double)g_anzLoss);
      GlobalVariableSet(Key("SUMG"),     g_summeGewinn);
      GlobalVariableSet(Key("SUMV"),     g_summeVerlust);
      //--- Der zuletzt geschlossene Trade, damit die Soll/Ist-Zeile
      //--- nach einem Neustart nicht auf null steht.
      GlobalVariableSet(Key("LTICK"),    (double)g_letztTicket);
      GlobalVariableSet(Key("LTYP"),     (double)g_letztTyp);
      GlobalVariableSet(Key("LSOLL"),    g_letztSoll);
      GlobalVariableSet(Key("LIST"),     g_letztIst);
      GlobalVariableSet(Key("LLOTS"),    g_letztLots);
      GlobalVariableSet(Key("LGEW"),     (g_letztGewonnen ? 1.0 : 0.0));
      GlobalVariableSet(Key("PAUSE"),    (g_pause ? 1.0 : 0.0));
      GlobalVariableSet(Key("STARTBAL"), g_startBalance);
      GlobalVariableSet(Key("PEAK"),     g_peakEquity);
      GlobalVariableSet(Key("MAXDD"),    g_maxDD);
      //--- Fehlte bis V.27: nach einem Neustart stand der Geldbetrag
      //--- wieder da, der Prozentwert aber auf null - und er wurde
      //--- erst bei einem NEUEN Hoechstwert wieder gefuellt.
      GlobalVariableSet(Key("MAXDDPCT"), g_maxDDPct);
      GlobalVariableSet(Key("MODUS"),    (double)HandelsModus);
      //--- Formatnummer des Zustands. Ohne sie erbte V.11 die Geldwerte
      //--- aus aelteren Fassungen, waehrend die erst spaeter
      //--- eingefuehrten Zaehler bei null anfingen.
      GlobalVariableSet(Key("STATEVER"), (double)WW_STATEVER);
      GlobalVariableSet(Key("EASTART"),  (double)g_eaStart);
      //--- Die zuletzt gehandelte Seite. Ohne sie faengt der
      //--- Wechselmodus nach jedem Neustart wieder bei Long an.
      GlobalVariableSet(Key("LRICHT"),   (double)g_letzteRichtung);
      GlobalVariableSet(Key("TAGDG"),    (double)g_tagDurchgaenge);
      //--- Zugeklappte Bloecke als Bitmaske: Block 0 = 1, Block 1 = 2,
      //--- Block 2 = 4 und so weiter.
      double maske = 0.0;
      double bit   = 1.0;
      for(int b = 0; b < WW_BLOECKE; b++)
        {
         if(g_zuBlock[b]) maske += bit;
         bit *= 2.0;
        }
      GlobalVariableSet(Key("ZUBLK"), maske);
      //--- Herzschlag. Steht er beim naechsten Start weiter als eine
      //--- Minute zurueck, ohne dass SAUBER gesetzt wurde, ist die
      //--- Sitzung abgebrochen.
      GlobalVariableSet(Key("PULS"),     (double)TimeCurrent());
     }
   //--- Einen Wert lesen, mit Vorgabe falls er fehlt.
   double Lies(string was, double vorgabe)
     {
      string k = Key(was);
      if(!GlobalVariableCheck(k)) return vorgabe;
      return GlobalVariableGet(k);
     }
   void Stelle_Her()
     {
      //--- STAND DIESER LEITER - wird fuer jeden Slot gelesen.
      g_aktStufe     = (int)Lies("STUFE",    1);
      g_letzteStufe  = (int)Lies("LETZTST",  0);
      g_letztStufeZu = (int)Lies("LSTZU",    0);
      g_durchgang    = (int)Lies("DURCHG",   1);
      g_durchgAbg    = (int)Lies("DURCHGAB", 0);
      g_defizit      =      Lies("DEFIZIT",  0.0);
      g_zyklusPL     =      Lies("ZYKPL",    0.0);
      g_zyklusStart  = (datetime)(long)Lies("ZYKSTART", 0.0);
      g_letzterVerlust = Lies("LVERL",    0.0);
      g_zyklusLetzt    = Lies("ZYKLETZT", 0.0);
      g_zyklenSumme    = Lies("ZYKSUM",   0.0);
      g_vorherStufe    = (int)Lies("VORST",  0.0);
      g_vorherWie      = (int)Lies("VORWIE", 0.0);
      g_kapLeiter      = Lies("KAPL",     0.0);
      g_limitTk        = (int)Lies("LIMTK", 0.0);
      g_limitSeit      = (datetime)(long)Lies("LIMSEIT", 0.0);
      g_verlusteSerie= (int)Lies("SERIE",    0);
      g_zyklusHatteVerlust = (Lies("HATVRL", 0.0) > 0.5);
      g_zyklusTrades  = (int)Lies("ZYKTRD", 0);
      g_logischeStufe = (int)Lies("LOGST", (double)g_aktStufe);
      g_letztTicket  = (int)Lies("LTICK", 0);
      g_letztTyp     = (int)Lies("LTYP", -1.0);
      if(g_letztTyp != OP_BUY && g_letztTyp != OP_SELL) g_letztTyp = -1;
      g_letztSoll    =      Lies("LSOLL", 0.0);
      g_letztIst     =      Lies("LIST",  0.0);
      g_letztLots    =      Lies("LLOTS", 0.0);
      g_letztGewonnen=     (Lies("LGEW",  0.0) > 0.5);
      if(g_logischeStufe < 1 || g_logischeStufe > g_stufenN) g_logischeStufe = g_aktStufe;
      if(g_aktStufe < 1 || g_aktStufe > g_stufenN) g_aktStufe = 1;
      g_letzteRichtung = (int)Lies("LRICHT", (double)OP_BUY);
      if(g_letzteRichtung != OP_BUY && g_letzteRichtung != OP_SELL)
         g_letzteRichtung = OP_BUY;

      //--- Alles Folgende ist KONTOWEIT. Bis V.29 stand es VOR dieser
      //--- Abfrage und wurde von JEDEM Slot gelesen. Ein neu
      //--- zugeschalteter Slot hat in seinem Satz aber noch nichts
      //--- stehen - er haette Gesamt, Heute und die Statistik auf null
      //--- gesetzt. Jetzt liest nur Slot 1.
      if(g_slotAkt != 0) return;

      g_gesamtPL     =      Lies("GESPL",    0.0);
      g_tagPL        =      Lies("TAGPL",    0.0);
      g_tagStempel   = (datetime)(long)Lies("TAGSTMP", 0);
      g_tagDurchgaenge = (int)Lies("TAGDG", 0);
      g_emaAn     = (Lies("EMA",  (EMA_An  ? 1.0 : 0.0)) > 0.5);
      g_orderArt  = (int)Lies("ORDART", (double)Order_Art_Start);
      if(g_orderArt < OA_MARKT || g_orderArt > OA_KERZE) g_orderArt = Order_Art_Start;
      if(g_orderArt == OA_KERZE && !Order_Knopf_K_Zeigen) g_orderArt = OA_MARKT;
      //--- Der gespeicherte Knopfstand gilt nur, solange die Eingabe dieselbe
      //--- ist. Wer in den Einstellungen umstellt, soll das auch sehen.
      if((int)Lies("EMAPRE_E", -1.0) == (int)EMA_Preset)
         g_emaPreset = (int)Lies("EMAPRE", (double)EMA_Preset);
      if((int)Lies("SIGON_E", -1.0) == (Sig_Active ? 1 : 0))
         g_SigOn = (Lies("SIGON", 0.0) > 0.5);
      if((int)Lies("LVLON_E", -1.0) == (Lvl_Master_Active ? 1 : 0))
         g_LvlOn = (Lies("LVLON", 0.0) > 0.5);
      if((int)Lies("RRLON_E", -1.0) == (RRL_Active ? 1 : 0))
         g_RRLOn = (Lies("RRLON", 0.0) > 0.5);
      if((int)Lies("OSPON_E", -1.0) == (OSP_Show ? 1 : 0))
         g_OspOn = (Lies("OSPON", 0.0) > 0.5);
      g_ospHoehe = (int)Lies("OSPH", 0.0);
      if(g_emaPreset < 1 || g_emaPreset > 5) g_emaPreset = (int)EMA_Preset;
      g_vwapAn    = (Lies("VWAP", (VWAP_An ? 1.0 : 0.0)) > 0.5);
      g_minimiert = (Lies("MINI", 0.0) > 0.5);
      g_handelAn  = (Lies("HANDAN", 1.0) > 0.5);
      g_anzTrades    = (int)Lies("ANZTR", 0);
      g_anzWins      = (int)Lies("ANZW",  0);
      g_anzLoss      = (int)Lies("ANZL",  0);
      g_summeGewinn  =      Lies("SUMG",  0.0);
      g_summeVerlust =      Lies("SUMV",  0.0);
      g_pause        =      (Lies("PAUSE",   0.0) > 0.5);
      g_startBalance =      Lies("STARTBAL", 0.0);
      g_peakEquity   =      Lies("PEAK",     0.0);
      g_maxDD        =      Lies("MAXDD",    0.0);
      g_maxDDPct     =      Lies("MAXDDPCT", 0.0);
      g_eaStart      = (datetime)(long)Lies("EASTART", 0.0);
      //--- Gespeicherte Aufteilung der Bloecke uebernehmen, falls
      //--- vorhanden. Sonst gelten die Eingaben aus OnInit.
      double maskeG = Lies("ZUBLK", -1.0);
      if(maskeG >= 0.0)
        {
         int m = (int)maskeG;
         for(int b = 0; b < WW_BLOECKE; b++)
           {
            g_zuBlock[b] = ((m % 2) == 1);
            m = m / 2;
           }
        }

      //--- Passt die Formatnummer nicht, stammt der gespeicherte Stand
      //--- aus einer aelteren Fassung. Dann wird die Statistik SAUBER
      //--- neu begonnen, statt Geld und Zaehler halb zu erben.
      int gespeichert = (int)Lies("STATEVER", 0.0);
      if(gespeichert != WW_STATEVER)
        {
         Print("[WW] Zustand stammt aus Format ", gespeichert,
               ", laufend ist ", WW_STATEVER,
               " - Statistik wird neu begonnen (Leiterstand bleibt).");
         g_anzTrades = 0; g_anzWins = 0; g_anzLoss = 0;
         g_summeGewinn = 0.0; g_summeVerlust = 0.0;
         g_gesamtPL = 0.0; g_tagPL = 0.0;
         g_maxDD = 0.0; g_maxDDPct = 0.0; g_peakEquity = 0.0;
         g_letztTicket = 0; g_letztSoll = 0.0; g_letztIst = 0.0;
         g_letztLots = 0.0; g_letztGewonnen = false;
         g_eaStart = 0;
        }

      //--- Sauber beendet? OnDeinit setzt SAUBER auf 1, der Herzschlag
      //--- laeuft waehrenddessen mit. Fehlt beides, gab es einen Abbruch.
      double sauber = Lies("SAUBER", 1.0);
      datetime puls = (datetime)(long)Lies("PULS", 0.0);
      g_sitzSauber = (sauber > 0.5 || puls == 0);
      if(!g_sitzSauber && Warnung_Sitzung)
         Print("[WW] WARNUNG: die letzte Sitzung wurde nicht sauber beendet. ",
               "Letztes Lebenszeichen ", TimeToString(puls, TIME_DATE | TIME_MINUTES),
               ". Offene Positionen und Leiterstand bitte pruefen.");
      GlobalVariableSet(Key("SAUBER"), 0.0);

      if(g_startBalance <= 0.0) g_startBalance = AccountBalance();
      //--- Der Hoechststand wird NICHT hier gesetzt: an dieser Stelle
      //--- ist das Handelsmodul noch nicht da, die eigene Kurve also
      //--- nicht lesbar. Das erledigt OnInit ueber Stats.DDBasis().
      if(g_aktStufe < 1 || g_aktStufe > g_stufenN) g_aktStufe = 1;
     }
   //--- Alles loeschen (Knopf RESET).
   void Loesche()
     {
      string namen[] =
        {
         "STUFE","LETZTST","DURCHG","DURCHGAB","DEFIZIT","ZYKPL","GESPL",
         "TAGPL","TAGSTMP","SERIE","PAUSE","STARTBAL","PEAK","MAXDD","MAXDDPCT","MODUS",
         "HATVRL", "ZYKTRD", "LOGST", "EMA", "VWAP", "MINI", "HANDAN",
         "ANZTR", "ANZW", "ANZL", "SUMG", "SUMV",
         "LTICK", "LSOLL", "LIST", "LLOTS", "LGEW",
         "LSTZU", "ZYKSTART", "LVERL", "ZYKLETZT", "ZYKSUM", "VORST", "VORWIE", "KAPL", "LIMTK", "LIMSEIT"
        };
      //--- Ueber die echte Laenge - die feste 32 verlor in V.28/V.29 den
      //--- letzten Eintrag, als MAXDDPCT dazukam.
      for(int i = 0; i < ArraySize(namen); i++)
        {
         string k = Key(namen[i]);
         if(GlobalVariableCheck(k)) GlobalVariableDel(k);
        }
     }
  };
CState Zustand;

//==================================================================
//  MODUL: MARKT - ATR, SL-Abstand, TP-Abstand, Lot
//==================================================================
class CMarkt
  {
public:
   //--- Zeiteinheit aus dem Dropdown in eine MT4-Periode uebersetzen.
   int TF(ENUM_ATR_TF w)
     {
      if(w == ATF_CHART) return Period();
      return (int)w;
     }
   //--- Roher ATR in Kurspunkten.
   double ATR_Preis()
     {
      if(!ATR_An) return 0.0;
      int per = ATR_Periode; if(per < 1) per = 14;
      int sh  = ATR_Schicht; if(sh  < 0) sh  = 0;
      //--- V.41: Glaettung waehlbar, gerechnet wie ATR_Compute im Manager
      //--- V.241 - dort immer ab der letzten geschlossenen Kerze, hier ab
      //--- der Kerze aus ATR_Schicht.
      int tf  = TF(ATR_Zeit);
      double v = 0.0;
      if(ATR_Glaettung == AG_SMA)
        {
         if(iBars(g_sym, tf) < per + sh + 3) return 0.0;
         double s = 0.0;
         for(int i = sh; i < sh + per; i++) s += WahreSpanne(tf, i);
         v = s / per;
        }
      else if(ATR_Glaettung == AG_EMA)
        {
         int bars = iBars(g_sym, tf);
         int need = per * 3;
         if(bars < need + sh + 3) need = bars - sh - 3;
         if(need < per) return 0.0;
         double seed = 0.0;
         for(int j = sh + need - 1; j >= sh + need - per; j--) seed += WahreSpanne(tf, j);
         double ema = seed / per;
         double k   = 2.0 / (per + 1.0);
         for(int b = sh + need - per - 1; b >= sh; b--) ema = WahreSpanne(tf, b) * k + ema * (1.0 - k);
         v = ema;
        }
      else
         v = iATR(g_sym, tf, per, sh);
      if(v <= 0.0) return 0.0;
      return v;
     }
   //--- V.41: wahre Spanne einer Kerze, wie ATR_TrueRange im Manager V.241.
   double WahreSpanne(int tf, int shift)
     {
      double h  = iHigh(g_sym, tf, shift);
      double l  = iLow(g_sym, tf, shift);
      double pc = iClose(g_sym, tf, shift + 1);
      return MathMax(h - l, MathMax(MathAbs(h - pc), MathAbs(l - pc)));
     }
   //--- ATR in Pips - dieser Wert steht im Dashboard.
   double ATR_Pips()
     {
      double p = Sym.PipSize();
      if(p <= 0.0) return 0.0;
      return ATR_Preis() / p;
     }
   //--- Der aktuelle Kurs, von dem aus gemessen wird.
   double Einstiegskurs(int typ)
     {
      return (typ == OP_BUY ? MarketInfo(g_sym, MODE_ASK)
                            : MarketInfo(g_sym, MODE_BID));
     }
   //--- Reiner ATR-Abstand.
   double ATR_Distanz()
     {
      double atr = ATR_Preis();
      if(atr <= 0.0) return 0.0;
      double m = SL_Mult; if(m <= 0.0) m = 1.0;
      return atr * m;
     }
   //--- Abstand bis zum tiefsten Tief bzw. hoechsten Hoch der letzten
   //--- N abgeschlossenen Kerzen. Das ist der Swing, auf dem der Stop
   //--- im Chart genau auf der Struktur sitzt.
   double Swing_Distanz(int typ)
     {
      int lb = SL_Swing_Kerzen; if(lb < 1) lb = 1;
      int tf = Period();
      double preis  = Einstiegskurs(typ);
      double puffer = SL_Puffer_Pips * Sym.PipSize();
      if(typ == OP_BUY)
        {
         int idx = iLowest(g_sym, tf, MODE_LOW, lb, 1);
         if(idx < 0) return 0.0;
         double lo = iLow(g_sym, tf, idx);
         if(lo <= 0.0) return 0.0;
         double d = preis - lo + puffer;
         return (d > 0.0 ? d : 0.0);
        }
      int idx2 = iHighest(g_sym, tf, MODE_HIGH, lb, 1);
      if(idx2 < 0) return 0.0;
      double hi = iHigh(g_sym, tf, idx2);
      if(hi <= 0.0) return 0.0;
      double d2 = hi - preis + puffer;
      return (d2 > 0.0 ? d2 : 0.0);
     }
   //--- Abstand bis Tief/Hoch einer bestimmten Kerze. tf und shift
   //--- frei waehlbar - damit geht auch die M15-Kerze beim M1-Einstieg.
   double KerzenTiefHoch_Distanz(int typ, int tf, int shift)
     {
      double preis  = Einstiegskurs(typ);
      double puffer = SL_Puffer_Pips * Sym.PipSize();
      if(shift < 0) shift = 0;
      if(typ == OP_BUY)
        {
         double lo = iLow(g_sym, tf, shift);
         if(lo <= 0.0) return 0.0;
         double d = preis - lo + puffer;
         return (d > 0.0 ? d : 0.0);
        }
      double hi = iHigh(g_sym, tf, shift);
      if(hi <= 0.0) return 0.0;
      double d2 = hi - preis + puffer;
      return (d2 > 0.0 ? d2 : 0.0);
     }
   //--- SL-Abstand in Kurspunkten. Das ist 1 R.
   double SL_Distanz(int typ)
     {
      double p = Sym.PipSize();
      double d = 0.0;

      switch(SL_Quelle)
        {
         case SLS_PIPS:
            return SL_Pips * p;

         case SLS_KERZE:
            d = Kerzen_Distanz(typ);
            break;

         case SLS_SWING:
            d = Swing_Distanz(typ);
            break;

         case SLS_EINSTIEG:
            //--- Die laufende Kerze des Charts.
            d = KerzenTiefHoch_Distanz(typ, Period(), 0);
            break;

         case SLS_TF_KERZE:
            d = KerzenTiefHoch_Distanz(typ, TF(SL_TF_Kerze), SL_TF_Kerze_Idx);
            break;

         case SLS_WEITEST:
           {
            //--- Der sicherste Stop: der weiteste der drei.
            double a = Swing_Distanz(typ);
            double b = KerzenTiefHoch_Distanz(typ, Period(), 0);
            double c = ATR_Distanz();
            d = a;
            if(b > d) d = b;
            if(c > d) d = c;
            break;
           }

         case SLS_ATR:
         default:
            d = ATR_Distanz();
            break;
        }

      //--- Rueckfall-Kette: erst ATR, dann feste Pips. So steht nie
      //--- eine Position ohne Stop im Markt, nur weil die Historie
      //--- des gewaehlten Timeframes noch nicht geladen ist.
      if(d <= 0.0) d = ATR_Distanz();
      if(d <= 0.0) d = SL_Pips * p;
      return d;
     }
   //--- Klartext der SL-Quelle fuer das Dashboard.
   string SL_QuellText()
     {
      switch(SL_Quelle)
        {
         case SLS_ATR:      return StringConcatenate(ModTxt(1, DoubleToString(SL_Mult, 2)), "xATR");
         case SLS_PIPS:     return ModTxt(2, "feste Pips");
         case SLS_KERZE:    return ModTxt(3, "Gegenkerze");
         case SLS_SWING:    return ModTxt(4, "Swing " + IntegerToString(SL_Swing_Kerzen));
         case SLS_EINSTIEG: return ModTxt(5, "Einstiegskerze");
         case SLS_TF_KERZE: return ModTxt(6, "Kerze " + TxtTFPublic(TF(SL_TF_Kerze)));
         case SLS_WEITEST:  return ModTxt(7, "weitester");
        }
      return "?";
     }
   //--- Kleine Hilfe, damit der Text auch ausserhalb der Klasse geht.
   string TxtTFPublic(int minuten)
     {
      switch(minuten)
        {
         case 1:    return "M1";
         case 5:    return "M5";
         case 15:   return "M15";
         case 30:   return "M30";
         case 60:   return "H1";
         case 240:  return "H4";
         case 1440: return "D1";
        }
      return IntegerToString(minuten) + "m";
     }
   //--- Abstand bis zur letzten Gegenkerze.
   double Kerzen_Distanz(int typ)
     {
      int tf = TF(Kerze_Zeit);
      int n  = Kerze_Anzahl; if(n < 1) n = 1;
      double preis = (typ == OP_BUY ? MarketInfo(g_sym, MODE_ASK)
                                    : MarketInfo(g_sym, MODE_BID));
      int gefunden = 0;
      for(int i = 1; i <= 200; i++)
        {
         double o = iOpen(g_sym, tf, i);
         double c = iClose(g_sym, tf, i);
         if(o == 0.0 || c == 0.0) break;
         bool gegen = (typ == OP_BUY ? (c < o) : (c > o));
         if(!gegen) continue;
         gefunden++;
         if(gefunden < n) continue;

         double anker;
         if(Kerze_Anker == ANC_DOCHT)
            anker = (typ == OP_BUY ? iLow(g_sym, tf, i) : iHigh(g_sym, tf, i));
         else
            anker = (typ == OP_BUY ? MathMin(o, c) : MathMax(o, c));

         double puffer = Kerze_Puffer * Sym.PipSize();
         double d = (typ == OP_BUY ? (preis - anker + puffer)
                                   : (anker - preis + puffer));
         return (d > 0.0 ? d : 0.0);
        }
      return 0.0;
     }
   //--- TP-Abstand in Kurspunkten.
   double TP_Distanz(double slDist)
     {
      if(!TP_An || slDist <= 0.0) return 0.0;
      //--- Quelle 3 haengt am ATR-Grundwert, nicht an der SL-Strecke.
      //--- Damit sind SL_Mult und TP_Mult voneinander unabhaengig.
      if(TP_Quelle == TPS_ATR)
        {
         double atr = ATR_Preis();
         if(atr <= 0.0 || TP_Mult <= 0.0) return 0.0;
         return atr * TP_Mult;
        }
      double m = (TP_Quelle == TPS_RR ? g_rWert : TP_Mult);
      if(m <= 0.0) return 0.0;
      return slDist * m;
     }
   //--- Kernstueck: Lot so bestimmen, dass ein SL-Treffer genau den
   //--- Stufenbetrag kostet.  Lot = Betrag / (SL-Strecke in Geld je Lot)
   //--- Rueckgabe 0 bedeutet: nicht handelbar.
   //--- slDist wird bei Regel 5 (SL weiten) veraendert.
   double BerechneLot(double betrag, double &slDist, string &meldung)
     {
      meldung = "";
      if(betrag <= 0.0 || slDist <= 0.0)
        {
         meldung = "Betrag oder SL-Abstand ist 0";
         return 0.0;
        }
      double proLot = Sym.GeldProLot(slDist);
      if(proLot <= 0.0)
        {
         meldung = "Tickwert des Symbols nicht lesbar";
         return 0.0;
        }

      double roh    = betrag / proLot;
      double minLot = Sym.MinLot();
      double maxLot = Sym.MaxLot();

      //--- Unter dem Broker-Minimum: Regel anwenden.
      if(roh < minLot)
        {
         double istRisiko = minLot * proLot;
         switch(MinLotRegel)
           {
            case ML_BLOCK:
               meldung = StringConcatenate("Stufe braucht ", DoubleToString(roh, 4),
                         " Lot, Minimum ist ", DoubleToString(minLot, 2),
                         " - blockiert (Regel 1)");
               return 0.0;

            case ML_WARN:
               meldung = StringConcatenate("Min-Lot ", DoubleToString(minLot, 2),
                         " riskiert ", DoubleToString(istRisiko, 2),
                         " statt ", DoubleToString(betrag, 2), " (Regel 2)");
               return minLot;

            case ML_AUF:
               return minLot;

            case ML_AB:
               meldung = "abgerundet ergaebe 0 Lot - blockiert (Regel 4)";
               return 0.0;

            case ML_SL_WEIT:
              {
               //--- SL so weit ziehen, dass Min-Lot genau den Betrag kostet.
               double neuProLot = betrag / minLot;
               double faktor    = neuProLot / proLot;
               slDist *= faktor;
               meldung = StringConcatenate("SL auf ", DoubleToString(faktor, 2),
                         "x geweitet, damit Min-Lot passt (Regel 5)");
               return minLot;
              }
           }
         return 0.0;
        }

      double lot = Sym.NormLot(roh);
      if(lot < minLot) lot = minLot;
      if(lot > maxLot)
        {
         lot = Sym.NormLot(maxLot);
         meldung = StringConcatenate("auf Broker-Maximum ", DoubleToString(lot, 2), " gekappt");
        }
      return lot;
     }
  };
CMarkt Markt;

//==================================================================
//  MODUL: HANDEL - Orders senden, schliessen, Teil-Schluss
//==================================================================
//--- Farbe, mit der MT4 seine Handelspfeile zeichnet. clrNONE heisst: gar
//--- keine. Bis V.33 bekam OrderSend immer eine Farbe, OrderModify nie -
//--- der rote SL-Strich der Eroeffnung blieb dann am ALTEN Stop stehen,
//--- wenn der EA den SL verschob.
color PfeilFarbe(int typ)
  {
   if(!Handels_Pfeile) return clrNONE;
   return ((typ == OP_BUY || typ == OP_BUYLIMIT || typ == OP_BUYSTOP) ? Farbe_Buy : Farbe_Sell);
  }

class CHandel
  {
public:
   //--- Alle offenen Tickets dieses EA einsammeln.
   void SammleOffene()
     {
      g_offeneAnz = 0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt)   continue;
         if(OrderSymbol()      != g_sym)   continue;
         if(OrderType() > OP_SELL)         continue;   // keine Pending
         if(g_offeneAnz < 64)
           {
            g_offeneTickets[g_offeneAnz] = OrderTicket();
            g_offeneAnz++;
           }
        }
     }
   //--- Wieviele offene Positionen gehoeren noch zur Leiter? Freilaeufer
   //--- zaehlen nicht mit, sonst blockierten sie den naechsten Durchgang.
   int LeiterAnzahl()
     {
      int k = 0;
      for(int i = 0; i < g_offeneAnz; i++)
         if(!WW_IstFreilaeufer(g_offeneTickets[i])) k++;
      return k;
     }
   //--- Schwebendes Ergebnis NUR der Leiter-Positionen. Der Waechter darf
   //--- den Gewinn eines Freilaeufers nicht mitrechnen - sonst schliesst
   //--- er den naechsten Durchgang viel zu frueh.
   double FloatingPL_Leiter()
     {
      double s = 0.0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol()      != g_sym) continue;
         if(OrderType() > OP_SELL)       continue;
         if(WW_IstFreilaeufer(OrderTicket())) continue;
         s += OrderProfit() + OrderCommission() + OrderSwap();
        }
      return s;
     }
   //--- Schwebendes Ergebnis NUR der Freilaeufer.
   double FloatingPL_Frei()
     {
      double s = 0.0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol()      != g_sym) continue;
         if(OrderType() > OP_SELL)       continue;
         if(!WW_IstFreilaeufer(OrderTicket())) continue;
         s += OrderProfit() + OrderCommission() + OrderSwap();
        }
      return s;
     }
   //--- Schwebendes Ergebnis aller eigenen Positionen, inklusive Kosten.
   double FloatingPL()
     {
      double s = 0.0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol()      != g_sym) continue;
         if(OrderType() > OP_SELL)       continue;
         s += OrderProfit() + OrderCommission() + OrderSwap();
        }
      return s;
     }
   //--- Summe der offenen Lots. Steht im Panel neben dem schwebenden
   //--- Betrag: "0.01/-50.00-$" sagt mehr als nur "-50.00-$".
   double OffeneLots()
     {
      double s = 0.0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol()      != g_sym) continue;
         if(OrderType() > OP_SELL)       continue;
         s += OrderLots();
        }
      return s;
     }
   //--- Ist ein Fehler einen erneuten Versuch wert?
   bool LohntWiederholung(int fehler)
     {
      return (fehler == ERR_REQUOTE            ||
              fehler == ERR_OFF_QUOTES         ||
              fehler == ERR_PRICE_CHANGED      ||
              fehler == ERR_TRADE_CONTEXT_BUSY ||
              fehler == ERR_SERVER_BUSY        ||
              fehler == ERR_BROKER_BUSY        ||
              fehler == ERR_TOO_FREQUENT_REQUESTS);
     }
   //--- Eine Position eroeffnen. Gibt das Ticket zurueck, 0 bei Fehler.
   //--- Kommentar der Order.
   //---
   //--- MT4 nimmt hoechstens 31 Zeichen an, laengeres schneidet der
   //--- Terminal ab. Dazu haengt der Broker beim Schliessen durch Stop
   //--- oder Ziel noch "[sl]" bzw. "[tp]" an - ist der Kommentar dann
   //--- zu lang, faellt der eigene Text hinten weg.
   //---
   //--- DESHALB erkennt der EA seine Tickets NICHT am Kommentar,
   //--- sondern ausschliesslich an der Magic Number. Der Kommentar ist
   //--- reine Lesehilfe im Terminal-Fenster.
   string BaueKommentar(int stufe)
     {
      string k = OrderKommentar;
      if(Kommentar_Version)   k = k + WW_VNR;
      if(Kommentar_Asset)     k = k + "-" + AssetKurz();
      if(Kommentar_Leiter)    k = k + "-L" + IntegerToString(g_slotAkt + 1);
      if(Kommentar_Stufe)     k = k + "-S" + IntegerToString(stufe);
      if(Kommentar_Durchgang) k = k + "-D" + IntegerToString(g_durchgang);
      if(Kommentar_Magic)     k = k + "-M" + IntegerToString(Magic);
      if(Kommentar_Rahmen)    k = "-" + k + "-";
      if(StringLen(k) > 31) k = StringSubstr(k, 0, 31);
      return k;
     }

   //--- V.47: Reicht die freie Margin fuer diese Order? Bis V.46 lief der EA
   //--- bei zu grossen Stufen in Fehler 134 und versuchte es immer wieder.
   //--- Im Backtest gab es Stufen bis 6.9 Lot auf 10.000 USD Konto.
   bool MargeReicht(int typ, double lots)
     {
      if(!Lot_MargePruefen) return true;
      int t = (IstKaufTyp(typ) ? OP_BUY : OP_SELL);
      ResetLastError();
      double frei = AccountFreeMarginCheck(g_sym, t, lots);
      int    err  = GetLastError();
      if(frei > 0.0 && err != 134) return true;
      string txt = StringConcatenate("MARGIN reicht nicht fuer ", DoubleToString(lots, 2),
                   " Lot ", g_sym, " (frei danach ", DoubleToString(frei, 2),
                   ") - Order ausgelassen. Kapital, Stufen oder MaxLotGrenze pruefen");
      Log.Schreib(txt);
      g_hinweis      = txt;
      g_hinweisFarbe = Farbe_Warnung;
      return false;
     }

   int Eroeffne(int typ, double lots, double slDist, double tpDist, int stufe)
     {
      if(lots <= 0.0) return 0;
      if(!MargeReicht(typ, lots)) return 0;

      int dig      = (int)MarketInfo(g_sym, MODE_DIGITS);
      double stopL = Sym.StopLevelPreis();
      int ticket   = 0;

      for(int versuch = 0; versuch < MathMax(1, MaxRetries); versuch++)
        {
         RefreshRates();
         double preis = (typ == OP_BUY ? MarketInfo(g_sym, MODE_ASK)
                                       : MarketInfo(g_sym, MODE_BID));
         if(preis <= 0.0) return 0;

         //--- Abstaende gegen den Mindestabstand des Brokers pruefen.
         double slUse = slDist;
         double tpUse = tpDist;
         if(stopL > 0.0)
           {
            if(slUse > 0.0 && slUse < stopL) slUse = stopL;
            if(tpUse > 0.0 && tpUse < stopL) tpUse = stopL;
           }

         double sl = 0.0, tp = 0.0;
         if(typ == OP_BUY)
           {
            if(slUse > 0.0) sl = NormalizeDouble(preis - slUse, dig);
            if(tpUse > 0.0) tp = NormalizeDouble(preis + tpUse, dig);
           }
         else
           {
            if(slUse > 0.0) sl = NormalizeDouble(preis + slUse, dig);
            if(tpUse > 0.0) tp = NormalizeDouble(preis - tpUse, dig);
           }

         string kom = BaueKommentar(stufe);

         ticket = OrderSend(g_sym, typ, lots, preis, Slippage, sl, tp, kom, g_magicAkt, 0, PfeilFarbe(typ));
         if(ticket > 0) return ticket;

         int fehler = GetLastError();
         Log.Schreib(StringConcatenate("OrderSend Fehler ", IntegerToString(fehler),
                     " (Versuch ", IntegerToString(versuch + 1), ")"));

         //--- Setzt der Broker SL/TP nicht mit der Order (ECN), dann
         //--- ohne beides senden und gleich danach nachtragen.
         if(fehler == ERR_INVALID_STOPS)
           {
            ticket = OrderSend(g_sym, typ, lots, preis, Slippage, 0, 0, kom, g_magicAkt, 0, PfeilFarbe(typ));
            if(ticket > 0)
              {
               SetzeStops(ticket, slUse, tpUse);
               return ticket;
              }
           }
         if(!LohntWiederholung(fehler)) break;
         Sleep(RetryWaitMs);
        }
      return 0;
     }
   //--- SL und TP nachtraeglich setzen (ECN-Konten).
   bool SetzeStops(int ticket, double slDist, double tpDist)
     {
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      int dig = (int)MarketInfo(g_sym, MODE_DIGITS);
      double open = OrderOpenPrice();
      double sl = 0.0, tp = 0.0;
      if(OrderType() == OP_BUY)
        {
         if(slDist > 0.0) sl = NormalizeDouble(open - slDist, dig);
         if(tpDist > 0.0) tp = NormalizeDouble(open + tpDist, dig);
        }
      else
        {
         if(slDist > 0.0) sl = NormalizeDouble(open + slDist, dig);
         if(tpDist > 0.0) tp = NormalizeDouble(open - tpDist, dig);
        }
      color pfS = PfeilFarbe(OrderType());
      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         if(OrderModify(ticket, open, sl, tp, 0, pfS)) return true;
         int f = GetLastError();
         if(f == ERR_NO_RESULT) return true;   // Werte standen schon so
         if(!LohntWiederholung(f)) break;
         Sleep(RetryWaitMs);
        }
      Log.Schreib(StringConcatenate("SL/TP konnte nicht gesetzt werden, Ticket ",
                  IntegerToString(ticket)));
      return false;
     }
   //--- Schwebender Stop-Auftrag am Pivot.
   //---
   //--- Anders als bei der Marktorder stehen SL und TP hier schon beim
   //--- Aufgeben fest und werden vom AUFTRAGSPREIS aus gerechnet, nicht
   //--- vom aktuellen Kurs. Sonst saesse der Stop nach dem Ausloesen an
   //--- der falschen Stelle und das Risiko der Stufe waere verfehlt.
   //---
   //--- Die Gueltigkeit verwaltet der EA selbst (Pivot_GueltigKerzen),
   //--- nicht der Broker: viele Konten lehnen ein Verfallsdatum ab.
   //--- Gehoert der Auftragstyp zur Kaufseite?
   bool IstKaufTyp(int typ)
     { return (typ == OP_BUY || typ == OP_BUYSTOP || typ == OP_BUYLIMIT); }

   int EroeffneStop(int typ, double lots, double preis, double slDist,
                    double tpDist, int stufe)
     {
      if(lots <= 0.0 || preis <= 0.0) return 0;

      int    dig   = (int)MarketInfo(g_sym, MODE_DIGITS);
      double stopL = Sym.StopLevelPreis();
      double ask   = MarketInfo(g_sym, MODE_ASK);
      double bid   = MarketInfo(g_sym, MODE_BID);

      //--- Mindestabstand des Brokers zum aktuellen Kurs. Bei STOP
      //--- liegt der Auftrag jenseits des Kurses, bei LIMIT diesseits -
      //--- die Pruefung dreht sich also um.
      if(stopL > 0.0)
        {
         double luecke = 0.0;
         if(typ == OP_BUYSTOP)       luecke = preis - ask;
         else if(typ == OP_SELLSTOP) luecke = bid - preis;
         else if(typ == OP_BUYLIMIT) luecke = ask - preis;
         else                        luecke = preis - bid;   // SELLLIMIT

         if(luecke < stopL)
           {
            Log.Detail(StringConcatenate("Auftrag zu nah am Kurs: ",
                       DoubleToString(preis, dig), " | Abstand ",
                       DoubleToString(luecke / Sym.PipSize(), 1), "P, noetig ",
                       DoubleToString(stopL / Sym.PipSize(), 1), "P"));
            return 0;
           }
        }

      preis = NormalizeDouble(preis, dig);
      double slUse = slDist, tpUse = tpDist;
      if(stopL > 0.0)
        {
         if(slUse > 0.0 && slUse < stopL) slUse = stopL;
         if(tpUse > 0.0 && tpUse < stopL) tpUse = stopL;
        }

      bool kauf = IstKaufTyp(typ);
      double sl = 0.0, tp = 0.0;
      if(kauf)
        {
         if(slUse > 0.0) sl = NormalizeDouble(preis - slUse, dig);
         if(tpUse > 0.0) tp = NormalizeDouble(preis + tpUse, dig);
        }
      else
        {
         if(slUse > 0.0) sl = NormalizeDouble(preis + slUse, dig);
         if(tpUse > 0.0) tp = NormalizeDouble(preis - tpUse, dig);
        }

      string kom = BaueKommentar(stufe);
      int    ticket = 0;

      for(int versuch = 0; versuch < MathMax(1, MaxRetries); versuch++)
        {
         RefreshRates();
         ticket = OrderSend(g_sym, typ, lots, preis, Slippage, sl, tp,
                            kom, g_magicAkt, 0, PfeilFarbe(typ));
         if(ticket > 0) break;
         int fehler = GetLastError();
         Log.Schreib(StringConcatenate("Stop-Auftrag abgelehnt (", IntegerToString(fehler),
                     "), Versuch ", IntegerToString(versuch + 1)));
         if(!LohntWiederholung(fehler)) break;
         Sleep(RetryWaitMs);
        }
      return ticket;
     }

   //--- Preis eines schwebenden Auftrags nachziehen.
   bool ZieheStopNach(int ticket, double preis, double slDist, double tpDist)
     {
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      if(OrderType() <= OP_SELL) return false;      // laengst ausgeloest

      int dig = (int)MarketInfo(g_sym, MODE_DIGITS);
      preis = NormalizeDouble(preis, dig);
      if(MathAbs(OrderOpenPrice() - preis) < MarketInfo(g_sym, MODE_POINT)) return true;

      double sl = 0.0, tp = 0.0;
      if(IstKaufTyp(OrderType()))
        {
         if(slDist > 0.0) sl = NormalizeDouble(preis - slDist, dig);
         if(tpDist > 0.0) tp = NormalizeDouble(preis + tpDist, dig);
        }
      else
        {
         if(slDist > 0.0) sl = NormalizeDouble(preis + slDist, dig);
         if(tpDist > 0.0) tp = NormalizeDouble(preis - tpDist, dig);
        }

      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         if(OrderModify(ticket, preis, sl, tp, 0, clrNONE)) return true;
         int f = GetLastError();
         if(f == ERR_NO_RESULT) return true;
         if(!LohntWiederholung(f)) break;
         Sleep(RetryWaitMs);
        }
      return false;
     }

   //--- Einen schwebenden Auftrag loeschen.
   bool LoescheStop(int ticket)
     {
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      if(OrderType() <= OP_SELL) return false;      // schon ausgeloest
      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         if(OrderDelete(ticket, clrNONE)) return true;
         int f = GetLastError();
         if(!LohntWiederholung(f)) break;
         Sleep(RetryWaitMs);
        }
      return false;
     }

   //--- Steht das Ticket noch als schwebender Auftrag im Markt?
   bool IstSchwebend(int ticket)
     {
      if(ticket <= 0) return false;
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      if(OrderCloseTime() != 0) return false;
      return (OrderType() > OP_SELL);
     }

   //--- Hat der Auftrag ausgeloest und ist jetzt eine Position?
   bool IstAusgeloest(int ticket)
     {
      if(ticket <= 0) return false;
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      return (OrderType() <= OP_SELL);
     }

   //--- SL und TP als KURSE setzen - fuer den SL/TP-Schutz.
   bool SetzePreise(int ticket, double sl, double tp)
     {
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      //--- V.47: schon geschlossen (z.B. Teil-Schluss im selben Takt)? Bis
      //--- V.46 fand OrderSelect das Ticket in der Historie, OrderModify
      //--- scheiterte dann mit Fehler 4108 - im Gold-Backtest 84 Mal.
      if(OrderCloseTime() != 0) return false;
      int dig = (int)MarketInfo(g_sym, MODE_DIGITS);
      sl = NormalizeDouble(sl, dig);
      tp = NormalizeDouble(tp, dig);
      color pfP = PfeilFarbe(OrderType());
      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         if(OrderModify(ticket, OrderOpenPrice(), sl, tp, 0, pfP)) return true;
         int f = GetLastError();
         if(f == ERR_NO_RESULT) return true;
         if(!LohntWiederholung(f)) break;
         Sleep(RetryWaitMs);
        }
      return false;
     }

   //--- Eine Position ganz oder teilweise schliessen.
   bool Schliesse(int ticket, double lots)
     {
      if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
      if(OrderCloseTime() != 0) return false;          // schon zu
      if(lots <= 0.0 || lots > OrderLots()) lots = OrderLots();
      lots = Sym.NormLot(lots);
      if(lots <= 0.0) return false;

      //--- Bliebe ein Rest unter dem Minimum, lieber ganz schliessen.
      double rest = OrderLots() - lots;
      if(rest > 0.0 && rest < Sym.MinLot()) lots = OrderLots();

      int typ = OrderType();
      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         RefreshRates();
         double preis = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID)
                                       : MarketInfo(g_sym, MODE_ASK));
         if(OrderClose(ticket, lots, preis, Slippage, (Handels_Pfeile ? clrOrange : clrNONE))) return true;
         int f = GetLastError();
         Log.Schreib(StringConcatenate("OrderClose Fehler ", IntegerToString(f),
                     " Ticket ", IntegerToString(ticket)));
         if(!LohntWiederholung(f)) break;
         Sleep(RetryWaitMs);
        }
      return false;
     }
   //--- Alle eigenen Positionen schliessen.
   int SchliesseAlle(string grund)
     {
      int n = 0;
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol()      != g_sym) continue;
         if(OrderType() > OP_SELL)       continue;
         if(Schliesse(OrderTicket(), OrderLots())) n++;
        }
      if(n > 0) Log.Schreib(StringConcatenate("Alles geschlossen (", grund, "): ",
                            IntegerToString(n), " Position(en)"));
      return n;
     }
  };
CHandel Handel;

//==================================================================
//  MODUL: STATISTIK
//==================================================================
class CStats
  {
public:
   //--- Einen abgeschlossenen Trade in den Ringpuffer legen.
   void Merke(int ticket, int stufe, int durchgang, int typ, double lots,
              double soll, double ist, datetime auf, datetime zu)
     {
      g_hist[g_histKopf].ticket      = ticket;
      g_hist[g_histKopf].stufe       = stufe;
      g_hist[g_histKopf].durchgang   = durchgang;
      g_hist[g_histKopf].typ         = typ;
      g_hist[g_histKopf].lots        = lots;
      g_hist[g_histKopf].sollRisiko  = soll;
      g_hist[g_histKopf].istErgebnis = ist;
      g_hist[g_histKopf].zeitAuf     = auf;
      g_hist[g_histKopf].zeitZu      = zu;

      g_histKopf = (g_histKopf + 1) % WW_MAX_HIST;
      if(g_histAnz < WW_MAX_HIST) g_histAnz++;

      g_anzTrades++;
      if(ist >= 0.0) { g_anzWins++; g_summeGewinn  += ist; }
      else           { g_anzLoss++; g_summeVerlust += MathAbs(ist); }
     }
   double Winrate()
     {
      if(g_anzTrades <= 0) return 0.0;
      return (double)g_anzWins / (double)g_anzTrades * 100.0;
     }
   //--- Profit Factor = Summe Gewinne / Summe Verluste.
   double ProfitFactor()
     {
      if(g_summeVerlust <= 0.0) return (g_summeGewinn > 0.0 ? 999.99 : 0.0);
      return g_summeGewinn / g_summeVerlust;
     }
   //--- Rueckgang laufend mitschreiben.
   //--- Worauf der Rueckgang gemessen wird. V.11 nahm immer
   //--- AccountEquity(), also das GANZE Konto - auf einem Konto mit
   //--- weiteren EAs war der Wert damit fremdbestimmt, waehrend alle
   //--- anderen Zahlen im selben Block nur eigene Tickets zaehlen.
   //--- Die eigene Kurve ist Startbalance plus eigenes realisiertes
   //--- plus eigenes schwebendes Ergebnis.
   //--- WICHTIG: der Hoechststand muss aus DERSELBEN Quelle stammen.
   //--- Sonst vergliche der EA eine Kontoequity von 85530 mit einer
   //--- Leiterkurve von 1000 und meldete sofort 84530 Rueckgang.
   double DDBasis()
     {
      if(DD_Bezug == DDB_KONTO) return AccountEquity();
      return g_startBalance + g_gesamtPL
           + Handel.FloatingPL_Leiter() + Handel.FloatingPL_Frei();
     }

   //--- Rueckgang GERADE JETZT, gemessen am Hoechststand. Bis V.14
   //--- stand nur der groesste je erreichte im Panel - der sagt nichts
   //--- darueber, wie es im Moment steht.
   double AktDrawdown()
     {
      double dd = g_peakEquity - DDBasis();
      return (dd > 0.0 ? dd : 0.0);
     }
   //--- WORAUF sich der Prozentwert bezieht.
   //---
   //--- Bis V.27 war es immer der Hoechststand, also der KONTOSTAND.
   //--- Bei 1000 Leiterkapital auf einem Konto mit 84000 ergab jeder
   //--- Rueckgang dann 0.0 % - unbrauchbar. Bei DD_Bezug = Leiter ist
   //--- das Leiterkapital der richtige Nenner: 445 von 1000 sind 44.5 %,
   //--- und genau das will man wissen.
   double DDNenner()
     {
      if(DD_Bezug == DDB_KONTO) return g_peakEquity;
      double k = Leiter.KapitalBasis();
      return (k > 0.0 ? k : g_peakEquity);
     }
   //--- V.36: ein Betrag in Prozent derselben Basis wie der Drawdown. Dann
   //--- zeigen "-Gesamt:" und "-Akt.-DD:" beim selben Betrag dieselbe Zahl.
   double ProzentBasis(double betrag)
     {
      double nb = DDNenner();
      return (nb > 0.0 ? betrag / nb * 100.0 : 0.0);
     }
   double AktDrawdownPct()
     {
      double n = DDNenner();
      if(n <= 0.0) return 0.0;
      return AktDrawdown() / n * 100.0;
     }

   void PflegeDrawdown()
     {
      double eq = DDBasis();
      if(eq > g_peakEquity) g_peakEquity = eq;
      double dd = g_peakEquity - eq;
      if(dd > g_maxDD)
        {
         g_maxDD = dd;
         double n = DDNenner();
         g_maxDDPct = (n > 0.0 ? dd / n * 100.0 : 0.0);
        }
     }
   //--- Sharpe-Schaetzung ueber die Ergebnisse der einzelnen Trades.
   //--- Mittelwert geteilt durch Streuung, auf das Jahr hochgerechnet.
   double Sharpe()
     {
      if(g_histAnz < 2) return 0.0;
      double summe = 0.0;
      int i;
      for(i = 0; i < g_histAnz; i++) summe += g_hist[i].istErgebnis;
      double mittel = summe / g_histAnz;

      double quad = 0.0;
      for(i = 0; i < g_histAnz; i++)
        {
         double d = g_hist[i].istErgebnis - mittel;
         quad += d * d;
        }
      double streuung = MathSqrt(quad / (g_histAnz - 1));
      if(streuung <= 0.0) return 0.0;
      //--- Annahme: rund 250 Handelstage. Reine Schaetzgroesse.
      return (mittel / streuung) * MathSqrt(250.0);
     }
   //--- Monatsbericht ins Journal.
   void MonatsBericht()
     {
      if(!Report_Monat || g_histAnz <= 0) return;

      int    mJahr[64];
      int    mMon[64];
      int    mAnz[64];
      int    mWin[64];
      double mPL[64];
      //--- Vorbelegen, sonst meldet der Compiler zu Recht
      //--- "possible use of uninitialized variable".
      ArrayInitialize(mJahr, 0);
      ArrayInitialize(mMon,  0);
      ArrayInitialize(mAnz,  0);
      ArrayInitialize(mWin,  0);
      ArrayInitialize(mPL,   0.0);
      int gruppen = 0;
      int i, k;

      for(i = 0; i < g_histAnz; i++)
        {
         int jahr = TimeYear(g_hist[i].zeitZu);
         int mon  = TimeMonth(g_hist[i].zeitZu);
         int idx  = -1;
         for(k = 0; k < gruppen; k++)
            if(mJahr[k] == jahr && mMon[k] == mon) { idx = k; break; }
         if(idx < 0)
           {
            if(gruppen >= 64) continue;
            idx = gruppen; gruppen++;
            mJahr[idx] = jahr; mMon[idx] = mon;
            mAnz[idx] = 0; mWin[idx] = 0; mPL[idx] = 0.0;
           }
         mAnz[idx]++;
         mPL[idx] += g_hist[i].istErgebnis;
         if(g_hist[i].istErgebnis >= 0.0) mWin[idx]++;
        }

      Log.Schreib("----- MONATSBERICHT -----");
      for(k = 0; k < gruppen; k++)
        {
         double wr = (mAnz[k] > 0 ? (double)mWin[k] / (double)mAnz[k] * 100.0 : 0.0);
         Log.Schreib(StringConcatenate(
            IntegerToString(mJahr[k]), "-",
            (mMon[k] < 10 ? "0" : ""), IntegerToString(mMon[k]),
            " | Trades ", IntegerToString(mAnz[k]),
            " | Treffer ", DoubleToString(wr, 1), "%",
            " | Ergebnis ", DoubleToString(mPL[k], 2)));
        }
      Log.Schreib("-------------------------");
     }
  };
CStats Stats;

//==================================================================
//  MODUL: LEITER-MASCHINE
//  Fuehrt Buch ueber Defizit, Stufe und Durchgang und entscheidet,
//  wann ein Durchgang zu Ende ist.
//
//  WICHTIG: Das Defizit wird in TATSAECHLICH REALISIERTEM Geld
//  gefuehrt - inklusive Spread, Slippage, Kommission und Swap.
//  Nur so bleibt die Rechnung auch bei Teil-Schluessen auf den Cent
//  richtig.
//==================================================================
class CLeiterMaschine
  {
public:
   //--- Stufe und Sollrisiko eines Tickets festhalten, damit ein
   //--- Neustart von MT4 die Zuordnung nicht verliert.
   void MerkeTicket(int ticket, int stufe, double soll, double lots0)
     {
      WW_TSet(ticket, "ST", (double)stufe);
      WW_TSet(ticket, "SO", soll);
      WW_TSet(ticket, "L0", lots0);
      WW_TSet(ticket, "DG", (double)g_durchgang);
     }
   int    TicketStufe(int ticket)     { return (int)WW_TGet(ticket, "ST", 0.0); }
   double TicketSoll(int ticket)      { return WW_TGet(ticket, "SO", 0.0); }
   double TicketLots0(int ticket)     { return WW_TGet(ticket, "L0", 0.0); }
   int    TicketDurchgang(int ticket) { return (int)WW_TGet(ticket, "DG", (double)g_durchgang); }

   //--- Freilaeufer-Kennzeichnung.
   void MarkiereFreilaeufer(int ticket) { WW_TSet(ticket, "FR", 1.0); }
   bool IstFreilaeufer(int ticket)      { return WW_IstFreilaeufer(ticket); }

   void VergissTicket(int ticket)
     {
      string felder[] = {"ST", "SO", "L0", "DG", "FR", "SLP", "TPP", "SFAIL", "SJEN", "OSZ", "SAF", "SAFF"};
      for(int i = 0; i < ArraySize(felder); i++)
        {
         string k = WW_TKey(ticket, felder[i]);
         if(GlobalVariableCheck(k)) GlobalVariableDel(k);
        }
     }

   //--- Puffer oben auf das Defizit.
   //--- Ohne Puffer waere das Ziel genau das Defizit - der Durchgang
   //--- endete dann bei plus minus null. Der Puffer ist der Gewinn.
   double ZielBetrag()
     {
      if(g_defizit <= 0.0) return 0.0;
      switch(PufferArt)
        {
         case PUF_PROZENT: return g_defizit * (1.0 + PufferWert / 100.0);
         case PUF_ZIEL:    return g_defizit + Leiter.Zielgewinn();
        }
      return g_defizit + PufferWert;      // PUF_BETRAG
     }

   //--- V.41: Ziel des Waechters, wenn im Durchgang KEIN Verlust offen ist
   //--- (Waechter_OhneDefizit): nur der Gewinn, den ein Durchgang bringen
   //--- soll. Bei Puffer-Art 2 (Prozent vom Defizit) waere das null - dort
   //--- gilt ebenfalls der Zielgewinn der Leiter.
   double ZielOhneDefizit()
     {
      if(PufferArt == PUF_BETRAG) return PufferWert;
      return Leiter.Zielgewinn();
     }

   //--- Ein Ergebnis verbuchen. pl ist bereits inklusive aller Kosten.
   //--- frei = true heisst Freilaeufer: zaehlt in Gesamt, Tag und
   //--- Statistik, aber nicht in Defizit und Stufenwechsel der Leiter.
   void VerbucheErgebnis(double pl, bool frei = false)
     {
      g_gesamtPL += pl;
      g_tagPL    += pl;
      g_sitzPL   += pl;

      if(frei && !Freilaeufer_ZaehltInsDefizit) return;

      g_zyklusPL += pl;
      g_zyklusTrades++;

      if(pl < 0.0)
        {
         g_defizit += MathAbs(pl);
         g_letzterVerlust = MathAbs(pl);
         g_verlusteSerie++;
         g_zyklusHatteVerlust = true;
        }
      else
        {
         g_defizit -= pl;
         if(g_defizit < 0.0) g_defizit = 0.0;
         g_verlusteSerie = 0;
        }
     }

   //--- Welche Stufe deckt das offene Defizit? Kleinste Stufe, deren
   //--- Gewinn (Betrag x R) das Defizit plus Puffer zurueckholt.
   int StufeFuerDefizit()
     {
      if(g_defizit <= 0.0) return 1;
      double ziel = ZielBetrag();
      for(int i = 1; i <= g_stufenN; i++)
         if(Leiter.Betrag(i) * g_rWert >= ziel) return i;
      return g_stufenN;
     }

   //--- Nach einem vollstaendig geschlossenen Trade die Stufe setzen.
   //--- Wird nur gerufen, wenn keine eigene Position mehr offen ist.
   void RueckeWeiter(bool warGewinn)
     {
      bool zyklusFertig = false;
      bool stufeHalten  = false;   // PlusStop_Regel 1: Stufe bleibt stehen

      //--- Von welcher Stufe aus wird weitergezaehlt? Hat der Nutzer
      //--- die Stufe von Hand verstellt, laufen g_aktStufe und
      //--- g_logischeStufe auseinander. StufenFolge entscheidet.
      //--- Modus 4 vergisst den Ausrutscher und macht dort weiter, wo
      //--- die Leiter ohne ihn stuende. Das Defizit bleibt dabei
      //--- bestehen - es wird nur nicht mehr ueber die Stufe gedeckt.
      if(StufenFolge == SF_LOGISCH || StufenFolge == SF_EINMAL)
         g_aktStufe = g_logischeStufe;

      switch(AutoModus)
        {
         case AM_RESET_WIN:
            if(warGewinn) zyklusFertig = true;
            else          g_aktStufe++;
            break;

         case AM_DURCHLAUF:
            g_aktStufe++;
            if(g_aktStufe > g_stufenN) zyklusFertig = true;
            break;

         case AM_AUSGLEICH:
            if(g_defizit <= 0.0)
               zyklusFertig = true;
            else if(warGewinn && g_letztBuchung > 0.0)
              {
               //--- PLUS-STOPP: im Gewinn geschlossen, das Defizit aber
               //--- nicht ganz gedeckt - SL im Plus oder von Hand zu.
               bool abschreiben = (PlusStop_Regel == PSR_STUFE1) ||
                                  (PlusStop_Regel == PSR_UEBER_VL && g_letztBuchung > g_letzterVerlust);
               if(abschreiben)
                 {
                  Log.Schreib(StringConcatenate("PLUS-STOPP: Gewinn ", DoubleToString(g_letztBuchung, 2),
                              " - Restdefizit ", DoubleToString(g_defizit, 2),
                              " abgeschrieben, zurueck auf Stufe 1 (Regel ",
                              IntegerToString((int)PlusStop_Regel), ")"));
                  zyklusFertig = true;
                 }
               else
                 {
                  //--- Die Stufe bleibt. Ein Treffer hier deckt den Rest
                  //--- sicher: sie war fuer das GANZE Defizit gerechnet.
                  stufeHalten = true;
                  Log.Schreib(StringConcatenate("PLUS-STOPP: Gewinn ", DoubleToString(g_letztBuchung, 2),
                              " - Stufe ", IntegerToString(g_aktStufe), " bleibt, Restdefizit ",
                              DoubleToString(g_defizit, 2), " offen"));
                 }
              }
            else
               g_aktStufe++;
            break;

         case AM_ANTI:
            if(warGewinn) g_aktStufe++;
            else          g_aktStufe = 1;
            break;

         case AM_FEST:
            //--- Die Stufe bleibt, wo sie ist.
            if(g_defizit <= 0.0) zyklusFertig = true;
            break;
        }

      //--- Die Leiter ist zu Ende: das Kapital der Serie ist aufgebraucht.
      if(!zyklusFertig && g_aktStufe > g_stufenN)
        {
         Log.Schreib(StringConcatenate("Letzte Stufe ", IntegerToString(g_stufenN),
                     " verloren - Serie beendet. Defizit ",
                     DoubleToString(g_defizit, 2)));
         zyklusFertig = true;
        }

      //--- Notbremse: zu viele Verluste in Folge.
      if(!zyklusFertig && Schutz_Notbremse_An && g_verlusteSerie >= Schutz_Notbremse_N)
        {
         Log.Schreib(StringConcatenate("Notbremse nach ", IntegerToString(g_verlusteSerie),
                     " Verlusten in Folge - zurueck auf Stufe 1"));
         g_aktStufe = 1;
         g_verlusteSerie = 0;
        }

      if(zyklusFertig) BeendeDurchgang();

      if(g_aktStufe < 1)           g_aktStufe = 1;
      if(g_aktStufe > g_stufenN)   g_aktStufe = g_stufenN;

      //--- Modus 1 und 6: das Defizit bestimmt die Stufe. Damit
      //--- repariert sich ein Fehlklick von selbst - die Leiter sucht
      //--- sich die Stufe, die den Verlust wirklich deckt.
      if(!zyklusFertig && !stufeHalten && g_defizit > 0.0
         && (StufenFolge == SF_DEFIZIT || StufenFolge == SF_NUR_HOEHER))
        {
         int passend = StufeFuerDefizit();

         //--- Modus 6: innerhalb eines Durchgangs geht es nie zurueck.
         //--- Wer das mag, will die einmal erreichte Hoehe halten.
         if(StufenFolge == SF_NUR_HOEHER && passend < g_aktStufe)
            passend = g_aktStufe;

         if(passend != g_aktStufe)
           {
            Log.Schreib(StringConcatenate("Stufe nach Defizit gesetzt: ",
                        IntegerToString(g_aktStufe), " -> ", IntegerToString(passend),
                        " (Defizit ", DoubleToString(g_defizit, 2), ")"));
            g_aktStufe = passend;
           }
        }

      //--- Modus 5: die Hand darf fuehren, aber nicht beliebig weit
      //--- ueber die Rechnung hinaus.
      if(!zyklusFertig && StufenFolge == SF_DECKEL && Max_Stufensprung > 0)
        {
         int grenze = g_logischeStufe + Max_Stufensprung;
         if(grenze > g_stufenN) grenze = g_stufenN;
         if(g_aktStufe > grenze)
           {
            Log.Schreib(StringConcatenate("Deckel greift: Stufe ",
                        IntegerToString(g_aktStufe), " -> ", IntegerToString(grenze)));
            g_aktStufe = grenze;
           }
        }

      g_logischeStufe = g_aktStufe;
     }

   //--- Durchgang abschliessen und die eingestellte Aktion ausfuehren.
   void BeendeDurchgang()
     {
      g_durchgAbg++;
      Log.Schreib(StringConcatenate("Durchgang ", IntegerToString(g_durchgang),
                  " beendet. Ergebnis ", DoubleToString(g_zyklusPL, 2),
                  " | gesamt ", DoubleToString(g_gesamtPL, 2),
                  " | abgeschlossene Durchgaenge ", IntegerToString(g_durchgAbg)));

      //--- Fuer die Anzeige "-Zyklus letzt:" und "-Zyklen ges.:".
      g_zyklusLetzt  = g_zyklusPL;
      g_zyklenSumme += g_zyklusPL;
      //--- Das Kapital aus dem Kontostand wird beim naechsten Einstieg neu uebernommen.
      g_kapLeiter    = 0.0;

      g_durchgang++;
      g_aktStufe   = 1;
      g_defizit    = 0.0;
      g_zyklusPL   = 0.0;
      g_verlusteSerie = 0;
      g_zyklusHatteVerlust = false;
      g_zyklusTrades = 0;
      g_logischeStufe = 1;
      g_zyklusStart  = 0;
      //--- Fuer "Sessions heute": beendete Durchgaenge ueber alle Leitern.
      g_tagDurchgaenge++;

      ZyklusEndeAnwenden();
     }

   //--- Der Durchgang ist gelaufen, es haengt aber noch ein Rest im
   //--- Markt. Der wird zum Freilaeufer: er zaehlt weiter in Gesamt und
   //--- Statistik, blockiert aber weder den naechsten Durchgang noch
   //--- verfaelscht er dessen Defizit.
   //--- Wieviele Freilaeufer stehen schon offen?
   int FreilaeuferAnzahl()
     {
      int k = 0;
      for(int i = 0; i < g_offeneAnz; i++)
         if(IstFreilaeufer(g_offeneTickets[i])) k++;
      return k;
     }
   //--- Den aeltesten Freilaeufer finden (kleinste Eroeffnungszeit).
   int AeltesterFreilaeufer()
     {
      int      best = 0;
      datetime alt  = 0;
      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(!IstFreilaeufer(tk)) continue;
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(alt == 0 || OrderOpenTime() < alt) { alt = OrderOpenTime(); best = tk; }
        }
      return best;
     }
   int GibRestFrei()
     {
      int k = 0;
      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(IstFreilaeufer(tk)) continue;

         //--- Obergrenze: jeder Durchgang kann einen Freilaeufer
         //--- hinterlassen. Ohne Grenze summiert sich das Risiko still.
         if(Freilaeufer_MaxOffen > 0 && FreilaeuferAnzahl() >= Freilaeufer_MaxOffen)
           {
            if(!Freilaeufer_AeltestenSchliessen)
              {
               Log.Schreib(StringConcatenate("Grenze von ",
                           IntegerToString(Freilaeufer_MaxOffen),
                           " Freilaeufern erreicht - T", IntegerToString(tk),
                           " bleibt Teil der Leiter"));
               continue;
              }
            int weg = AeltesterFreilaeufer();
            if(weg > 0 && OrderSelect(weg, SELECT_BY_TICKET))
              {
               Log.Schreib(StringConcatenate("Grenze von ",
                           IntegerToString(Freilaeufer_MaxOffen),
                           " Freilaeufern erreicht - aeltester T",
                           IntegerToString(weg), " wird geschlossen"));
               Handel.Schliesse(weg, OrderLots());
              }
           }

         MarkiereFreilaeufer(tk);
         k++;
         if(OrderSelect(tk, SELECT_BY_TICKET))
            Log.Schreib(StringConcatenate("T", IntegerToString(tk),
                        " laeuft als FREILAEUFER weiter | Stufe ",
                        IntegerToString(TicketStufe(tk)), " | ",
                        DoubleToString(OrderLots(), 2),
                        " Lot - der Durchgang ist bereits gedeckt"));
        }
      return k;
     }

   //--- Die fuenf Aktionen am Zyklus-Ende.
   void ZyklusEndeAnwenden()
     {
      switch(ZyklusEnde)
        {
         case CE_NEUE_RUNDE:
            //--- Nichts weiter zu tun, es geht direkt weiter.
            break;

         case CE_PAUSE:
            SetzePause("Zyklus-Ende Aktion 2: Pause");
            break;

         case CE_STOP_RUNDEN:
            if(g_durchgAbg >= MaxDurchgaenge)
               SetzePause(StringConcatenate("Zyklus-Ende Aktion 3: ",
                          IntegerToString(g_durchgAbg), " Durchgaenge erreicht"));
            break;

         case CE_STOP_GESAMT:
           {
            double grenze = (StopGesamtArt == UNIT_PROZENT
                             ? g_startBalance * StopGesamtWert / 100.0
                             : StopGesamtWert);
            if(g_gesamtPL >= grenze)
               SetzePause(StringConcatenate("Zyklus-Ende Aktion 4: Gesamtprofit ",
                          DoubleToString(g_gesamtPL, 2), " erreicht"));
            break;
           }

         case CE_STOP_TAG:
           {
            //--- V.47: Prozent wahlweise vom Kontostand zu Beginn des Handelstages.
            double basisT = g_startBalance;
            if(StopTag_Bezug == ZB_TAG)
              {
               basisT = g_tagStartBal;
               if(basisT <= 0.0) basisT = AccountBalance() - g_tagPL;
              }
            double grenze = (StopTagArt == UNIT_PROZENT
                             ? basisT * StopTagWert / 100.0
                             : StopTagWert);
            if(g_tagPL >= grenze)
               SetzePause(StringConcatenate("Zyklus-Ende Aktion 5: Tagesprofit ",
                          DoubleToString(g_tagPL, 2), " erreicht"));
            break;
           }
        }
     }

   void SetzePause(string grund)
     {
      g_pause      = true;
      g_pauseGrund = grund;
      Log.Schreib("PAUSE: " + grund);
      g_hinweis      = grund;
      g_hinweisFarbe = Farbe_Warnung;
     }
  };
CLeiterMaschine Maschine;

//==================================================================
//  MODUL: WAECHTER
//  Erkennt geschlossene Trades, fuehrt den Profit-Waechter aus und
//  ueberwacht die Schutzgrenzen.
//==================================================================


class CWaechter
  {
public:
   //--- War dieses Ticket beim letzten Durchlauf schon offen?
   bool WarBekannt(int ticket)
     {
      for(int i = 0; i < g_bekanntAnz; i++)
         if(g_bekannt[i] == ticket) return true;
      return false;
     }
   //--- Ist dieses Ticket jetzt noch offen?
   bool IstOffen(int ticket)
     {
      for(int i = 0; i < g_offeneAnz; i++)
         if(g_offeneTickets[i] == ticket) return true;
      return false;
     }

   //--- Neue Tickets uebernehmen. Das trifft auch den Rest, den MT4
   //--- nach einem Teil-Schluss unter neuer Nummer weiterfuehrt.
   void UebernimmNeue()
     {
      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(Maschine.TicketStufe(tk) > 0) continue;     // schon erfasst

         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         double lots = OrderLots();

         //--- Rest aus einem Teil-Schluss? Dann traegt der Kommentar
         //--- "from #<alte Nummer>". Sollrisiko anteilig uebernehmen.
         int    stufe = g_aktStufe;
         double soll  = Leiter.Betrag(g_aktStufe);
         string kom   = OrderComment();
         int    pos   = StringFind(kom, "from #");
         if(pos >= 0)
           {
            int alt = (int)StringToInteger(StringSubstr(kom, pos + 6));
            if(alt > 0 && Maschine.TicketStufe(alt) > 0)
              {
               stufe = Maschine.TicketStufe(alt);
               double l0 = Maschine.TicketLots0(alt);
               double s0 = Maschine.TicketSoll(alt);
               soll = (l0 > 0.0 ? s0 * lots / l0 : s0);
              }
            //--- War der Vorgaenger schon ein Freilaeufer, bleibt es der Rest.
            if(alt > 0 && Maschine.IstFreilaeufer(alt)) Maschine.MarkiereFreilaeufer(tk);
            //--- V.47: erledigte BE-/Teilprofit-Stufen, 1 R und Startlots erben.
            StufenErbe(alt, tk);
           }
         Maschine.MerkeTicket(tk, stufe, soll, lots);
         //--- SL/TP-Schutz: der Rest aus einem Teil-Schluss erbt die
         //--- gemerkten Kurse des Vorgaengers. Alles andere beginnt mit
         //--- den Kursen, die gerade im Markt stehen.
         double slErbe = 0.0, tpErbe = 0.0;
         if(pos >= 0)
           {
            int altT = (int)StringToInteger(StringSubstr(kom, pos + 6));
            if(altT > 0)
              {
               slErbe = WW_TGet(altT, "SLP", 0.0);
               tpErbe = WW_TGet(altT, "TPP", 0.0);
               //--- V.44: Rest eines Teil-Schlusses sofort freigeben, wenn
               //--- Teil_RestFreigeben an ist - auch beim Teilen von Hand
               //--- im Terminal.
               if(Teil_RestFreigeben) Maschine.MarkiereFreilaeufer(tk);
              }
           }
         if(slErbe > 0.0 || tpErbe > 0.0)
           {
            WW_TSet(tk, "SLP", slErbe);
            WW_TSet(tk, "TPP", tpErbe);
           }
         else SchutzMerke(tk);
         Log.Detail(StringConcatenate("Ticket ", IntegerToString(tk),
                    " uebernommen, Stufe ", IntegerToString(stufe),
                    ", Soll ", DoubleToString(soll, 2),
                    (Maschine.IstFreilaeufer(tk) ? " [FREILAEUFER]" : "")));
        }
     }

   //--- Verschwundene Tickets in der Historie nachschlagen und buchen.
   //--- Gibt true zurueck, wenn mindestens einer verbucht wurde.
   bool PruefeGeschlossene(bool &warGewinn)
     {
      bool etwas = false;       // mindestens ein LEITER-Trade verbucht
      warGewinn  = false;
      double summe = 0.0;

      for(int i = 0; i < g_bekanntAnz; i++)
        {
         int tk = g_bekannt[i];
         if(IstOffen(tk)) continue;

         if(!OrderSelect(tk, SELECT_BY_TICKET, MODE_HISTORY)) continue;
         if(OrderCloseTime() == 0) continue;             // noch nicht wirklich zu

         double pl = OrderProfit() + OrderCommission() + OrderSwap();
         int    st = Maschine.TicketStufe(tk);
         if(st <= 0) st = g_aktStufe;
         double soll = Maschine.TicketSoll(tk);
         int    dg   = Maschine.TicketDurchgang(tk);
         bool   frei = Maschine.IstFreilaeufer(tk);

         Maschine.VerbucheErgebnis(pl, frei);
         Stats.Merke(tk, st, dg, OrderType(), OrderLots(), soll, pl,
                     OrderOpenTime(), OrderCloseTime());

         if(frei)
           {
            Log.Schreib(StringConcatenate(
               "FREILAEUFER ZU T", IntegerToString(tk),
               " | Lots ", DoubleToString(OrderLots(), 2),
               " | Ergebnis ", DoubleToString(pl, 2),
               " | zaehlt nur in Gesamt (", DoubleToString(g_gesamtPL, 2), ")"));
           }
         else
           {
            //--- Nur echte Leiter-Trades fuellen die Soll/Ist-Anzeige.
            g_letztTicket = tk;
            g_letztTyp    = OrderType();
            g_letzteStufe = st;
            g_letztStufeZu = st;
            g_letztLots   = OrderLots();
            g_letztSoll   = soll;
            g_letztIst    = pl;
            g_letztKurs   = OrderClosePrice();
            g_letztGewonnen = (pl >= 0.0);

            Log.Schreib(StringConcatenate(
               "GESCHLOSSEN T", IntegerToString(tk),
               " | Stufe ", IntegerToString(st),
               " | Lots ", DoubleToString(OrderLots(), 2),
               " | Soll ", DoubleToString(-soll, 2),
               " | Ist ", DoubleToString(pl, 2),
               " | Plan ", DoubleToString((pl >= 0.0 ? soll * g_rWert : -soll), 2),
               " | Abweichung ", DoubleToString(pl - (pl >= 0.0 ? soll * g_rWert : -soll), 2),
               " | Defizit ", DoubleToString(g_defizit, 2)));

            summe += pl;
            etwas  = true;
           }

         Maschine.VergissTicket(tk);
        }

      if(etwas)
        {
         warGewinn      = (summe >= 0.0);
         g_letztBuchung = summe;
        }
      return etwas;
     }

   //--- Merkliste auffrischen.
   void MerkeStand()
     {
      g_bekanntAnz = 0;
      for(int i = 0; i < g_offeneAnz && i < 64; i++)
        {
         g_bekannt[g_bekanntAnz] = g_offeneTickets[i];
         g_bekanntAnz++;
        }
     }

   //--- PROFIT-WAECHTER. Laeuft nur, solange etwas offen ist.
   void Profitwaechter()
     {
      if(g_offeneAnz <= 0) return;
      if(TPModus == TPM_NUR_TP) return;

      //--- NUR die Leiter zaehlt. Ein Freilaeufer darf das Ergebnis des
      //--- naechsten Durchgangs nicht verfaelschen.
      double floating = Handel.FloatingPL_Leiter();

      //--- Modus 5 zaehlt das Gesamtergebnis, nicht das Defizit. Hier
      //--- zaehlen ALLE offenen Positionen mit, auch die Freilaeufer -
      //--- es geht ja um den Stand des ganzen Kontos.
      if(TPModus == TPM_GESAMTZIEL)
        {
         double zielG = (GesamtZielArt == UNIT_PROZENT
                         ? g_startBalance * GesamtZielWert / 100.0
                         : GesamtZielWert);
         double alles = Handel.FloatingPL();
         if(zielG > 0.0 && (g_gesamtPL + alles) >= zielG)
           {
            Log.Schreib(StringConcatenate("Waechter Modus 5: Gesamtziel ",
                        DoubleToString(zielG, 2), " erreicht (",
                        DoubleToString(g_gesamtPL + alles, 2), ") - alles zu"));
            Handel.SchliesseAlle("Gesamtziel");
           }
         return;
        }

      //--- Die Modi 1 bis 3 arbeiten nur auf der Leiter und brauchen
      //--- ein offenes Defizit - seit V.41 wahlweise auch ohne.
      if(Handel.LeiterAnzahl() <= 0) return;
      double ziel = 0.0;
      if(g_defizit > 0.0)           ziel = Maschine.ZielBetrag();
      else if(Waechter_OhneDefizit) ziel = Maschine.ZielOhneDefizit();
      if(ziel <= 0.0) return;

      //--- V.41: nicht schon beim Ziel ausloesen, sondern erst, wenn der
      //--- schwebende Gewinn das Ziel um Waechter_AufschlagPct uebersteigt.
      //--- Gesichert wird trotzdem nur das Ziel - der Aufschlag ist genau
      //--- der Teil, der als Freilaeufer weiterlaeuft.
      double aufPct = Waechter_AufschlagPct;
      if(aufPct < 0.0) aufPct = 0.0;
      double ausloesen = ziel * (1.0 + aufPct / 100.0);
      if(floating < ausloesen) return;

      //--- MODUS 1 - wie der Manager: alles zu, Durchgang fertig.
      if(TPModus == TPM_ALLES_DECK)
        {
         Log.Schreib(StringConcatenate("Waechter Modus 1: Defizit ",
                     DoubleToString(g_defizit, 2), " + Puffer = Ziel ",
                     DoubleToString(ziel, 2), " + ", DoubleToString(aufPct, 0), "% erreicht bei ",
                     DoubleToString(floating, 2), " - alles zu"));
         SchliesseLeiter();
         return;
        }

      //--- Modus 2 und 3: nur so viel schliessen, wie zur Deckung noetig.
      double anteil = ziel / floating;               // 0 .. 1
      if(anteil > 1.0) anteil = 1.0;

      if(TPModus == TPM_TEIL_CAP)
        {
         double deckel = TeilMaxProzent / 100.0;
         if(deckel <= 0.0) return;
         if(anteil > deckel) anteil = deckel;        // spaeter erneut versuchen
        }

      TeilSchluss(anteil, ziel, floating);
     }

   //--- SICHERUNG DER LAUFENDEN STUFE.
   //---
   //--- Basis ist der letzte Verlust oder das ganze Defizit des Durchgangs.
   //---   Modus 2: schliessen, sobald der schwebende Gewinn Basis + Aufschlag
   //---            erreicht.
   //---   Modus 3: ab Basis + Sicherung_AbPct den SL so weit ziehen, dass ein
   //---            Stopp Basis + Aufschlag bringt. Der Trade laeuft weiter zum
   //---            TP - wird er ausgestoppt, ist der Verlust trotzdem gedeckt.
   //--- Schliesst die Stufe dabei mit weniger als dem ganzen Defizit, greift
   //--- danach PlusStop_Regel.
   void Sicherung()
     {
      if(Sicherung_Modus == SICH_AUS) return;
      if(Handel.LeiterAnzahl() <= 0) return;
      if(!g_zyklusHatteVerlust) return;
      double basis = (Sicherung_Basis == SIB_LETZTER ? g_letzterVerlust : g_defizit);
      if(basis <= 0.0) return;

      double ziel     = basis * (1.0 + Sicherung_AufschlagPct / 100.0);
      double floating = Handel.FloatingPL_Leiter();

      if(Sicherung_Modus == SICH_SCHLIESSEN)
        {
         if(floating < ziel) return;
         Log.Schreib(StringConcatenate("SICHERUNG: Gewinn ", DoubleToString(floating, 2),
                     " erreicht ", (Sicherung_Basis == SIB_LETZTER ? "letzten Verlust " : "Defizit "),
                     DoubleToString(basis, 2), " + ", DoubleToString(Sicherung_AufschlagPct, 1),
                     "% = ", DoubleToString(ziel, 2), " - Leiter wird geschlossen"));
         SchliesseLeiter();
         return;
        }

      //--- Modus 3: SL nachziehen.
      double ab = basis * (1.0 + Sicherung_AbPct / 100.0);
      if(floating < ab) return;
      double tv = MarketInfo(g_sym, MODE_TICKVALUE);
      double ts = MarketInfo(g_sym, MODE_TICKSIZE);
      if(tv <= 0.0 || ts <= 0.0) return;
      double pip     = Sym.PipSize();
      double minAbst = MathMax(Sicherung_MinAbstandPips * pip, Sym.StopLevelPreis());
      int    dig     = (int)MarketInfo(g_sym, MODE_DIGITS);

      double lotsGes = 0.0;
      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk0 = g_offeneTickets[i];
         if(Maschine.IstFreilaeufer(tk0)) continue;
         if(OrderSelect(tk0, SELECT_BY_TICKET)) lotsGes += OrderLots();
        }
      if(lotsGes <= 0.0) return;

      for(int j = 0; j < g_offeneAnz; j++)
        {
         int tk = g_offeneTickets[j];
         if(Maschine.IstFreilaeufer(tk)) continue;
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         int typ = OrderType();
         if(typ != OP_BUY && typ != OP_SELL) continue;

         //--- Welche Kursstrecke bringt diesem Ticket seinen Anteil am Ziel?
         //--- Kommission und Swap sind meist negativ und muessen mit herein.
         double lots    = OrderLots();
         double anteil  = ziel * lots / lotsGes;
         double kosten  = OrderCommission() + OrderSwap();
         double geldJe  = lots * tv / ts;
         if(geldJe <= 0.0) continue;
         double strecke = (anteil - kosten) / geldJe;
         double open    = OrderOpenPrice();
         double slNeu   = NormalizeDouble(typ == OP_BUY ? open + strecke : open - strecke, dig);
         double kurs    = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID) : MarketInfo(g_sym, MODE_ASK));

         //--- Zu nah am Kurs? Dann spaeter, wenn er weiter gelaufen ist.
         if(typ == OP_BUY  && slNeu > kurs - minAbst) continue;
         if(typ == OP_SELL && slNeu < kurs + minAbst) continue;

         //--- Nur enger ziehen, nie zurueck.
         double slAlt  = OrderStopLoss();
         bool   besser = (slAlt <= 0.0) ||
                         (typ == OP_BUY ? slNeu > slAlt + pip * 0.5 : slNeu < slAlt - pip * 0.5);
         if(!besser) continue;

         double tpAlt = OrderTakeProfit();
         if(Handel.SetzePreise(tk, slNeu, tpAlt))
           {
            //--- Der EA hat den SL selbst gesetzt - der SL-Schutz soll ihn
            //--- nicht wieder zurueckholen.
            SchutzMerke(tk);
            Log.Schreib(StringConcatenate("SICHERUNG: T", IntegerToString(tk), " SL auf ",
                        DoubleToString(slNeu, dig), " gezogen - ein Stopp bringt ",
                        DoubleToString(anteil, 2), " (Basis ", DoubleToString(basis, 2), " + ",
                        DoubleToString(Sicherung_AufschlagPct, 1), "%)"));
           }
        }
     }

   //--- NACHBUCHEN NACH DEM NEUSTART.
   //--- Tickets dieser Leiter, die geschlossen wurden, waehrend der EA
   //--- NICHT lief, stehen in keiner Merkliste - sie wuerden nie verbucht,
   //--- die Leiter bliebe auf ihrer Stufe stehen. Ihre Merkdaten (Stufe,
   //--- Soll) liegen aber noch als GlobalVariable. Solche Tickets kommen
   //--- auf die Merkliste, der naechste Takt bucht sie wie jede andere
   //--- Schliessung.
   void NachbuchenAnmelden()
     {
      if(g_eaStart <= 0) return;
      int dazu = 0;
      for(int i = OrdersHistoryTotal() - 1; i >= 0 && g_bekanntAnz < 64; i--)
        {
         if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY)) continue;
         if(OrderMagicNumber() != g_magicAkt) continue;
         if(OrderSymbol() != g_sym) continue;
         int typ = OrderType();
         if(typ != OP_BUY && typ != OP_SELL) continue;
         if(OrderCloseTime() < g_eaStart) continue;
         int tk = OrderTicket();
         if(Maschine.TicketStufe(tk) <= 0) continue;   // schon verbucht oder nie von uns
         if(WarBekannt(tk)) continue;
         g_bekannt[g_bekanntAnz] = tk;
         g_bekanntAnz++;
         dazu++;
        }
      if(dazu > 0)
         Log.Schreib(StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), ": ",
                     IntegerToString(dazu), " Schliessung(en) aus der Zeit ohne EA werden nachgebucht"));
     }

   //--- Alle Leiter-Positionen schliessen (Freilaeufer bleiben unberuehrt).
   void SchliesseLeiter()
     {
      for(int i = g_offeneAnz - 1; i >= 0; i--)
        {
         int tk = g_offeneTickets[i];
         if(Maschine.IstFreilaeufer(tk)) continue;
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(OrderCloseTime() != 0) continue;
         Handel.Schliesse(tk, OrderLots());
        }
     }

   //--- Anteilig ueber die Leiter-Positionen schliessen.
   //--- Ist Waechter_ZyklusEndeBeiZiel an, gilt der Durchgang danach als
   //--- beendet - auch wenn nur ein Teil geschlossen wurde. Der Rest
   //--- laeuft dann als Freilaeufer weiter und zaehlt nicht mehr mit.
   void TeilSchluss(double anteil, double ziel, double floating)
     {
      if(anteil <= 0.0) return;
      bool etwasGeschlossen = false;

      for(int i = g_offeneAnz - 1; i >= 0; i--)
        {
         int tk = g_offeneTickets[i];
         if(Maschine.IstFreilaeufer(tk)) continue;
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(OrderCloseTime() != 0) continue;

         //--- Lots VOR dem Schliessen merken: danach zeigt der
         //--- Auswahl-Kontext nicht mehr sicher auf dieses Ticket.
         double vollLots = OrderLots();
         double minL     = Sym.MinLot();
         if(minL <= 0.0) minL = Sym.LotStep();
         bool   ganz = false;
         double teil = 0.0;

         if(anteil >= 0.999)
           {
            //--- Volle Deckung: da geht ohnehin alles zu.
            teil = vollLots;
            ganz = true;
           }
         else if(vollLots < 2.0 * minL - 0.0000001)
           {
            //--- Teilen geht nur, wenn BEIDE Haelften fuer sich das
            //--- Mindest-Lot erreichen. Bei MinLot 0.01 braucht es also
            //--- mindestens 0.02. V.11 pruefte das nicht und lief bei
            //--- Brokern mit MinLot 0.1 und Schrittweite 0.01 in
            //--- Fehler 131 - und im naechsten Takt gleich wieder.
            if(Teil_RestZuKlein == RK_GANZ) { teil = vollLots; ganz = true; }
            else
              {
               Log.Detail(StringConcatenate("Teil-Schluss nicht moeglich: T",
                          IntegerToString(tk), " hat ", DoubleToString(vollLots, 2),
                          " Lot, zum Teilen braucht es ",
                          DoubleToString(2.0 * minL, 2)));
               continue;
              }
           }
         else
           {
            teil = Sym.NormLot(vollLots * anteil);
            if(teil < minL - 0.0000001)
              {
               //--- Zu wenig: auf das Mindest-Lot anheben. Dann wird
               //--- MEHR geschlossen als noetig - die Leiter bekommt
               //--- mehr, der Freilaeufer weniger. Unkritisch.
               teil = minL;
               Log.Schreib(StringConcatenate("Teil-Schluss auf Mindest-Lot ",
                           DoubleToString(minL, 2), " angehoben (gerechnet: ",
                           DoubleToString(vollLots * anteil, 3), ") | T",
                           IntegerToString(tk)));
              }
            if(vollLots - teil < minL - 0.0000001)
              {
               //--- Der Rest waere zu klein. Entweder ganz schliessen
               //--- oder so kuerzen, dass genau ein Mindest-Lot steht -
               //--- dann ist das Defizit NICHT gedeckt und der Waechter
               //--- laeuft weiter.
               if(Teil_RestZuKlein == RK_GANZ) { teil = vollLots; ganz = true; }
               else
                 {
                  teil = Sym.NormLot(vollLots - minL);
                  Log.Schreib(StringConcatenate("Teil-Schluss auf ",
                              DoubleToString(teil, 2), " gekuerzt, damit ",
                              DoubleToString(minL, 2),
                              " Lot stehen bleiben - Deckung noch nicht erreicht | T",
                              IntegerToString(tk)));
                 }
              }
           }

         if(teil < minL - 0.0000001) continue;
         if(teil >= vollLots) { teil = vollLots; ganz = true; }

         if(Handel.Schliesse(tk, teil))
           {
            etwasGeschlossen = true;
            Log.Schreib(StringConcatenate("Waechter Modus ", IntegerToString((int)TPModus),
                        ": Teil-Schluss ", DoubleToString(teil, 2), " von ",
                        DoubleToString(vollLots, 2), " Lot | T", IntegerToString(tk),
                        " | Ziel ", DoubleToString(ziel, 2),
                        " | schwebend ", DoubleToString(floating, 2),
                        (ganz ? " | Position ganz zu" : " | Rest laeuft weiter")));
           }
        }

      //--- Ob der Durchgang damit zu Ende ist, entscheidet NICHT dieser
      //--- Schluss, sondern die Defizit-Buchhaltung im naechsten Takt.
      //--- Bei Modus 3 (gedeckelt) reicht ein Teil-Schluss oft nicht aus -
      //--- dann laeuft der Waechter einfach weiter, bis es passt.
      if(etwasGeschlossen) Log.Detail("Teil-Schluss durch, Buchung folgt im naechsten Takt");
     }

   //--- OVERSHOOT-SCHUTZ nach dem Vorbild des Managers V.241.
   //---
   //--- Steht der Kurs hinter dem SL - weil ein Gap ihn uebersprungen hat
   //--- oder der SL beim Broker fehlt -, gilt eine Gnadenfrist: kommt der
   //--- Kurs zurueck, beginnt sie neu, steht er danach noch dahinter, wird
   //--- geschlossen. Die harte Notbremse schliesst dagegen SOFORT.
   //--- Bezug ist der gemerkte SL aus dem SL-Schutz, sonst der beim Broker.
   void OvershootSchutz()
     {
      if(!Overshoot_An || g_offeneAnz <= 0) return;
      double pip = Sym.PipSize();

      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(OrderCloseTime() != 0) continue;
         int typ = OrderType();
         if(typ != OP_BUY && typ != OP_SELL) continue;

         double sl = WW_TGet(tk, "SLP", 0.0);
         if(sl <= 0.0) sl = OrderStopLoss();
         if(sl <= 0.0) continue;

         double open = OrderOpenPrice();
         double r1   = MathAbs(open - sl);
         double kurs = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID) : MarketInfo(g_sym, MODE_ASK));
         double weg  = (typ == OP_BUY ? open - kurs : kurs - open);

         //--- 1. Harte Notbremse.
         if(Overshoot_Hart_An)
           {
            double hart = (Overshoot_HartArt == OSH_R ? r1 * Overshoot_HartR : Overshoot_HartPips * pip);
            if(hart > 0.0 && weg >= hart)
              {
               Log.Schreib(StringConcatenate("OVERSHOOT-NOTBREMSE: T", IntegerToString(tk),
                           " liegt ", DoubleToString(weg / pip, 1), " Pips gegen den Einstieg (Grenze ",
                           DoubleToString(hart / pip, 1), ") - Zwangsschluss"));
               Handel.Schliesse(tk, OrderLots());
               continue;
              }
           }

         //--- 2. Gnadenfrist hinter dem SL.
         bool jenseits = (typ == OP_BUY ? kurs <= sl : kurs >= sl);
         datetime seit = (datetime)(long)WW_TGet(tk, "OSZ", 0.0);
         if(!jenseits)
           {
            if(seit > 0)
              {
               WW_TSet(tk, "OSZ", 0.0);
               Log.Schreib(StringConcatenate("OVERSHOOT: T", IntegerToString(tk),
                           " wieder vor dem SL - Gnadenfrist beendet"));
              }
            continue;
           }
         if(seit <= 0)
           {
            WW_TSet(tk, "OSZ", (double)TimeCurrent());
            Log.Schreib(StringConcatenate("OVERSHOOT: T", IntegerToString(tk),
                        " Kurs hinter dem SL ", DoubleToString(sl, g_digits),
                        " - Gnadenfrist ", IntegerToString(Overshoot_GnadeSek), " s beginnt"));
            continue;
           }
         if(TimeCurrent() - seit >= Overshoot_GnadeSek)
           {
            Log.Schreib(StringConcatenate("OVERSHOOT: T", IntegerToString(tk), " nach ",
                        IntegerToString(Overshoot_GnadeSek), " s noch hinter dem SL - Zwangsschluss"));
            Handel.Schliesse(tk, OrderLots());
           }
        }
     }

   //--- Kapital-Stop und Tagesverlust.
   void SchutzGrenzen()
     {
      if(g_pause) return;

      if(Schutz_KapitalStop_An)
        {
         double grenze = Leiter.StopLossNiveau();
         if(grenze > 0.0 && AccountEquity() <= grenze)
           {
            Handel.SchliesseAlle("Kapital-Stop");
            Maschine.SetzePause(StringConcatenate("Kapital-Stop: Equity ",
                                DoubleToString(AccountEquity(), 2), " unter ",
                                DoubleToString(grenze, 2)));
            return;
           }
        }

      if(Schutz_TagesVerlust_An)
        {
         double grenze = (Schutz_TagesVerlust_Art == UNIT_PROZENT
                          ? g_startBalance * Schutz_TagesVerlust_Wert / 100.0
                          : Schutz_TagesVerlust_Wert);
         if(grenze > 0.0 && g_tagPL <= -grenze)
           {
            Handel.SchliesseAlle("Tagesverlust-Grenze");
            Maschine.SetzePause(StringConcatenate("Tagesverlust ",
                                DoubleToString(g_tagPL, 2), " erreicht"));
           }
        }
     }

   //--- Tageswechsel: Tageszaehler zuruecksetzen.
   void PruefeTagesWechsel()
     {
      datetime heute = iTime(g_sym, PERIOD_D1, 0);
      if(heute == 0) heute = TimeCurrent() - (TimeCurrent() % 86400);
      if(g_tagStempel == heute) return;

      if(g_tagStempel != 0)
        {
         Log.Schreib(StringConcatenate("Neuer Handelstag. Ergebnis gestern: ",
                     DoubleToString(g_tagPL, 2)));
         //--- Eine Pause, die nur am Tag hing, wird aufgehoben: Tagesverlust
         //--- wie bisher, seit V.47 auch das Tagesziel (Zyklus-Ende Aktion 5).
         //--- Bis V.46 blieb die Tagesziel-Pause fuer immer stehen.
         bool tagesPause = (StringFind(g_pauseGrund, "Tagesverlust") >= 0
                            || StringFind(g_pauseGrund, "Aktion 5") >= 0);
         if(g_pause && tagesPause && Tagesstop_AutoWeiter)
           {
            g_pause = false;
            g_pauseGrund = "";
            Log.Schreib("Tages-Pause aufgehoben - neuer Handelstag");
           }
        }
      g_tagStempel = heute;
      g_tagPL      = 0.0;
      g_tagStartBal = AccountBalance();   // V.47: Bezug fuer Tagesziele in Prozent
      g_tagDurchgaenge = 0;
     }
  };
CWaechter Waechter;

//==================================================================
//  EINSTIEG AUSLOESEN
//==================================================================

//--- Prueft alles, was gegen einen Einstieg spricht.
//--- nurSpread wird true, wenn ALLES andere passt und einzig der
//--- Spread ueber der Grenze liegt. Nur dann lohnt das Vormerken -
//--- bei gesperrtem Handel oder laufender Position waere Warten
//--- sinnlos.
bool DarfEinsteigen(string &grund, bool &nurSpread)
  {
   grund = "";
   nurSpread = false;
   if(!g_initOK)                      { grund = "EA nicht bereit";            return false; }
   if(!g_handelAn)                    { grund = "Handel ueber den ON-Knopf ausgeschaltet"; return false; }
   if(g_pause)                        { grund = "EA pausiert: " + g_pauseGrund; return false; }
   if(!IsTradeAllowed())              { grund = "Handel im Terminal gesperrt"; return false; }
   if(IsTradeContextBusy())           { grund = "Handelskanal belegt";         return false; }
   if(Handel.LeiterAnzahl() > 0)      { grund = StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), " hat schon eine offene Position"); return false; }
   if(g_limitTk > 0)                  { grund = StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), ": Limit-Auftrag liegt schon"); return false; }

   double spGrenze = Sym.SpreadGrenze();
   if(spGrenze > 0.0 && (double)Sym.Spread() > spGrenze)
     {
      grund = StringConcatenate("Spread ", IntegerToString(Sym.Spread()),
              " ueber Grenze ", DoubleToString(spGrenze, 0),
              " (", Sym.SpreadPresetText(), ")");
      nurSpread = true;
      return false;
     }
   if(Leiter.Betrag(g_aktStufe) <= 0.0)
     {
      grund = StringConcatenate("Stufe ", IntegerToString(g_aktStufe), " hat keinen Betrag");
      return false;
     }
   return true;
  }

//--- Einen Trade der aktuellen Stufe eroeffnen.
bool OeffneStufe(int typ)
  {
   string grund;
   bool   nurSpread = false;
   if(!DarfEinsteigen(grund, nurSpread))
     {
      g_hinweis      = grund;
      g_hinweisFarbe = Farbe_Warnung;
      Log.Schreib("Einstieg abgelehnt: " + grund);
      return false;
     }

   double betrag = Leiter.Betrag(g_aktStufe);
   double slDist = Markt.SL_Distanz(typ);
   if(slDist <= 0.0)
     {
      g_hinweis      = "SL-Abstand ist 0 - ATR pruefen";
      g_hinweisFarbe = Farbe_Minus;
      Log.Schreib(g_hinweis);
      return false;
     }

   string meldung;
   double lots = Markt.BerechneLot(betrag, slDist, meldung);
   if(meldung != "") Log.Schreib("Lot-Hinweis: " + meldung);

   if(lots <= 0.0)
     {
      g_hinweis      = (meldung != "" ? meldung : "Lot konnte nicht bestimmt werden");
      g_hinweisFarbe = Farbe_Minus;
      return false;
     }

   double tpDist = Markt.TP_Distanz(slDist);
   int ticket = Handel.Eroeffne(typ, lots, slDist, tpDist, g_aktStufe);
   if(ticket <= 0)
     {
      g_hinweis      = "Order wurde vom Broker abgelehnt";
      g_hinweisFarbe = Farbe_Minus;
      return false;
     }

   Maschine.MerkeTicket(ticket, g_aktStufe, betrag, lots);
   SchutzMerke(ticket);
   g_letzteStufe    = g_aktStufe;
   g_letzteRichtung = typ;
   //--- Startzeit dieses Durchgangs, fuer Rueckfrage und Anzeige.
   if(g_zyklusStart == 0)
     {
      g_zyklusStart = TimeCurrent();
      //--- Kapital aus dem Kontostand fuer diesen Durchgang einfrieren.
      if(Kapital_Quelle == KQ_KONTO && g_kapLeiter <= 0.0)
         g_kapLeiter = Leiter.KapitalLive();
     }

   Log.Schreib(StringConcatenate(
      "EROEFFNET T", IntegerToString(ticket),
      " | ", (typ == OP_BUY ? "BUY" : "SELL"),
      " | Stufe ", IntegerToString(g_aktStufe), "/", IntegerToString(g_stufenN),
      " | Durchgang ", IntegerToString(g_durchgang),
      " | Risiko ", DoubleToString(betrag, 2),
      " | Lots ", DoubleToString(lots, 2),
      " | SL ", DoubleToString(slDist / Sym.PipSize(), 1), "P",
      " | TP ", DoubleToString(tpDist / Sym.PipSize(), 1), "P",
      " | Defizit ", DoubleToString(g_defizit, 2)));

   //--- V.38: mit Leiter, Richtung und Symbol, im Stil der Schliess-Meldung:
   //--- Leiter 2, Stufe 1-(LONG-BTCUSD-eroeffnet 0.03-Lot)
   g_hinweis      = StringConcatenate(
                    (SlotsAktiv() > 1 ? "Leiter " + IntegerToString(g_slotAkt + 1) + ", " : ""),
                    "Stufe ", IntegerToString(g_aktStufe), "-(", RichtungTxt(typ), "-", g_sym,
                    "-eroeffnet ", DoubleToString(lots, 2), "-Lot)");
   g_hinweisFarbe = Farbe_Plus;
   //--- V.38: die neue Position SOFORT erfassen. Bis V.37 kannte der EA sie
   //--- erst beim naechsten Verwaltungslauf - der Leiter-Knopf blieb so lange
   //--- grau, in V.31 ohne Timer sogar bis zum naechsten Tick.
   Handel.SammleOffene();
   Waechter.UebernimmNeue();
   Zustand.Speichere();
   return true;
  }

//==================================================================
//  CHART-GRAFIK AUS DEM MANAGER V.241
//  EMA-/MA-Linien, Kursmarken, Signalpfeile 5/8/13, R-Level-Linien,
//  Liquidity Sweeps, Extrempunkte und das OsMA-Feld. Der Quelltext ist
//  aus dem Manager uebernommen; Objektnamen beginnen mit WWG_, damit ein
//  daneben laufender Manager nicht in die Quere kommt.
//==================================================================
double GetPipSize(string symbol){ int d=(int)MarketInfo(symbol,MODE_DIGITS); double p=MarketInfo(symbol,MODE_POINT); return (d==5||d==3)?p*10.0:p; }

double ATR_TrueRange(string sym,int tf,int shift){ double h=iHigh(sym,tf,shift); double l=iLow(sym,tf,shift); double pc=iClose(sym,tf,shift+1); return MathMax(h-l,MathMax(MathAbs(h-pc),MathAbs(l-pc))); }

//--- Die reine Rechnung, ohne jede Frage nach Freigaben. Getrennt, damit die
//--- Anzeige denselben Wert bekommen kann wie die Berechnung - und zwar exakt
//--- denselben, nicht einen zweiten, der irgendwann auseinanderlaeuft.
double ATR_Compute(string sym,int tf,int period,int smooth)
  {
   int per=period; if(per<1)per=1;
   int bars=iBars(sym,tf);
   if(bars<per+3)return 0.0;
   if(smooth==0)return iATR(sym,tf,per,1);
   if(smooth==1){double s=0;for(int i=1;i<=per;i++)s+=ATR_TrueRange(sym,tf,i);return s/per;}
   int need=per*3; if(bars<need+3)need=bars-3; if(need<per)return 0.0;
   double seed=0; for(int j=need;j>need-per;j--)seed+=ATR_TrueRange(sym,tf,j); seed/=per;
   double k=2.0/(per+1.0); double ema=seed;
   for(int b2=need-per;b2>=1;b2--)ema=ATR_TrueRange(sym,tf,b2)*k+ema*(1.0-k);
   return ema;
  }

string ATR_TfToString(int tf)
  {
   switch(tf){case 1:return "M1";case 5:return "M5";case 15:return "M15";case 30:return "M30";case 60:return "H1";case 240:return "H4";case 1440:return "D1";case 10080:return "W1";case 43200:return "MN1";}
   return "TF"+IntegerToString(tf);
  }

string MA_LineName(int idx){return "WWG_MA_L"+IntegerToString(idx+1);}

string MA_TextName(int idx){return "WWG_MA_T"+IntegerToString(idx+1);}

string MA_SegName(int idx,int k){return "WWG_MA_S"+IntegerToString(idx+1)+"_"+IntegerToString(k);}

string MA_MethodText(int m)
  {
   if(m==(int)MODE_SMA)return "SMA";
   if(m==(int)MODE_EMA)return "EMA";
   if(m==(int)MODE_SMMA)return "SMMA";
   if(m==(int)MODE_LWMA)return "LWMA";
   return "MA";
  }

string MA_TfText(int tf)
  {
   if(tf<=0)return "Chart";
   return ATR_TfToString(tf);
  }

//+------------------------------------------------------------------+
//| EMA-PRESETS DES WEALTHWARRIORS-EA                                 |
//| Preset 1 bis 4 kommen aus festen Tabellen, Preset 5 aus den       |
//| Eingaben MA01 bis MA10 wie im Manager. Linie 11 (idx 10) ist die  |
//| Handels-EMA, wenn sie im Preset fehlt.                            |
//+------------------------------------------------------------------+
int EMA_PresetPeriode(int preset, int idx)
  {
   int p2[3]  = {5, 8, 13};
   int p3[3]  = {21, 50, 200};
   int p4[10] = {5, 8, 13, 21, 34, 55, 89, 144, 233, 377};
   if(preset == 1) return (idx == 0 ? EMA_Periode : 0);
   if(preset == 2) return (idx < 3 ? p2[idx] : 0);
   if(preset == 3) return (idx < 3 ? p3[idx] : 0);
   if(preset == 4) return (idx < 10 ? p4[idx] : 0);
   return 0;
  }

color EMA_PresetFarbe(int preset, int idx)
  {
   color c2[3]  = {C'239,83,80', C'65,105,225', C'147,112,219'};
   color c3[3]  = {clrYellow, clrDarkGray, clrOrange};
   color c4[10] = {C'239,83,80', C'65,105,225', C'147,112,219', clrYellow, clrTurquoise,
                   clrDarkGray, clrMediumSeaGreen, clrSienna, clrOrange, clrHotPink};
   if(preset == 1) return EMA_Farbe;
   if(preset == 2 && idx < 3)  return c2[idx];
   if(preset == 3 && idx < 3)  return c3[idx];
   if(preset == 4 && idx < 10) return c4[idx];
   return clrWhite;
  }

bool EMA_PresetHatHandel(int preset)
  {
   for(int i = 0; i < 10; i++)
      if(EMA_PresetPeriode(preset, i) == EMA_Periode) return true;
   return false;
  }

//--- Einstellungen einer Linie. Preset 5 fragt die Eingaben des Managers.
void MA_GetConfig(int idx,bool &act,int &tf,int &per,int &meth,int &ap,bool &dyn,color &cAbove,color &cBelow,int &w,int &st)
  {
   int pr = g_emaPreset;
   if(pr == 5)
     {
      if(idx < 10) MA_GetConfigSlot(idx,act,tf,per,meth,ap,dyn,cAbove,cBelow,w,st);
      else { act=false;tf=0;per=14;meth=(int)MODE_EMA;ap=(int)PRICE_CLOSE;dyn=false;cAbove=clrWhite;cBelow=clrWhite;w=1;st=(int)STYLE_SOLID; }
      return;
     }
   act = false;
   tf  = (EMA_Zeit == ATF_CHART ? 0 : (int)EMA_Zeit);
   per = 14; meth = (int)EMA_Methode; ap = (int)EMA_Preis;
   dyn = false; cAbove = clrWhite; cBelow = clrWhite;
   w = EMA_Breite; st = (int)STYLE_SOLID;
   if(idx < 10)
     {
      per = EMA_PresetPeriode(pr, idx);
      if(per < 1) return;
      act    = true;
      cAbove = EMA_PresetFarbe(pr, idx);
      cBelow = cAbove;
     }
   else
     {
      //--- Linie 11: die Handels-EMA, wenn das Preset sie nicht enthaelt.
      if(!EMA_HandelZeigen || EMA_PresetHatHandel(pr)) return;
      per = EMA_Periode;
      if(per < 1) return;
      act = true; cAbove = EMA_Farbe; cBelow = EMA_Farbe;
     }
   if(EMA_Farbmodus == EF_KURS) { dyn = true; cAbove = EMA_FarbeUeber; cBelow = EMA_FarbeUnter; }
  }

void MA_GetConfigSlot(int idx,bool &act,int &tf,int &per,int &meth,int &ap,bool &dyn,color &cAbove,color &cBelow,int &w,int &st)
  {
   act=false;tf=0;per=14;meth=(int)MODE_EMA;ap=(int)PRICE_CLOSE;dyn=true;cAbove=clrLimeGreen;cBelow=clrCrimson;w=1;st=(int)STYLE_SOLID;
   if(idx==0){act=MA01_Active;tf=(int)MA01_Timeframe;per=MA01_Period;meth=(int)MA01_Method;ap=(int)MA01_AppliedPrice;dyn=MA01_DynamicColor;cAbove=MA01_ColorAbove;cBelow=MA01_ColorBelow;w=MA01_Width;st=(int)MA01_Style;}
   else if(idx==1){act=MA02_Active;tf=(int)MA02_Timeframe;per=MA02_Period;meth=(int)MA02_Method;ap=(int)MA02_AppliedPrice;dyn=MA02_DynamicColor;cAbove=MA02_ColorAbove;cBelow=MA02_ColorBelow;w=MA02_Width;st=(int)MA02_Style;}
   else if(idx==2){act=MA03_Active;tf=(int)MA03_Timeframe;per=MA03_Period;meth=(int)MA03_Method;ap=(int)MA03_AppliedPrice;dyn=MA03_DynamicColor;cAbove=MA03_ColorAbove;cBelow=MA03_ColorBelow;w=MA03_Width;st=(int)MA03_Style;}
   else if(idx==3){act=MA04_Active;tf=(int)MA04_Timeframe;per=MA04_Period;meth=(int)MA04_Method;ap=(int)MA04_AppliedPrice;dyn=MA04_DynamicColor;cAbove=MA04_ColorAbove;cBelow=MA04_ColorBelow;w=MA04_Width;st=(int)MA04_Style;}
   else if(idx==4){act=MA05_Active;tf=(int)MA05_Timeframe;per=MA05_Period;meth=(int)MA05_Method;ap=(int)MA05_AppliedPrice;dyn=MA05_DynamicColor;cAbove=MA05_ColorAbove;cBelow=MA05_ColorBelow;w=MA05_Width;st=(int)MA05_Style;}
   else if(idx==5){act=MA06_Active;tf=(int)MA06_Timeframe;per=MA06_Period;meth=(int)MA06_Method;ap=(int)MA06_AppliedPrice;dyn=MA06_DynamicColor;cAbove=MA06_ColorAbove;cBelow=MA06_ColorBelow;w=MA06_Width;st=(int)MA06_Style;}
   else if(idx==6){act=MA07_Active;tf=(int)MA07_Timeframe;per=MA07_Period;meth=(int)MA07_Method;ap=(int)MA07_AppliedPrice;dyn=MA07_DynamicColor;cAbove=MA07_ColorAbove;cBelow=MA07_ColorBelow;w=MA07_Width;st=(int)MA07_Style;}
   else if(idx==7){act=MA08_Active;tf=(int)MA08_Timeframe;per=MA08_Period;meth=(int)MA08_Method;ap=(int)MA08_AppliedPrice;dyn=MA08_DynamicColor;cAbove=MA08_ColorAbove;cBelow=MA08_ColorBelow;w=MA08_Width;st=(int)MA08_Style;}
   else if(idx==8){act=MA09_Active;tf=(int)MA09_Timeframe;per=MA09_Period;meth=(int)MA09_Method;ap=(int)MA09_AppliedPrice;dyn=MA09_DynamicColor;cAbove=MA09_ColorAbove;cBelow=MA09_ColorBelow;w=MA09_Width;st=(int)MA09_Style;}
   else if(idx==9){act=MA10_Active;tf=(int)MA10_Timeframe;per=MA10_Period;meth=(int)MA10_Method;ap=(int)MA10_AppliedPrice;dyn=MA10_DynamicColor;cAbove=MA10_ColorAbove;cBelow=MA10_ColorBelow;w=MA10_Width;st=(int)MA10_Style;}
  }

void MA_RemoveOne(int idx)
  {
   ObjectDelete(0,MA_LineName(idx));
   ObjectDelete(0,MA_TextName(idx));
   for(int k=0;k<g_MASeg[idx];k++)ObjectDelete(0,MA_SegName(idx,k));
   g_MASeg[idx]=0;
   g_MALastBar[idx]=0;g_MALastPer[idx]=0;g_MALastTf[idx]=0;g_MALastMeth[idx]=0;g_MALastBars[idx]=0;
  }

void MA_RemoveAll(){for(int i=0;i<MA_COUNT;i++)MA_RemoveOne(i);}

//--- Die Periode dieser Linie, ohne den ganzen Rest der Einstellungen.
int MA_PeriodOf(int idx)
  {
   bool act,dyn;int tf,per,meth,ap,w,st;color ca,cb;
   MA_GetConfig(idx,act,tf,per,meth,ap,dyn,ca,cb,w,st);
   return per;
  }

//--- Vor oder hinter die Kerzen - erst je Linie, sonst der gemeinsame Schalter.
bool MA_BackOf(int idx)
  {
   //--- Preset 1 bis 4: der gemeinsame Schalter des EA.
   if(g_emaPreset != 5) return !EMA_VorKerzen;
   int v=-1;
   if(idx==0)v=MA01_Background; else if(idx==1)v=MA02_Background; else if(idx==2)v=MA03_Background;
   else if(idx==3)v=MA04_Background; else if(idx==4)v=MA05_Background; else if(idx==5)v=MA06_Background;
   else if(idx==6)v=MA07_Background; else if(idx==7)v=MA08_Background; else if(idx==8)v=MA09_Background;
   else if(idx==9)v=MA10_Background;
   if(v<0)return MA_Background;
   return (v>0);
  }

//--- In welcher Reihenfolge die Linien angelegt werden. Die ERSTE liegt
//--- ganz hinten, die letzte ganz vorn - denn MQL4 zeichnet in der
//--- Reihenfolge, in der die Objekte entstanden sind.
void MA_BuildOrder(int &ord[])
  {
   for(int i=0;i<MA_COUNT;i++)ord[i]=i;
   int m=(int)MA_DrawOrder;
   //--- Nach Nummer, wie bis V.208.
   if(m==(int)MAO_FAST_FRONT){for(int i2=0;i2<MA_COUNT;i2++)ord[i2]=MA_COUNT-1-i2;return;}
   if(m==(int)MAO_SLOW_FRONT)return;
   //--- Feste Liste. Was nicht drinsteht, kommt hinten dran, damit keine
   //--- Linie verschwindet, nur weil sie jemand zu tippen vergessen hat.
   if(m==(int)MAO_LIST)
     {
      int used[MA_COUNT];
      ArrayInitialize(used,0);
      int n=0;string cur="";string s=Layer_MA_List;int L=StringLen(s);
      for(int p=0;p<=L;p++)
        {
         string ch=(p<L)?StringSubstr(s,p,1):",";
         if(ch==","||ch==";"||ch==" "||ch=="\t"||ch=="\n"||ch=="\r")
           {
            if(StringLen(cur)>0)
              {
               int v=(int)StringToInteger(cur)-1;
               if(v>=0&&v<MA_COUNT&&used[v]==0){used[v]=1;ord[n]=v;n++;}
               cur="";
              }
            continue;
           }
         cur=cur+ch;
        }
      for(int r=0;r<MA_COUNT;r++)if(used[r]==0){ord[n]=r;n++;}
      return;
     }
   //--- Nach Periode. Zehn Eintraege - ein einfaches Tauschsortieren reicht.
   for(int a=0;a<MA_COUNT-1;a++)
   for(int b=a+1;b<MA_COUNT;b++)
     {
      int pa=MA_PeriodOf(ord[a]),pb=MA_PeriodOf(ord[b]);
      bool sw=(m==(int)MAO_SLOWPER_BACK)?(pb>pa):(pb<pa);
      if(sw){int t=ord[a];ord[a]=ord[b];ord[b]=t;}
     }
  }

int MA_ClampWidth(int w){if(w<1)return 1;if(w>5)return 5;return w;}

//--- Waagerechte Linie auf dem aktuellen Wert.
void MA_DrawLevel(int idx,double v,color c,int w,int st)
  {
   string nm=MA_LineName(idx);
   if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_HLINE,0,0,v);g_MACreated=true;}
   ObjectSetDouble(0,nm,OBJPROP_PRICE1,v);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,c);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,MA_ClampWidth(w));
   ObjectSetInteger(0,nm,OBJPROP_STYLE,st);
   ObjectSetInteger(0,nm,OBJPROP_BACK,MA_BackOf(idx));
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
  }

//--- Ein einzelnes Stueck der Kurve: von der Kerze k+1 zur Kerze k.
bool MA_DrawSegment(int idx,int k,string sym,int tfUse,int per,int meth,int ap,bool dyn,color ca,color cb,int w,int st)
  {
   double v1=iMA(sym,tfUse,per,0,meth,ap,k);
   double v2=iMA(sym,tfUse,per,0,meth,ap,k+1);
   if(v1<=0||v2<=0)return false;
   datetime t1=iTime(sym,tfUse,k),t2=iTime(sym,tfUse,k+1);
   if(t1<=0||t2<=0)return false;
   string sn=MA_SegName(idx,k);
   if(ObjectFind(0,sn)<0){ObjectCreate(0,sn,OBJ_TREND,0,t2,v2,t1,v1);g_MACreated=true;}
   ObjectSetInteger(0,sn,OBJPROP_TIME1,t2);ObjectSetDouble(0,sn,OBJPROP_PRICE1,v2);
   ObjectSetInteger(0,sn,OBJPROP_TIME2,t1);ObjectSetDouble(0,sn,OBJPROP_PRICE2,v1);
   //--- Kein Strahl - sonst zieht MT4 jedes Stueck bis zum Chartrand durch.
   ObjectSetInteger(0,sn,OBJPROP_RAY_RIGHT,false);
   //--- Farbe je Kerze: lag ihr Schlusskurs unter der Linie, ist das Stueck rot.
   //--- So sieht man auch rueckwaerts, wo der Kurs die Linie gekreuzt hat.
   double cl=iClose(sym,tfUse,k);
   color c=ca;
   if(dyn&&cl>0&&cl<v1)c=cb;
   //--- Farbmodus 3 des EA: nach der Richtung der Linie.
   if(g_emaPreset!=5&&EMA_Farbmodus==EF_RICHTUNG)c=(v1>=v2?EMA_FarbeAuf:EMA_FarbeAb);
   ObjectSetInteger(0,sn,OBJPROP_COLOR,c);
   ObjectSetInteger(0,sn,OBJPROP_WIDTH,MA_ClampWidth(w));
   ObjectSetInteger(0,sn,OBJPROP_STYLE,st);
   ObjectSetInteger(0,sn,OBJPROP_BACK,MA_BackOf(idx));
   ObjectSetInteger(0,sn,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,sn,OBJPROP_HIDDEN,true);
   return true;
  }

//--- Echte Kurve, so wie eine normale EMA/SMA im Chart aussieht: je Kerze ein
//--- kurzes Stueck, die Stuecke haengen an den Enden zusammen.
//---
//--- Neu gezeichnet wird nur, wenn es noetig ist. Sobald eine Kerze zu ist,
//--- steht ihr Wert fest und aendert sich nie wieder - deshalb wird im
//--- laufenden Betrieb nur das juengste Stueck nachgezogen. Der volle Aufbau
//--- passiert beim Start, bei jeder neuen Kerze und wenn jemand Periode,
//--- Zeitrahmen, Art oder Laenge umstellt.
void MA_DrawCurve(int idx,string sym,int tfUse,int per,int meth,int ap,bool dyn,color ca,color cb,int w,int st)
  {
   //--- 0 heisst: so weit, wie die Historie hergibt. Die harte Grenze steht bei
   //--- 5000 Kerzen je Linie - jede Kerze ist ein Chart-Objekt, und irgendwann
   //--- wird das Zeichnen des Charts traege.
   int bars=Lines_CommonBars?Lines_CommonBarsN:MA_CurveBars;
   if(bars<=0)bars=5000;
   if(bars<2)bars=2;
   if(bars>5000)bars=5000;
   int avail=iBars(sym,tfUse)-per-2;
   if(avail<2){MA_RemoveOne(idx);return;}
   if(bars>avail)bars=avail;
   datetime bar0=iTime(sym,tfUse,0);
   if(bar0<=0){MA_RemoveOne(idx);return;}
   bool full=(g_MASeg[idx]<1
   || g_MALastBar[idx]!=bar0
   || g_MALastPer[idx]!=per
   || g_MALastTf[idx]!=tfUse
   || g_MALastMeth[idx]!=meth
   || g_MALastBars[idx]!=bars);
   if(!full)
     {
      //--- Nur die laufende Kerze bewegt sich noch.
      MA_DrawSegment(idx,0,sym,tfUse,per,meth,ap,dyn,ca,cb,w,st);
      ObjectDelete(0,MA_LineName(idx));
      return;
     }
   int drawn=0;
   for(int k=0;k<bars;k++)
     {
      if(!MA_DrawSegment(idx,k,sym,tfUse,per,meth,ap,dyn,ca,cb,w,st))break;
      drawn++;
     }
   //--- Was von einem frueheren, laengeren Aufbau uebrig ist, kommt weg.
   for(int k2=drawn;k2<g_MASeg[idx];k2++)ObjectDelete(0,MA_SegName(idx,k2));
   g_MASeg[idx]=drawn;
   g_MALastBar[idx]=bar0;
   g_MALastPer[idx]=per;
   g_MALastTf[idx]=tfUse;
   g_MALastMeth[idx]=meth;
   g_MALastBars[idx]=bars;
   ObjectDelete(0,MA_LineName(idx));
  }

//--- Beschriftung je Linie: der Hauptschalter oben muss an sein UND die Linie
//--- selbst muss eine wollen. Ab Werk will keine - der Chart bleibt sauber.
bool MA_ShowLabelOf(int idx)
  {
   if(g_emaPreset != 5) return false;
   if(idx==0)return MA01_ShowLabel;
   if(idx==1)return MA02_ShowLabel;
   if(idx==2)return MA03_ShowLabel;
   if(idx==3)return MA04_ShowLabel;
   if(idx==4)return MA05_ShowLabel;
   if(idx==5)return MA06_ShowLabel;
   if(idx==6)return MA07_ShowLabel;
   if(idx==7)return MA08_ShowLabel;
   if(idx==8)return MA09_ShowLabel;
   if(idx==9)return MA10_ShowLabel;
   return false;
  }

//--- Abstand je Linie. -1 heisst: den gemeinsamen Wert nehmen. So lassen sich
//--- die Beschriftungen versetzen, damit sie nicht uebereinander liegen, wenn
//--- die Linien zusammenlaufen.
int MA_LabelShiftOf(int idx)
  {
   int v=-1;
   if(idx==0)v=MA01_LabelShiftBars;
   else if(idx==1)v=MA02_LabelShiftBars;
   else if(idx==2)v=MA03_LabelShiftBars;
   else if(idx==3)v=MA04_LabelShiftBars;
   else if(idx==4)v=MA05_LabelShiftBars;
   else if(idx==5)v=MA06_LabelShiftBars;
   else if(idx==6)v=MA07_LabelShiftBars;
   else if(idx==7)v=MA08_LabelShiftBars;
   else if(idx==8)v=MA09_LabelShiftBars;
   else if(idx==9)v=MA10_LabelShiftBars;
   if(v<0)v=MA_LabelShiftBars;
   return v;
  }

void MA_DrawLabel(int idx,double v,color c,int meth,int per,int tfUse)
  {
   string nm=MA_TextName(idx);
   int sh=MA_LabelShiftOf(idx);if(sh<0)sh=0;if(sh>50)sh=50;
   datetime tpos=Time[0]+(datetime)(sh*Period()*60);
   string tx=MA_MethodText(meth)+MA_LabelSep+IntegerToString(per)+MA_LabelSep+MA_TfText(tfUse);
   if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_TEXT,0,tpos,v);g_MACreated=true;}
   ObjectSetInteger(0,nm,OBJPROP_TIME1,tpos);
   ObjectSetDouble(0,nm,OBJPROP_PRICE1,v);
   ObjectSetText(nm,tx,MA_LabelSize,"Arial Bold",c);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,nm,OBJPROP_BACK,false);
  }

void MA_UpdateAll()
  {
   //--- Der EMA-Knopf schaltet dasselbe wie der Hauptschalter - nur von Hand.
   if(!MA_Master_Active||!g_MAOn){MA_RemoveAll();return;}
   string sym=Symbol();
   double price=Close[0];
   //--- Was zuletzt angelegt wird, liegt oben. Die Reihenfolge steht in ord:
   //--- der erste Eintrag wird zuerst angelegt und liegt damit ganz hinten.
   int ord[MA_COUNT];
   MA_BuildOrder(ord);
   for(int n=0;n<MA_COUNT;n++)
     {
      int i=ord[n];
      bool act,dyn;int tf,per,meth,ap,w,st;color ca,cb;
      MA_GetConfig(i,act,tf,per,meth,ap,dyn,ca,cb,w,st);
      if(!act||per<1){MA_RemoveOne(i);continue;}
      int tfUse=(tf<=0)?Period():tf;
      if(iBars(sym,tfUse)<per+2){MA_RemoveOne(i);continue;}
      double v=iMA(sym,tfUse,per,0,meth,ap,0);
      if(v<=0){MA_RemoveOne(i);continue;}
      color c=ca;
      if(dyn&&price<v)c=cb;
      if(MA_DrawMode==MAD_CURVE)MA_DrawCurve(i,sym,tfUse,per,meth,ap,dyn,ca,cb,w,st);
      else MA_DrawLevel(i,v,c,w,st);
      if(MA_ShowLabel&&MA_ShowLabelOf(i))MA_DrawLabel(i,v,c,meth,per,tfUse);
      else ObjectDelete(0,MA_TextName(i));
     }
  }

string Lvl_LineName(int i){return "WWG_LVL_L"+IntegerToString(i+1);}

string Lvl_TextName(int i){return "WWG_LVL_T"+IntegerToString(i+1);}
//--- V.35: der Kasten um die Beschriftung.
string Lvl_BoxName(int i){return "WWG_LVL_B"+IntegerToString(i+1);}

void Lvl_GetConfig(int i,bool &act,color &c,int &w,int &st,string &lbl)
  {
   act=false;c=clrGray;w=1;st=(int)STYLE_DOT;lbl="";
   if(i==0){act=Lvl1_Active;c=Lvl1_Color;w=Lvl1_Width;st=(int)Lvl1_Style;lbl=Lvl1_Text;}
   else if(i==1){act=Lvl2_Active;c=Lvl2_Color;w=Lvl2_Width;st=(int)Lvl2_Style;lbl=Lvl2_Text;}
   else if(i==2){act=Lvl3_Active;c=Lvl3_Color;w=Lvl3_Width;st=(int)Lvl3_Style;lbl=Lvl3_Text;}
   else if(i==3){act=Lvl4_Active;c=Lvl4_Color;w=Lvl4_Width;st=(int)Lvl4_Style;lbl=Lvl4_Text;}
   else if(i==4){act=Lvl5_Active;c=Lvl5_Color;w=Lvl5_Width;st=(int)Lvl5_Style;lbl=Lvl5_Text;}
   else if(i==5){act=Lvl6_Active;c=Lvl6_Color;w=Lvl6_Width;st=(int)Lvl6_Style;lbl=Lvl6_Text;}
   else if(i==6){act=Lvl7_Active;c=Lvl7_Color;w=Lvl7_Width;st=(int)Lvl7_Style;lbl=Lvl7_Text;}
   else if(i==7){act=Lvl8_Active;c=Lvl8_Color;w=Lvl8_Width;st=(int)Lvl8_Style;lbl=Lvl8_Text;}
   else if(i==8){act=Lvl9_Active;c=Lvl9_Color;w=Lvl9_Width;st=(int)Lvl9_Style;lbl=Lvl9_Text;}
   else if(i==9){act=Lvl10_Active;c=Lvl10_Color;w=Lvl10_Width;st=(int)Lvl10_Style;lbl=Lvl10_Text;}
   else if(i==10){act=Lvl11_Active;c=Lvl11_Color;w=Lvl11_Width;st=(int)Lvl11_Style;lbl=Lvl11_Text;}
   else if(i==11){act=Lvl12_Active;c=Lvl12_Color;w=Lvl12_Width;st=(int)Lvl12_Style;lbl=Lvl12_Text;}
   else if(i==12){act=Lvl13_Active;c=Lvl13_Color;w=Lvl13_Width;st=(int)Lvl13_Style;lbl=Lvl13_Text;}
   else if(i==13){act=Lvl14_Active;c=Lvl14_Color;w=Lvl14_Width;st=(int)Lvl14_Style;lbl=Lvl14_Text;}
   else if(i==14){act=Lvl15_Active;c=Lvl15_Color;w=Lvl15_Width;st=(int)Lvl15_Style;lbl=Lvl15_Text;}
   else if(i==15){act=Lvl16_Active;c=Lvl16_Color;w=Lvl16_Width;st=(int)Lvl16_Style;lbl=Lvl16_Text;}
   else if(i==16){act=Lvl17_Active;c=Lvl17_Color;w=Lvl17_Width;st=(int)Lvl17_Style;lbl=Lvl17_Text;}
   else if(i==17){act=Lvl18_Active;c=Lvl18_Color;w=Lvl18_Width;st=(int)Lvl18_Style;lbl=Lvl18_Text;}
   else if(i==18){act=Lvl19_Active;c=Lvl19_Color;w=Lvl19_Width;st=(int)Lvl19_Style;lbl=Lvl19_Text;}
   else if(i==19){act=Lvl20_Active;c=Lvl20_Color;w=Lvl20_Width;st=(int)Lvl20_Style;lbl=Lvl20_Text;}
   else if(i==20){act=Lvl21_Active;c=Lvl21_Color;w=Lvl21_Width;st=(int)Lvl21_Style;lbl=Lvl21_Text;}
  }

//--- Woher der Wert einer Marke kommt: Zeiteinheit, wieviele Perioden zurueck
//--- und welcher der vier Kurse. So steht jede Marke an einer Stelle statt in
//--- drei getrennten Listen, die auseinanderlaufen koennen.
//--- what: 0 = Open, 1 = Hoch, 2 = Tief, 3 = Close
void Lvl_Source(int i,int &tf,int &shift,int &what)
  {
   tf=0;shift=0;what=0;
   if(i==0){tf=PERIOD_D1;shift=0;what=0;}
   else if(i==1){tf=PERIOD_D1;shift=1;what=3;}
   else if(i==2){tf=PERIOD_W1;shift=0;what=0;}
   else if(i==3){tf=PERIOD_MN1;shift=0;what=0;}
   else if(i==4){tf=PERIOD_D1;shift=1;what=0;}
   else if(i==5){tf=PERIOD_D1;shift=1;what=1;}
   else if(i==6){tf=PERIOD_D1;shift=1;what=2;}
   else if(i==7){tf=PERIOD_D1;shift=0;what=1;}
   else if(i==8){tf=PERIOD_D1;shift=0;what=2;}
   else if(i==9){tf=PERIOD_W1;shift=0;what=1;}
   else if(i==10){tf=PERIOD_W1;shift=0;what=2;}
   else if(i==11){tf=PERIOD_W1;shift=1;what=0;}
   else if(i==12){tf=PERIOD_W1;shift=1;what=3;}
   else if(i==13){tf=PERIOD_W1;shift=1;what=1;}
   else if(i==14){tf=PERIOD_W1;shift=1;what=2;}
   else if(i==15){tf=PERIOD_MN1;shift=0;what=1;}
   else if(i==16){tf=PERIOD_MN1;shift=0;what=2;}
   else if(i==17){tf=PERIOD_MN1;shift=1;what=0;}
   else if(i==18){tf=PERIOD_MN1;shift=1;what=3;}
   else if(i==19){tf=PERIOD_MN1;shift=1;what=1;}
   else if(i==20){tf=PERIOD_MN1;shift=1;what=2;}
  }

//--- Beginn der laufenden Tages-, Wochen- oder Monatsperiode nach Brokerzeit.
//--- Die MT4-Woche beginnt am Sonntag - TimeDayOfWeek liefert dafuer 0.
datetime LF_PeriodStart(int tf)
  {
   datetime now=TimeCurrent();
   if(now<=0)return 0;
   datetime day=StringToTime(TimeToString(now,TIME_DATE));
   if(tf==PERIOD_D1)return day;
   if(tf==PERIOD_W1)
     {
      int dow=TimeDayOfWeek(day); if(dow<0)dow=0;
      return day-(datetime)(dow*86400);
     }
   if(tf==PERIOD_MN1)
   return StringToTime(IntegerToString(TimeYear(now))+"."+IntegerToString(TimeMonth(now))+".01");
   return 0;
  }

//--- Eroeffnung, Hoch und Tief der laufenden Periode aus einem kleineren
//--- Timeframe zusammengerechnet - ohne die grosse Reihe zu fragen.
bool LF_PeriodOHL(string sym,int tf,int rtf,double &o,double &h,double &l)
  {
   o=0;h=0;l=0;
   datetime ps=LF_PeriodStart(tf);
   if(ps<=0)return false;
   if(rtf<=0)rtf=PERIOD_M5;
   if(iBars(sym,rtf)<2)return false;
   int s=iBarShift(sym,rtf,ps,false);
   if(s<0)return false;
   o=iOpen(sym,rtf,s); h=iHigh(sym,rtf,s); l=iLow(sym,rtf,s);
   if(o<=0||h<=0||l<=0)return false;
   for(int k=s-1;k>=0;k--)
     {
      double hh=iHigh(sym,rtf,k),ll=iLow(sym,rtf,k);
      if(hh>h)h=hh;
      if(ll>0&&ll<l)l=ll;
     }
   return true;
  }

//--- Gruppe 0 = Tag, 1 = Woche, 2 = Monat. Hoechstens alle LFresh_CheckSec
//--- Sekunden wird wirklich nachgerechnet.
void LF_Refresh(int g,int tf)
  {
   if(g<0||g>2)return;
   int wait=LFresh_CheckSec; if(wait<1)wait=1;
   if(g_lfValid[g]&&TimeCurrent()-g_lfStamp[g]<wait)return;
   g_lfStamp[g]=TimeCurrent();
   string sym=Symbol();
   datetime ps=LF_PeriodStart(tf);
   datetime b0=iTime(sym,tf,0);
   bool lag=(ps>0&&b0>0&&b0<ps);
   if(lag)
     {
      //--- Ein Blick auf eine hintere Kerze bringt MT4 dazu, die Reihe nachzuladen.
      if(iBars(sym,tf)>0&&iTime(sym,tf,1)>0)
        {
         b0=iTime(sym,tf,0);
         lag=(ps>0&&b0>0&&b0<ps);
        }
     }
   g_lfLag[g]=lag;
   int rtf=(tf==PERIOD_D1)?(int)LFresh_RebuildTF:(int)LFresh_RebuildTF_Big;
   double o=0,h=0,l=0;
   if(LF_PeriodOHL(sym,tf,rtf,o,h,l)){g_lfO[g]=o;g_lfH[g]=h;g_lfL[g]=l;g_lfValid[g]=true;}
   else g_lfValid[g]=false;
   if(lag&&LFresh_Log)
   Print("KURSMARKEN ",sym,": Reihe ",tf," steht auf ",TimeToString(b0),
   ", erwartet ab ",TimeToString(ps),". Marken werden nachgebessert.");
  }

double Lvl_Price(int i)
  {
   int tf,shift,what;
   Lvl_Source(i,tf,shift,what);
   if(tf<=0)return 0.0;
   string sym=Symbol();
   if(what==0)return iOpen(sym,tf,shift);
   if(what==1)return iHigh(sym,tf,shift);
   if(what==2)return iLow(sym,tf,shift);
   return iClose(sym,tf,shift);
  }

//--- Derselbe Kurs, aber nachgeprueft. Bei einer laufenden Periode werden Hoch
//--- und Tief nur nach aussen verschoben - eine hinterherhaengende Kerze ist
//--- immer zu eng. Haengt die Reihe eine ganze Periode zurueck, ist Kerze 0 in
//--- Wahrheit die VORIGE Periode; dann rueckt die Abfrage um eine Stelle vor.
double Lvl_PriceFresh(int i)
  {
   double p=Lvl_Price(i);
   if(!LFresh_Active)return p;
   int tf,shift,what;
   Lvl_Source(i,tf,shift,what);
   if(tf<=0)return p;
   int g=-1;
   if(tf==PERIOD_D1&&LFresh_Day)g=0;
   else if(tf==PERIOD_W1&&LFresh_Week)g=1;
   else if(tf==PERIOD_MN1&&LFresh_Month)g=2;
   if(g<0)return p;
   LF_Refresh(g,tf);
   string sym=Symbol();
   if(shift>0)
     {
      //--- Abgeschlossene Periode: nur falsch, wenn die ganze Reihe zurueckhaengt.
      if(!g_lfLag[g])return p;
      int s2=shift-1; if(s2<0)s2=0;
      if(what==0)return iOpen(sym,tf,s2);
      if(what==1)return iHigh(sym,tf,s2);
      if(what==2)return iLow(sym,tf,s2);
      return iClose(sym,tf,s2);
     }
   if(!g_lfValid[g])return p;
   double bid=MarketInfo(sym,MODE_BID);
   if(what==0)
     {
      if(g_lfLag[g]&&g_lfO[g]>0)return g_lfO[g];
      if(p<=0&&g_lfO[g]>0)return g_lfO[g];
      return p;
     }
   if(what==1)
     {
      double h=g_lfH[g];
      if(LFresh_UseBid&&bid>h)h=bid;
      if(h<=0)return p;
      if(!LFresh_WidenOnly)return h;
      return (h>p)?h:p;
     }
   if(what==2)
     {
      double l=g_lfL[g];
      if(LFresh_UseBid&&bid>0&&bid<l)l=bid;
      if(l<=0)return p;
      if(!LFresh_WidenOnly)return l;
      if(p<=0)return l;
      return (l<p)?l:p;
     }
   //--- Schlusskurs der laufenden Periode ist der laufende Kurs.
   if(g_lfLag[g]&&bid>0)return bid;
   return p;
  }

//--- Ab wann die Marke gilt - fuer die Darstellung "nur ueber ihre Periode".
datetime Lvl_Start(int i)
  {
   int tf,shift,what;
   Lvl_Source(i,tf,shift,what);
   if(tf<=0)return 0;
   return iTime(Symbol(),tf,shift);
  }

void Lvl_RemoveOne(int i){ObjectDelete(0,Lvl_LineName(i));ObjectDelete(0,Lvl_TextName(i));ObjectDelete(0,Lvl_BoxName(i));}

void Lvl_RemoveAll(){for(int i=0;i<LVL_COUNT;i++)Lvl_RemoveOne(i);}

//--- Beschriftung im KASTEN, senkrecht mittig auf der Linie.
//--- Ein Chart-Text (OBJ_TEXT) kann in MT4 keinen Hintergrund haben. Darum
//--- ein Eingabefeld, das nur anzeigt (OBJ_EDIT, nur lesen). Es sitzt in
//--- Bildschirm-Pixeln: Zeit und Preis werden umgerechnet, bei jedem Timer-
//--- Lauf und sofort bei CHARTEVENT_CHART_CHANGE (Zoomen, Scrollen).
//--- Als Bildschirm-Objekt liegt es immer VOR den Linien und deckt sie ab.
void Lvl_BoxZeichnen(int i,datetime tpos,int sh,double p,string lbl,color c)
  {
   string bn=Lvl_BoxName(i);
   int x=0,y=0;
   //--- Liegt der Zeitpunkt rechts neben der letzten Kerze, rechnet MT4 ihn
   //--- nicht immer um - dann von der letzten Kerze aus weiterzaehlen.
   if(!ChartTimePriceToXY(0,0,tpos,p,x,y))
     {
      int x0=0,y0=0;
      if(!ChartTimePriceToXY(0,0,Time[0],p,x0,y0)){ObjectDelete(0,bn);return;}
      double ppb=MathPow(2.0,(double)ChartGetInteger(0,CHART_SCALE,0));
      x=x0+(int)MathRound(sh*ppb);
      y=y0;
     }
   int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int chh=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   //--- Ausserhalb des sichtbaren Bereichs: weg damit.
   if(x<0||x>cw||y<0||y>chh){ObjectDelete(0,bn);return;}

   //--- Groesse: fest eingestellt oder passend zur Schrift.
   TextSetFont("Arial Bold",-Lvl_LabelSize*10,FW_BOLD,0);
   uint tw=0,th=0;
   if(!TextGetSize(lbl,tw,th)){tw=(uint)(StringLen(lbl)*Lvl_LabelSize);th=(uint)(Lvl_LabelSize*2);}
   int pad=Lvl_Kasten_Rand; if(pad<0)pad=0;
   int bw=(Lvl_Kasten_Breite>0?Lvl_Kasten_Breite:(int)tw+2*pad+4);
   int bh=(Lvl_Kasten_Hoehe >0?Lvl_Kasten_Hoehe :(int)th+2*pad);

   if(ObjectFind(0,bn)>=0&&ObjectGetInteger(0,bn,OBJPROP_TYPE)!=OBJ_EDIT)ObjectDelete(0,bn);
   if(ObjectFind(0,bn)<0)
     {
      if(!ObjectCreate(0,bn,OBJ_EDIT,0,0,0))return;
      g_MACreated=true;
      ObjectSetInteger(0,bn,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,bn,OBJPROP_READONLY,true);
      ObjectSetInteger(0,bn,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,bn,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,bn,OBJPROP_ALIGN,ALIGN_CENTER);
     }
   color hg=(!FarbeLeer(Lvl_Kasten_Farbe)?Lvl_Kasten_Farbe:(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND,0));
   ObjectSetInteger(0,bn,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,bn,OBJPROP_YDISTANCE,y-bh/2);
   ObjectSetInteger(0,bn,OBJPROP_XSIZE,bw);
   ObjectSetInteger(0,bn,OBJPROP_YSIZE,bh);
   ObjectSetString (0,bn,OBJPROP_TEXT,lbl);
   ObjectSetString (0,bn,OBJPROP_FONT,"Arial Bold");
   ObjectSetInteger(0,bn,OBJPROP_FONTSIZE,Lvl_LabelSize);
   ObjectSetInteger(0,bn,OBJPROP_COLOR,(!FarbeLeer(Lvl_Kasten_Schrift)?Lvl_Kasten_Schrift:c));
   ObjectSetInteger(0,bn,OBJPROP_BGCOLOR,hg);
   ObjectSetInteger(0,bn,OBJPROP_BORDER_COLOR,(!FarbeLeer(Lvl_Kasten_Rahmen)?Lvl_Kasten_Rahmen:c));
  }

void Lvl_UpdateAll()
  {
   //--- Der L-Knopf schaltet dasselbe wie der Hauptschalter - nur von Hand.
   if(!g_LvlOn){Lvl_RemoveAll();return;}
   for(int i=0;i<LVL_COUNT;i++)
     {
      bool act;color c;int w,st;string lbl;
      Lvl_GetConfig(i,act,c,w,st,lbl);
      double p=Lvl_PriceFresh(i);
      if(!act||p<=0){Lvl_RemoveOne(i);continue;}
      if(w<1)w=1; if(w>5)w=5;
      string nm=Lvl_LineName(i);
      if(Lvl_Span==LVLS_PERIOD)
        {
         //--- Von der Eroeffnung ihrer Periode bis zur laufenden Kerze.
         datetime t1=Lvl_Start(i);
         datetime t2=Time[0];
         if(t1<=0||t2<=t1){Lvl_RemoveOne(i);continue;}
         if(ObjectFind(0,nm)>=0&&ObjectType(nm)!=OBJ_TREND)ObjectDelete(0,nm);
         if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_TREND,0,t1,p,t2,p);g_MACreated=true;}
         ObjectSetInteger(0,nm,OBJPROP_TIME1,t1);ObjectSetDouble(0,nm,OBJPROP_PRICE1,p);
         ObjectSetInteger(0,nm,OBJPROP_TIME2,t2);ObjectSetDouble(0,nm,OBJPROP_PRICE2,p);
         ObjectSetInteger(0,nm,OBJPROP_RAY_RIGHT,false);
        }
      else
        {
         if(ObjectFind(0,nm)>=0&&ObjectType(nm)!=OBJ_HLINE)ObjectDelete(0,nm);
         if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_HLINE,0,0,p);g_MACreated=true;}
         ObjectSetDouble(0,nm,OBJPROP_PRICE1,p);
        }
      ObjectSetInteger(0,nm,OBJPROP_COLOR,c);
      ObjectSetInteger(0,nm,OBJPROP_WIDTH,w);
      ObjectSetInteger(0,nm,OBJPROP_STYLE,st);
      ObjectSetInteger(0,nm,OBJPROP_BACK,Lvl_Background);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      //--- Beschriftung
      string tn=Lvl_TextName(i);
      string bn=Lvl_BoxName(i);
      if(!Lvl_ShowLabel||StringLen(lbl)<1){ObjectDelete(0,tn);ObjectDelete(0,bn);continue;}
      int sh=Lvl_LabelShiftBars;if(sh<0)sh=0;if(sh>50)sh=50;
      datetime tpos=Time[0]+(datetime)(sh*Period()*60);
      //--- V.35: im Kasten mittig auf der Linie.
      if(Lvl_Kasten)
        {
         ObjectDelete(0,tn);
         Lvl_BoxZeichnen(i,tpos,sh,p,lbl,c);
         continue;
        }
      ObjectDelete(0,bn);
      if(ObjectFind(0,tn)<0){ObjectCreate(0,tn,OBJ_TEXT,0,tpos,p);g_MACreated=true;}
      //--- Ohne Anker nimmt MT4 "links oben" - der Text hing UNTER dem Preis.
      //--- "Links Mitte" setzt ihn mittig auf die Linie.
      ObjectSetInteger(0,tn,OBJPROP_ANCHOR,ANCHOR_LEFT);
      ObjectSetInteger(0,tn,OBJPROP_TIME1,tpos);
      ObjectSetDouble(0,tn,OBJPROP_PRICE1,p);
      ObjectSetText(tn,lbl,Lvl_LabelSize,"Arial Bold",c);
      ObjectSetInteger(0,tn,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,tn,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,tn,OBJPROP_BACK,false);
     }
  }

double Sig_MAValue(int lineNr,int tfUse,int shift)
  {
   int idx=lineNr-1;
   if(idx<0||idx>=MA_COUNT)return 0.0;
   bool act,dyn;int tf,per,meth,ap,w,st;color ca,cb;
   MA_GetConfig(idx,act,tf,per,meth,ap,dyn,ca,cb,w,st);
   if(per<1)return 0.0;
   return iMA(Symbol(),tfUse,per,0,meth,ap,shift);
  }

//--- Baut die Meldung aus den Bausteinen, die oben eingestellt sind.
string Sig_BuildMessage(bool up,bool pierce,string sym,int tfUse,datetime tk,double price)
  {
   string s=(up?Sig_Alert_TitleLong:Sig_Alert_TitleShort);
   if(Sig_Alert_ShowSymbol)s=s+Sig_Alert_Sep+sym;
   if(Sig_Alert_ShowTF)s=s+Sig_Alert_Sep+MA_TfText(tfUse);
   if(Sig_Alert_ShowType)s=s+Sig_Alert_Sep+(pierce?Sig_Alert_TextPierce:Sig_Alert_TextCross);
   if(Sig_Alert_ShowPrice)
     {
      int dg=(int)MarketInfo(sym,MODE_DIGITS); if(dg<0)dg=Digits;
      s=s+Sig_Alert_Sep+Sig_Alert_LabelPrice+DoubleToString(price,dg);
     }
   if(Sig_Alert_ShowTime)s=s+Sig_Alert_Sep+Sig_Alert_LabelTime+TimeToString(tk,TIME_DATE|TIME_MINUTES);
   return s;
  }

//--- Loest die eingeschalteten Melder aus. Nur fuer die frische Kerze.
void Sig_Fire(bool up,bool pierce,string sym,int tfUse,datetime tk,double price)
  {
   if(IsTesting()||IsOptimization())return;
   string msg=Sig_BuildMessage(up,pierce,sym,tfUse,tk,price);
   if(Sig_Alert)Alert(msg);
   if(Sig_Alert_Sound&&StringLen(Sig_Alert_SoundFile)>0)PlaySound(Sig_Alert_SoundFile);
   if(Sig_Alert_Push)SendNotification(msg);
   if(Sig_Alert_Mail)SendMail(WinTitle(up?Sig_Alert_TitleLong:Sig_Alert_TitleShort),msg);
   //--- Zuletzt, weil es das Terminal anhaelt, bis jemand klickt.
   if(Sig_Alert_Popup)MessageBox(msg,WinTitle(up?Sig_Alert_TitleLong:Sig_Alert_TitleShort),MB_OK|MB_ICONINFORMATION);
  }

void Sig_RemoveAll()
  {
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      //--- Die Pfeile des zweiten Signals tragen den Vorsatz SLTPSIG2_ und werden
      //--- von der Suche nach SLTPSIG_ nicht erfasst - deshalb die zweite Zeile.
      if(StringFind(nm,"WWG_SIG_")==0)ObjectDelete(0,nm);
      else if(StringFind(nm,"WWG_SIG2_")==0)ObjectDelete(0,nm);
     }
   g_SigDrawn=0;
  }

//--- Eine Meldung, gedrosselt, damit der Journal nicht vollaeuft.
void Sig_WaitLog(string why)
  {
   if(!Sig_LogWait)return;
   int sec=(Sig_LogWaitSec>0?Sig_LogWaitSec:5);
   if(g_SigWaitLog>0&&TimeCurrent()-g_SigWaitLog<sec)return;
   g_SigWaitLog=TimeCurrent();
   Print("SIGNALE: warte auf die Kurshistorie - ",why,". Es wird bei jedem Zyklus erneut versucht.");
  }

int Swp_Tf(){ int t=(int)Sweep_Timeframe; if(t<=0)return (int)Period(); return t; }

void Swp_RemoveAll()
  {
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      if(StringFind(nm,"WWG_SWP_")==0)ObjectDelete(0,nm);
     }
   g_SwpDrawn=false;
  }

//--- Ist die Kerze bei shift ein Swing-Punkt? Sie muss die Nachbarn auf
//--- BEIDEN Seiten ueberragen - deshalb steht ein Swing erst fest, wenn
//--- rechts von ihm genug Kerzen geschlossen haben.
bool Swp_IsSwing(string sym,int tf,int shift,int wide,bool wantHigh)
  {
   double v=(wantHigh?iHigh(sym,tf,shift):iLow(sym,tf,shift));
   if(v<=0)return false;
   for(int d=1;d<=wide;d++)
     {
      double l=(wantHigh?iHigh(sym,tf,shift+d):iLow(sym,tf,shift+d));
      double r=(wantHigh?iHigh(sym,tf,shift-d):iLow(sym,tf,shift-d));
      if(l<=0||r<=0)return false;
      if(wantHigh){if(l>=v||r>=v)return false;}
      else        {if(l<=v||r<=v)return false;}
     }
   return true;
  }

//--- Bis zu welcher Kerze die Box laufen darf. Rueckgabe ist ein Shift;
//--- 0 heisst "bis zur laufenden Kerze".
int Swp_BoxEndShift(string sym,int tf,int sweepShift,double level,double tip,bool wantHigh)
  {
   if(Sweep_BoxEnd==SWPE_BARS)
     {
      int nb=(int)Sweep_EndBars; if(nb<1)nb=1;
      int e=sweepShift-nb;
      return (e<0?0:e);
     }
   if(Sweep_BoxEnd==SWPE_BREAK)
     {
      //--- Eine Kerze schliesst jenseits des abgeholten Niveaus - damit ist der
      //--- Sweep verbraucht, der Kurs hat das Niveau wirklich genommen.
      for(int s=sweepShift-1;s>=0;s--)
        {
         double c=iClose(sym,tf,s);
         if(c<=0)continue;
         if(wantHigh){if(c>level)return s;}
         else        {if(c<level)return s;}
        }
      return 0;
     }
   if(Sweep_BoxEnd==SWPE_EXCEED)
     {
      //--- Die Spitze der Sweep-Kerze wird ueberboten: es gibt einen neuen,
      //--- weiter reichenden Sweep, der alte ist damit erledigt.
      for(int s2=sweepShift-1;s2>=0;s2--)
        {
         double v=(wantHigh?iHigh(sym,tf,s2):iLow(sym,tf,s2));
         if(v<=0)continue;
         if(wantHigh){if(v>tip)return s2;}
         else        {if(v<tip)return s2;}
        }
      return 0;
     }
   return 0;
  }

//--- Zeichnet einen gefundenen Sweep.
void Swp_Draw(string sym,int tf,int swingShift,int sweepShift,double level,bool wantHigh,double atr)
  {
   datetime tSwing=iTime(sym,tf,swingShift);
   datetime tSweep=iTime(sym,tf,sweepShift);
   if(tSwing<=0||tSweep<=0)return;
   double hi=iHigh(sym,tf,sweepShift),lo=iLow(sym,tf,sweepShift);
   double op=iOpen(sym,tf,sweepShift),cl=iClose(sym,tf,sweepShift);
   if(hi<=0||lo<=0||op<=0||cl<=0)return;
   double tip=(wantHigh?hi:lo);
   string key=(wantHigh?"H_":"L_")+IntegerToString((int)tSweep);
   string info="";
   if(Sweep_Tooltip)
   info=(wantHigh?"Abgeholtes HOCH":"Abgeholtes TIEF")+" bei "+DoubleToString(level,(int)MarketInfo(sym,MODE_DIGITS))+
   ", geholt am "+TimeToString(tSweep,TIME_DATE|TIME_MINUTES)+". NUR ANZEIGE.";
   //--- 1) Die Linie auf dem abgeholten Niveau
   if(Sweep_ShowLine)
     {
      string nl="WWG_SWP_L"+key;
      datetime tEnd=(Sweep_LineToNow?iTime(sym,tf,0):tSweep);
      if(ObjectFind(0,nl)<0){ObjectCreate(0,nl,OBJ_TREND,0,tSwing,level,tEnd,level);g_MACreated=true;}
      ObjectSetInteger(0,nl,OBJPROP_TIME1,tSwing);
      ObjectSetDouble(0,nl,OBJPROP_PRICE1,level);
      ObjectSetInteger(0,nl,OBJPROP_TIME2,tEnd);
      ObjectSetDouble(0,nl,OBJPROP_PRICE2,level);
      ObjectSetInteger(0,nl,OBJPROP_COLOR,wantHigh?Sweep_LineColorHigh:Sweep_LineColorLow);
      int lw=Sweep_LineWidth; if(lw<1)lw=1; if(lw>5)lw=5;
      ObjectSetInteger(0,nl,OBJPROP_WIDTH,lw);
      ObjectSetInteger(0,nl,OBJPROP_STYLE,(int)Sweep_LineStyle);
      ObjectSetInteger(0,nl,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,nl,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nl,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nl,OBJPROP_BACK,false);
      if(Sweep_Tooltip)ObjectSetString(0,nl,OBJPROP_TOOLTIP,info);
     }
   //--- 2) Der Pfeil ueber bzw. unter der Sweep-Kerze
   if(Sweep_ShowArrow)
     {
      string na="WWG_SWP_A"+key;
      double off=(atr>0?atr*Sweep_ArrowOffsetATR:0);
      if(off<=0)off=(hi-lo)*0.5;
      double pos=(wantHigh?(hi+off):(lo-off));
      if(ObjectFind(0,na)<0){ObjectCreate(0,na,OBJ_ARROW,0,tSweep,pos);g_MACreated=true;}
      ObjectSetInteger(0,na,OBJPROP_TIME1,tSweep);
      ObjectSetDouble(0,na,OBJPROP_PRICE1,pos);
      ObjectSetInteger(0,na,OBJPROP_ARROWCODE,wantHigh?Sweep_ArrowCodeHigh:Sweep_ArrowCodeLow);
      ObjectSetInteger(0,na,OBJPROP_COLOR,wantHigh?Sweep_ArrowColorHigh:Sweep_ArrowColorLow);
      int aw=Sweep_ArrowWidth; if(aw<1)aw=1; if(aw>5)aw=5;
      ObjectSetInteger(0,na,OBJPROP_WIDTH,aw);
      ObjectSetInteger(0,na,OBJPROP_ANCHOR,wantHigh?ANCHOR_BOTTOM:ANCHOR_TOP);
      ObjectSetInteger(0,na,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,na,OBJPROP_HIDDEN,true);
      if(Sweep_Tooltip)ObjectSetString(0,na,OBJPROP_TOOLTIP,info);
     }
   //--- 3) Die Box
   if(Sweep_ShowBox)
     {
      //--- Oben und unten je nach Modus.
      double p1,p2;
      double bodyHi=MathMax(op,cl),bodyLo=MathMin(op,cl);
      if(Sweep_BoxMode==SWPB_BODY){p1=bodyHi;p2=bodyLo;}
      else if(Sweep_BoxMode==SWPB_WICK)
        {
         //--- Der Docht auf der SWEEP-SEITE, also der, der ueber das Niveau
         //--- hinausragt: beim geholten Hoch von der Oberkante des Koerpers bis zur
         //--- Spitze, beim geholten Tief spiegelbildlich der untere Docht.
         if(wantHigh){p1=hi;p2=bodyHi;}
         else        {p1=bodyLo;p2=lo;}
        }
      else if(Sweep_BoxMode==SWPB_WICK_OPP)
        {
         //--- Der Docht auf der GEGENSEITE. Beim geholten Hoch ist das der untere
         //--- Docht, beim geholten Tief der obere - also genau andersherum als
         //--- Modus 1. Das ist der Docht, der in die neue Richtung zeigt.
         if(wantHigh){p1=bodyLo;p2=lo;}
         else        {p1=hi;p2=bodyHi;}
        }
      else if(Sweep_BoxMode==SWPB_ZONE)
        {
         //--- Die Zone AUSSERHALB des Niveaus: nur der Teil, der darueber hinaus
         //--- ging - dort lagen die abgeholten Stopps.
         if(wantHigh){p1=hi;p2=level;}
         else        {p1=level;p2=lo;}
        }
      else if(Sweep_BoxMode==SWPB_ZONE_IN)
        {
         //--- Das Gegenstueck dazu: die Zone INNERHALB des Niveaus, vom Niveau bis
         //--- zum anderen Ende der Kerze. Beim geholten Hoch also vom Niveau nach
         //--- unten bis zum Tief der Sweep-Kerze, beim geholten Tief nach oben.
         if(wantHigh){p1=level;p2=lo;}
         else        {p1=hi;p2=level;}
        }
      else if(Sweep_BoxMode==SWPB_ZONE_CLS)
        {
         //--- Vom Niveau bis zum Schlusskurs: zeigt, wie weit der Kurs nach dem
         //--- Abholen zurueckgekommen ist. Schliesst die Kerze noch jenseits des
         //--- Niveaus, steht die Box auf der anderen Seite - dann war es kein
         //--- Sweep, sondern ein Ausbruch. Reihenfolge egal, MT4 sortiert selbst.
         p1=MathMax(level,cl);p2=MathMin(level,cl);
        }
      else{p1=hi;p2=lo;}
      //--- Wie weit nach rechts?
      int endShift=0;
      if(Sweep_BoxEnd!=SWPE_NEVER)endShift=Swp_BoxEndShift(sym,tf,sweepShift,level,tip,wantHigh);
      bool ended=(Sweep_BoxEnd!=SWPE_NEVER&&endShift>0);
      string nb2="WWG_SWP_B"+key;
      if(ended&&Sweep_HideEnded){ObjectDelete(0,nb2);}
      else
        {
         datetime tRight;
         if(ended)tRight=iTime(sym,tf,endShift);
         else
           {
            //--- Bis zur laufenden Kerze und noch ein Stueck darueber hinaus. Der
            //--- Bereich rechts vom Kurs hat keine Kerzen mehr, deshalb wird die
            //--- Zeit aus dem Kerzenabstand hochgerechnet.
            int ext=(int)Sweep_ExtendBars; if(ext<0)ext=0;
            tRight=iTime(sym,tf,0)+(datetime)(ext*tf*60);
           }
         if(ObjectFind(0,nb2)<0){ObjectCreate(0,nb2,OBJ_RECTANGLE,0,tSweep,p1,tRight,p2);g_MACreated=true;}
         ObjectSetInteger(0,nb2,OBJPROP_TIME1,tSweep);
         ObjectSetDouble(0,nb2,OBJPROP_PRICE1,p1);
         ObjectSetInteger(0,nb2,OBJPROP_TIME2,tRight);
         ObjectSetDouble(0,nb2,OBJPROP_PRICE2,p2);
         ObjectSetInteger(0,nb2,OBJPROP_COLOR,wantHigh?Sweep_BoxColorHigh:Sweep_BoxColorLow);
         int bw=Sweep_BoxBorderWidth; if(bw<1)bw=1; if(bw>5)bw=5;
         ObjectSetInteger(0,nb2,OBJPROP_WIDTH,bw);
         ObjectSetInteger(0,nb2,OBJPROP_FILL,Sweep_BoxFill);
         ObjectSetInteger(0,nb2,OBJPROP_BACK,Sweep_BoxBack);
         ObjectSetInteger(0,nb2,OBJPROP_SELECTABLE,false);
         ObjectSetInteger(0,nb2,OBJPROP_HIDDEN,true);
         if(Sweep_Tooltip)ObjectSetString(0,nb2,OBJPROP_TOOLTIP,info);
        }
     }
  }

//--- Sucht eine Richtung ab und zeichnet die ausgewaehlten Treffer.
void Swp_Scan(string sym,int tf,int n,bool wantHigh,double atr)
  {
   int wide=(int)Sweep_SwingBars; if(wide<1)wide=1;
   int maxAfter=(int)Sweep_MaxBars; if(maxAfter<1)maxAfter=1;
   int keep=(int)Sweep_KeepCount; if(keep<1)keep=1;
   //--- Erst alle Treffer einsammeln, dann auswaehlen. Bei "die neuesten"
   //--- wird wie frueher unterwegs abgebrochen, "die extremsten" braucht
   //--- dagegen das ganze Feld.
   int    cSwing[200];
   int    cSweep[200];
   double cLevel[200];
   double cRank[200];
   //--- Vorbelegen, sonst meldet der Compiler zu Recht ungesetzte Felder.
   ArrayInitialize(cSwing,0);
   ArrayInitialize(cSweep,0);
   ArrayInitialize(cLevel,0);
   ArrayInitialize(cRank,0);
   int cnt=0;
   //--- Von der Gegenwart nach hinten laufen, dann sind die ersten Treffer
   //--- die juengsten.
   for(int s=wide+1;s<=n-wide;s++)
     {
      if(!Swp_IsSwing(sym,tf,s,wide,wantHigh))continue;
      double level=(wantHigh?iHigh(sym,tf,s):iLow(sym,tf,s));
      if(level<=0)continue;
      //--- Wer holt das Niveau ab? Die erste Kerze danach, die mit dem Docht
      //--- darueber hinausgeht.
      int hit=-1;
      int stop=s-maxAfter; if(stop<0)stop=0;
      for(int b=s-1;b>=stop;b--)
        {
         double v=(wantHigh?iHigh(sym,tf,b):iLow(sym,tf,b));
         if(v<=0)continue;
         if(wantHigh?(v>level):(v<level))
           {
            if(Sweep_RequireCloseBack)
              {
               double c=iClose(sym,tf,b);
               if(c<=0)continue;
               //--- Echter Sweep: der Docht war drueber, der Schluss ist wieder zurueck.
               if(wantHigh?(c>=level):(c<=level))break;
              }
            hit=b;
            break;
           }
        }
      if(hit<0)continue;
      if(cnt<200)
        {
         cSwing[cnt]=s;cSweep[cnt]=hit;cLevel[cnt]=level;
         //--- Wonach sortiert wird. Absteigend, der groesste Rang kommt zuerst.
         if(Sweep_KeepMode==SWPK_EXTREME)cRank[cnt]=(wantHigh?level:-level);
         else if(Sweep_KeepMode==SWPK_OVER)
           {
            //--- Wie weit ist der Docht ueber das Niveau hinausgegangen?
            double tipS=(wantHigh?iHigh(sym,tf,hit):iLow(sym,tf,hit));
            cRank[cnt]=(wantHigh?(tipS-level):(level-tipS));
           }
         else cRank[cnt]=-(double)s;   // je kleiner der Shift, desto neuer
         cnt++;
        }
      //--- Bei "die neuesten" reicht das erste Paket, der Rest waere Rechenzeit.
      if(Sweep_KeepMode==SWPK_NEW&&cnt>=keep)break;
     }
   if(cnt<=0)return;
   //--- Absteigend sortieren, dann stehen die gewuenschten vorn.
   for(int ia=0;ia<cnt-1;ia++)
   for(int ib=ia+1;ib<cnt;ib++)
   if(cRank[ib]>cRank[ia])
     {
      double rt=cRank[ia];cRank[ia]=cRank[ib];cRank[ib]=rt;
      double lt=cLevel[ia];cLevel[ia]=cLevel[ib];cLevel[ib]=lt;
      int it=cSwing[ia];cSwing[ia]=cSwing[ib];cSwing[ib]=it;
      it=cSweep[ia];cSweep[ia]=cSweep[ib];cSweep[ib]=it;
     }
   int take=keep; if(take>cnt)take=cnt;
   for(int d=0;d<take;d++)
     {
      Swp_Draw(sym,tf,cSwing[d],cSweep[d],cLevel[d],wantHigh,atr);
      //--- Meldung nur fuer einen frischen Sweep auf der zuletzt geschlossenen
      //--- Kerze, und je Richtung genau einmal.
      if(Sweep_Alert&&cSweep[d]==1)
        {
         datetime tk=iTime(sym,tf,cSweep[d]);
         datetime last=(wantHigh?g_SwpAlertHigh:g_SwpAlertLow);
         if(tk>0&&tk!=last)
           {
            if(wantHigh)g_SwpAlertHigh=tk; else g_SwpAlertLow=tk;
            Alert((wantHigh?Sweep_Alert_High:Sweep_Alert_Low)+" | "+sym+" | "+MA_TfText(tf)+" | "+
            DoubleToString(cLevel[d],(int)MarketInfo(sym,MODE_DIGITS)));
           }
        }
     }
  }

void Swp_UpdateAll()
  {
   if(!Sweep_Active)
     {
      if(g_SwpDrawn){Swp_RemoveAll();g_SwpLastBar=0;}
      return;
     }
   string sym=Symbol();
   int tf=Swp_Tf();
   datetime bar0=iTime(sym,tf,0);
   if(bar0<=0)return;
   int n=(int)Sweep_Bars;
   int avail=iBars(sym,tf)-5;
   if(avail<30)return;
   if(n>avail)n=avail;
   //--- Die Boxen laufen bis zur aktuellen Kerze mit, deshalb wird auch ohne
   //--- neue Kerze nachgezogen - aber nur die Lage, nicht die ganze Suche.
   bool newBar=(bar0!=g_SwpLastBar);
   if(!newBar&&g_SwpDrawn)return;
   g_SwpLastBar=bar0;
   Swp_RemoveAll();
   //--- Der Abstand des Pfeils haengt am ATR, damit er auf BTCUSD genauso
   //--- sitzt wie auf EURUSD.
   int ap=Sig_OffsetATRPeriod; if(ap<1)ap=14;
   double atr=ATR_Compute(sym,tf,ap,0);
   if(Sweep_DoHighs)Swp_Scan(sym,tf,n,true ,atr);
   if(Sweep_DoLows) Swp_Scan(sym,tf,n,false,atr);
   g_SwpDrawn=true;
   ChartRedraw();
  }

int Xtr_Tf(){ int t=(int)Xtr_Timeframe; if(t<=0)return (int)Period(); return t; }

void Xtr_RemoveAll()
  {
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      if(StringFind(nm,"WWG_XTR_")==0)ObjectDelete(0,nm);
     }
   g_XtrDrawn=false;
  }

//--- Die Preisspanne der Box nach dem eingestellten Modus. p1 ist immer die
//--- Oberkante, p2 die Unterkante.
void Xtr_BoxRange(double hi,double lo,double op,double cl,bool wantHigh,
double atr,double &p1,double &p2)
  {
   double bodyHi=MathMax(op,cl),bodyLo=MathMin(op,cl);
   if(Xtr_BoxMode==XTRB_WICK_UP){p1=hi;p2=bodyHi;return;}
   if(Xtr_BoxMode==XTRB_WICK_DN){p1=bodyLo;p2=lo;return;}
   if(Xtr_BoxMode==XTRB_BODY)   {p1=bodyHi;p2=bodyLo;return;}
   if(Xtr_BoxMode==XTRB_WICK_EXT)
     {
      //--- Der Docht, der zur Extremseite zeigt: beim Hoch der obere.
      if(wantHigh){p1=hi;p2=bodyHi;} else {p1=bodyLo;p2=lo;}
      return;
     }
   if(Xtr_BoxMode==XTRB_WICK_OPP)
     {
      if(wantHigh){p1=bodyLo;p2=lo;} else {p1=hi;p2=bodyHi;}
      return;
     }
   if(Xtr_BoxMode==XTRB_ATR)
     {
      //--- Eine feste Hoehe ab der Spitze nach innen. Damit ist die Zone auf
      //--- jedem Symbol gleich dick, egal wie gross die Kerze gerade ist.
      double h=(atr>0?atr*Xtr_BoxHeightATR:0);
      if(h<=0)h=hi-lo;
      if(h<=0)h=Point*10;
      if(wantHigh){p1=hi;p2=hi-h;} else {p1=lo+h;p2=lo;}
      return;
     }
   p1=hi;p2=lo;
  }

//--- Wie tief dringt die Kerze in die Box ein, in Prozent der Boxhoehe?
//--- Gemessen wird von der AUSSENKANTE aus, also von der Seite, von der die
//--- Kerze kommt: beim HOCH von unten, beim TIEF von oben. Negativ heisst,
//--- dass die Kerze die Zone gar nicht erreicht hat.
void Xtr_Depth(string sym,int tf,int shift,bool wantHigh,double top,double bot,
double &wickPct,double &bodyPct)
  {
   wickPct=-1;bodyPct=-1;
   double H=top-bot;
   if(H<=0)return;
   double h=iHigh(sym,tf,shift),l=iLow(sym,tf,shift);
   double o=iOpen(sym,tf,shift),c=iClose(sym,tf,shift);
   if(h<=0||l<=0||o<=0||c<=0)return;
   double bodyHi=MathMax(o,c),bodyLo=MathMin(o,c);
   if(wantHigh)
     {
      wickPct=100.0*(h-bot)/H;
      bodyPct=100.0*(bodyHi-bot)/H;
     }
   else
     {
      wickPct=100.0*(top-l)/H;
      bodyPct=100.0*(top-bodyLo)/H;
     }
  }

//--- Ist die Kerze in die Box eingetaucht? Die Auswahlliste sagt, was
//--- dafuer reicht, die Prozentgrenzen sagen, wie tief es sein darf.
bool Xtr_IsInside(string sym,int tf,int shift,bool wantHigh,double top,double bot)
  {
   double h=iHigh(sym,tf,shift),l=iLow(sym,tf,shift);
   double o=iOpen(sym,tf,shift),c=iClose(sym,tf,shift);
   if(h<=0||l<=0||o<=0||c<=0)return false;
   double bodyHi=MathMax(o,c),bodyLo=MathMin(o,c);
   bool inside=false;
   if(Xtr_EnterRef==XTRE_BODY)       inside=(wantHigh?(bodyHi>=bot):(bodyLo<=top));
   else if(Xtr_EnterRef==XTRE_CLOSE) inside=(wantHigh?(c>=bot):(c<=top));
   else                              inside=(wantHigh?(h>=bot):(l<=top));
   if(!inside)return false;
   //--- Die Kerze muss auch auf der richtigen Seite bleiben: eine, die schon
   //--- komplett jenseits der Box steht, ist nicht "eingetaucht".
   if(wantHigh){if(l>top)return false;}
   else        {if(h<bot)return false;}
   double wp=-1,bp=-1;
   Xtr_Depth(sym,tf,shift,wantHigh,top,bot,wp,bp);
   if(wp<0)return true;
   if(Xtr_TouchMinPct_Use     &&wp<Xtr_TouchMinPct)     return false;
   if(Xtr_TouchMaxWickPct_Use &&wp>Xtr_TouchMaxWickPct) return false;
   if(Xtr_TouchMaxBodyPct_Use &&bp>Xtr_TouchMaxBodyPct) return false;
   return true;
  }

//--- Liegt die Kerze wieder ausserhalb der Box, auf der Seite, von der sie
//--- gekommen ist? Beim HOCH also unterhalb, beim TIEF oberhalb.
bool Xtr_IsOutside(string sym,int tf,int shift,bool wantHigh,double top,double bot)
  {
   double h=iHigh(sym,tf,shift),l=iLow(sym,tf,shift);
   double o=iOpen(sym,tf,shift),c=iClose(sym,tf,shift);
   if(h<=0||l<=0||o<=0||c<=0)return false;
   double bodyHi=MathMax(o,c),bodyLo=MathMin(o,c);
   if(Xtr_ExitRef==XTRX_BODY)  return (wantHigh?(bodyHi<bot):(bodyLo>top));
   if(Xtr_ExitRef==XTRX_CANDLE)return (wantHigh?(h<bot):(l>top));
   return (wantHigh?(c<bot):(c>top));
  }

//--- Ab welcher Kerze gilt die Box als verbraucht? 0 = sie gilt noch. Die
//--- laufende Kerze zaehlt nicht mit, solange sie nicht geschlossen ist.
int Xtr_InvalidShift(string sym,int tf,int ex,bool wantHigh,double top,double bot)
  {
   if(Xtr_Invalidate==XTRI_NEVER)return 0;
   for(int s=ex-1;s>=1;s--)
     {
      double c=iClose(sym,tf,s);
      if(c<=0)continue;
      if(Xtr_Invalidate==XTRI_THROUGH)
        {
         //--- Komplett durch die Box hindurch geschlossen: die Zone hat nicht
         //--- gehalten. Beim HOCH nach oben heraus, beim TIEF nach unten.
         if(wantHigh){if(c>top)return s;}
         else        {if(c<bot)return s;}
         continue;
        }
      double wp=-1,bp=-1;
      Xtr_Depth(sym,tf,s,wantHigh,top,bot,wp,bp);
      if(wp<0)continue;
      if(Xtr_Invalidate==XTRI_BODY_DEEP){ if(bp>Xtr_InvalidBodyPct)return s; }
      else                              { if(wp>Xtr_InvalidWickPct)return s; }
     }
   return 0;
  }

//--- Erfuellt die Kerze bei shift die eingestellte Pfeil-Regel?
bool Xtr_ArrowHit(string sym,int tf,int shift,bool wantHigh,
double top,double bot,double tip)
  {
   double c=iClose(sym,tf,shift);
   if(c<=0)return false;
   if(Xtr_ArrowRule==XTRA_TOUCH)
     {
      //--- Angetippt und abgelehnt: DIESELBE Kerze taucht in die Zone ein und
      //--- schliesst wieder davor. Was Eintauchen und Verlassen genau heisst,
      //--- steht in Xtr_EnterRef und Xtr_ExitRef.
      return (Xtr_IsInside(sym,tf,shift,wantHigh,top,bot)&&
      Xtr_IsOutside(sym,tf,shift,wantHigh,top,bot));
     }
   if(Xtr_ArrowRule==XTRA_REJECT)
     {
      //--- Nur das Verlassen zaehlt, egal ob die Zone beruehrt wurde.
      return Xtr_IsOutside(sym,tf,shift,wantHigh,top,bot);
     }
   if(Xtr_ArrowRule==XTRA_BREAK)
     {
      //--- Ausbruch: der Schluss liegt jenseits der Box, in Extremrichtung.
      if(wantHigh)return (c>top);
      return (c<bot);
     }
   if(Xtr_ArrowRule==XTRA_REENTRY)
     {
      //--- Der Moment des Verlassens: die Kerze davor sass noch in der Box,
      //--- diese hier schliesst wieder draussen. Damit bekommt jede Welle aus
      //--- Hineinlaufen und Herauskommen genau einen Pfeil - auch dann, wenn
      //--- die austretende Kerze selbst nicht mehr in die Zone reicht.
      if(!Xtr_IsOutside(sym,tf,shift,wantHigh,top,bot))return false;
      if(Xtr_IsInside(sym,tf,shift,wantHigh,top,bot))return true;
      return Xtr_IsInside(sym,tf,shift+1,wantHigh,top,bot);
     }
   //--- XTRA_TIP: der Schluss liegt jenseits der Spitze selbst.
   if(wantHigh)return (c>tip);
   return (c<tip);
  }

//--- Eine einzelne Kursmarke: waagerechter Strahl plus Beschriftung am
//--- rechten Ende. Der Preis steht im Text - in die Preisskala rechts kann
//--- ein EA nicht schreiben, dafuer gibt MT4 keine Schnittstelle her.
void Xtr_Mark(string sym,int tf,string nm,datetime tLeft,datetime tRight,
datetime tText,double price,color col,int style,
string label,int dg,string info)
  {
   if(price<=0)return;
   if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_TREND,0,tLeft,price,tRight,price);g_MACreated=true;}
   ObjectSetInteger(0,nm,OBJPROP_TIME1,tLeft);
   ObjectSetDouble(0,nm,OBJPROP_PRICE1,price);
   ObjectSetInteger(0,nm,OBJPROP_TIME2,tRight);
   ObjectSetDouble(0,nm,OBJPROP_PRICE2,price);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,col);
   int w=Xtr_MarkWidth; if(w<1)w=1; if(w>5)w=5;
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,w);
   ObjectSetInteger(0,nm,OBJPROP_STYLE,style);
   ObjectSetInteger(0,nm,OBJPROP_RAY_RIGHT,Xtr_MarkRay);
   ObjectSetInteger(0,nm,OBJPROP_RAY_LEFT,false);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,nm,OBJPROP_BACK,false);
   if(Xtr_Tooltip)ObjectSetString(0,nm,OBJPROP_TOOLTIP,info);
   if(!Xtr_MarkShowText)return;
   string t=label;
   if(Xtr_MarkShowPrice)t=t+"  "+DoubleToString(price,dg);
   string nt=nm+"X";
   if(ObjectFind(0,nt)<0){ObjectCreate(0,nt,OBJ_TEXT,0,tText,price);g_MACreated=true;}
   ObjectSetInteger(0,nt,OBJPROP_TIME1,tText);
   ObjectSetDouble(0,nt,OBJPROP_PRICE1,price);
   ObjectSetString(0,nt,OBJPROP_TEXT,t);
   ObjectSetString(0,nt,OBJPROP_FONT,"Arial Bold");
   int ts=Xtr_MarkTextSize; if(ts<5)ts=5; if(ts>30)ts=30;
   ObjectSetInteger(0,nt,OBJPROP_FONTSIZE,ts);
   ObjectSetInteger(0,nt,OBJPROP_COLOR,col);
   ObjectSetInteger(0,nt,OBJPROP_ANCHOR,ANCHOR_LEFT);
   ObjectSetInteger(0,nt,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nt,OBJPROP_HIDDEN,true);
   if(Xtr_Tooltip)ObjectSetString(0,nt,OBJPROP_TOOLTIP,info);
  }

//--- Setzt den Vorsatz vor die Rolle: Zeitrahmen und freier Text.
string Xtr_MarkLabel(int tf,string role)
  {
   string p="";
   if(Xtr_MarkTextTF)p="-"+MA_TfText(tf);
   p=p+Xtr_MarkTextPrefix;
   if(StringLen(p)<=0)p="-";
   return p+role;
  }

//--- Sucht den Extrempunkt einer Richtung und zeichnet Linie, Box, Pfeile.
void Xtr_Draw(string sym,int tf,int n,bool wantHigh,double atr)
  {
   //--- Ab welcher Kerze wird gesucht? 0 nimmt die laufende mit - dann steht der
   //--- Pfeil schon unter der Kerze, waehrend sie das neue Tief gerade macht.
   int stX=(Xtr_UseRunning?0:1);
   int ex=(wantHigh?iHighest(sym,tf,MODE_HIGH,n,stX):iLowest(sym,tf,MODE_LOW,n,stX));
   if(ex<0)return;
   double hi=iHigh(sym,tf,ex),lo=iLow(sym,tf,ex);
   double op=iOpen(sym,tf,ex),cl=iClose(sym,tf,ex);
   if(hi<=0||lo<=0||op<=0||cl<=0)return;
   datetime tEx=iTime(sym,tf,ex);
   if(tEx<=0)return;
   double tip=(wantHigh?hi:lo);
   double p1=0,p2=0;
   Xtr_BoxRange(hi,lo,op,cl,wantHigh,atr,p1,p2);
   double top=MathMax(p1,p2),bot=MathMin(p1,p2);
   int dg=(int)MarketInfo(sym,MODE_DIGITS);
   string key=(wantHigh?"H":"L");
   string info="";
   if(Xtr_Tooltip)
   info=(wantHigh?"Hoechster":"Tiefster")+" Punkt der letzten "+IntegerToString(n)+
   " Kerzen ("+MA_TfText(tf)+"): "+DoubleToString(tip,dg)+
   ", vom "+TimeToString(tEx,TIME_DATE|TIME_MINUTES)+". NUR ANZEIGE.";
   //--- Wie weit reicht die Box nach links und nach rechts? Rechts vom Kurs
   //--- gibt es keine Kerzen mehr, deshalb wird die Zeit hochgerechnet.
   int ext=(int)Xtr_ExtendBars; if(ext<0)ext=0;
   datetime tRight=iTime(sym,tf,0)+(datetime)(ext*tf*60);
   datetime tLeft=tEx;
   if(Xtr_BoxFromLeft)
     {
      datetime tl=iTime(sym,tf,n-1);
      if(tl>0)tLeft=tl;
     }
   //--- Die Linie darf eine eigene Ausdehnung haben, damit sie zum Beispiel
   //--- weiter nach rechts laeuft als die Box.
   datetime tLineL=tLeft,tLineR=tRight;
   if(Xtr_LineOwnExtent)
     {
      int lext=(int)Xtr_LineExtendBars; if(lext<0)lext=0;
      tLineR=iTime(sym,tf,0)+(datetime)(lext*tf*60);
      tLineL=tEx;
      if(Xtr_LineFromLeft)
        {
         datetime tl2=iTime(sym,tf,n-1);
         if(tl2>0)tLineL=tl2;
        }
     }
   //--- 1) Die Linie genau auf der Spitze
   if(Xtr_ShowLine)
     {
      string nl="WWG_XTR_L"+key;
      if(ObjectFind(0,nl)<0){ObjectCreate(0,nl,OBJ_TREND,0,tLineL,tip,tLineR,tip);g_MACreated=true;}
      ObjectSetInteger(0,nl,OBJPROP_TIME1,tLineL);
      ObjectSetDouble(0,nl,OBJPROP_PRICE1,tip);
      ObjectSetInteger(0,nl,OBJPROP_TIME2,tLineR);
      ObjectSetDouble(0,nl,OBJPROP_PRICE2,tip);
      ObjectSetInteger(0,nl,OBJPROP_COLOR,wantHigh?Xtr_LineColorHigh:Xtr_LineColorLow);
      int lw=Xtr_LineWidth; if(lw<1)lw=1; if(lw>5)lw=5;
      ObjectSetInteger(0,nl,OBJPROP_WIDTH,lw);
      ObjectSetInteger(0,nl,OBJPROP_STYLE,(int)Xtr_LineStyle);
      ObjectSetInteger(0,nl,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,nl,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nl,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nl,OBJPROP_BACK,false);
      if(Xtr_Tooltip)ObjectSetString(0,nl,OBJPROP_TOOLTIP,info);
     }
   //--- 1b) Der Pfeil an der Extremkerze selbst. Der gehoert nicht zu den Pfeilen
   //--- weiter unten: die entscheiden sich an der Box, dieser sitzt auf der Spitze.
   if(Xtr_ShowTip)
     {
      string nt="WWG_XTR_T"+key;
      double toff=atr*Xtr_TipOffsetATR;
      if(toff<=0)toff=(hi-lo)*0.5;
      double pTip=(wantHigh?tip+toff:tip-toff);
      if(ObjectFind(0,nt)<0){ObjectCreate(0,nt,OBJ_ARROW,0,tEx,pTip);g_MACreated=true;}
      ObjectSetInteger(0,nt,OBJPROP_TIME1,tEx);
      ObjectSetDouble(0,nt,OBJPROP_PRICE1,pTip);
      ObjectSetInteger(0,nt,OBJPROP_ARROWCODE,(wantHigh?Xtr_TipCodeHigh:Xtr_TipCodeLow));
      ObjectSetInteger(0,nt,OBJPROP_COLOR,(wantHigh?Xtr_TipColorHigh:Xtr_TipColorLow));
      int tw=Xtr_TipWidth; if(tw<1)tw=1; if(tw>5)tw=5;
      ObjectSetInteger(0,nt,OBJPROP_WIDTH,tw);
      //--- Am HOCH haengt der Pfeil mit seiner Unterkante ueber der Kerze, am TIEF
      //--- mit seiner Oberkante darunter. Sonst setzt MT4 ihn mittig auf den Punkt
      //--- und die halbe Grafik steckt in der Kerze.
      ObjectSetInteger(0,nt,OBJPROP_ANCHOR,(wantHigh?ANCHOR_BOTTOM:ANCHOR_TOP));
      ObjectSetInteger(0,nt,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nt,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nt,OBJPROP_BACK,false);
      if(Xtr_Tooltip)ObjectSetString(0,nt,OBJPROP_TOOLTIP,info);
     }
   //--- Ist die Zone inzwischen verbraucht? Dann endet die Box dort, statt
   //--- weiterzulaufen - und auf Wunsch verschwindet sie ganz.
   int invShift=Xtr_InvalidShift(sym,tf,ex,wantHigh,top,bot);
   bool invalid=(invShift>0);
   datetime tBoxR=tRight;
   if(invalid)
     {
      datetime ti=iTime(sym,tf,invShift);
      if(ti>0)tBoxR=ti;
     }
   //--- 2) Die Box
   if(Xtr_ShowBox&&!(invalid&&Xtr_HideInvalid))
     {
      string nb="WWG_XTR_B"+key;
      if(ObjectFind(0,nb)<0){ObjectCreate(0,nb,OBJ_RECTANGLE,0,tLeft,top,tBoxR,bot);g_MACreated=true;}
      ObjectSetInteger(0,nb,OBJPROP_TIME1,tLeft);
      ObjectSetDouble(0,nb,OBJPROP_PRICE1,top);
      ObjectSetInteger(0,nb,OBJPROP_TIME2,tBoxR);
      ObjectSetDouble(0,nb,OBJPROP_PRICE2,bot);
      ObjectSetInteger(0,nb,OBJPROP_COLOR,wantHigh?Xtr_BoxColorHigh:Xtr_BoxColorLow);
      int bw=Xtr_BoxBorderWidth; if(bw<1)bw=1; if(bw>5)bw=5;
      ObjectSetInteger(0,nb,OBJPROP_WIDTH,bw);
      ObjectSetInteger(0,nb,OBJPROP_FILL,Xtr_BoxFill);
      ObjectSetInteger(0,nb,OBJPROP_BACK,Xtr_BoxBack);
      ObjectSetInteger(0,nb,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nb,OBJPROP_HIDDEN,true);
      if(Xtr_Tooltip)ObjectSetString(0,nb,OBJPROP_TOOLTIP,info);
     }
   //--- 2b) Die gestrichelte Mittellinie IN der Box. Sie endet mit der Box, ist
   //--- also etwas anderes als die Mittelmarke weiter unten, die als Strahl laeuft.
   if(Xtr_ShowBox&&Xtr_BoxMidline&&!(invalid&&Xtr_HideInvalid))
     {
      string nbm="WWG_XTR_BM"+key;
      double pMidBox=(top+bot)/2.0;
      if(ObjectFind(0,nbm)<0){ObjectCreate(0,nbm,OBJ_TREND,0,tLeft,pMidBox,tBoxR,pMidBox);g_MACreated=true;}
      ObjectSetInteger(0,nbm,OBJPROP_TIME1,tLeft);
      ObjectSetDouble(0,nbm,OBJPROP_PRICE1,pMidBox);
      ObjectSetInteger(0,nbm,OBJPROP_TIME2,tBoxR);
      ObjectSetDouble(0,nbm,OBJPROP_PRICE2,pMidBox);
      ObjectSetInteger(0,nbm,OBJPROP_COLOR,Xtr_BoxMidColor);
      int bmw=Xtr_BoxMidWidth; if(bmw<1)bmw=1; if(bmw>5)bmw=5;
      ObjectSetInteger(0,nbm,OBJPROP_WIDTH,bmw);
      ObjectSetInteger(0,nbm,OBJPROP_STYLE,(int)Xtr_BoxMidStyle);
      ObjectSetInteger(0,nbm,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,nbm,OBJPROP_RAY_LEFT,false);
      ObjectSetInteger(0,nbm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nbm,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nbm,OBJPROP_BACK,false);
      if(Xtr_Tooltip)ObjectSetString(0,nbm,OBJPROP_TOOLTIP,info);
     }
   //--- 3) Die Kursmarken an den Kanten der Box
   if(Xtr_ShowMarks)
     {
      //--- Wer ist Einstieg, wer ist Stopp? Der Einstieg ist immer die Kante, an
      //--- der der Kurs die Box verlaesst, der Stopp immer die am Extrempunkt.
      double pEntry=(wantHigh?bot:top);
      double pStop =(wantHigh?top:bot);
      double pMid  =(top+bot)/2.0;
      int mExt=(int)Xtr_MarkExtendBars; if(mExt<0)mExt=0;
      datetime tMarkR=(Xtr_MarkRay?iTime(sym,tf,0):iTime(sym,tf,0)+(datetime)(mExt*tf*60));
      int mTxt=(int)Xtr_MarkTextBars; if(mTxt<0)mTxt=0;
      datetime tMarkT=iTime(sym,tf,0)+(datetime)(mTxt*tf*60);
      int mSt=(int)Xtr_MarkStyle;
      if(Xtr_MarkEntry)
      Xtr_Mark(sym,tf,"WWG_XTR_ME"+key,tLeft,tMarkR,tMarkT,pEntry,
      Xtr_MarkColorEntry,mSt,
      Xtr_MarkLabel(tf,(wantHigh?Xtr_Text_ShortEntry:Xtr_Text_LongEntry)),dg,info);
      if(Xtr_MarkStop)
      Xtr_Mark(sym,tf,"WWG_XTR_MS"+key,tLeft,tMarkR,tMarkT,pStop,
      Xtr_MarkColorStop,mSt,
      Xtr_MarkLabel(tf,(wantHigh?Xtr_Text_ShortStop:Xtr_Text_LongStop)),dg,info);
      if(Xtr_MarkMid)
      Xtr_Mark(sym,tf,"WWG_XTR_MM"+key,tLeft,tMarkR,tMarkT,pMid,
      Xtr_MarkColorMid,(int)Xtr_MarkStyleMid,
      Xtr_MarkLabel(tf,Xtr_Text_Mid),dg,info);
      if(Xtr_MarkTP_Use)
        {
         //--- Das Ziel liegt um das Vielfache des Abstands Einstieg/Stopp weiter,
         //--- in Handelsrichtung: bei der Box am TIEF nach oben, sonst nach unten.
         double risk=MathAbs(pEntry-pStop);
         double pTP=(wantHigh?(pEntry-risk*Xtr_MarkTP_R):(pEntry+risk*Xtr_MarkTP_R));
         if(risk>0)
         Xtr_Mark(sym,tf,"WWG_XTR_MT"+key,tLeft,tMarkR,tMarkT,pTP,
         Xtr_MarkColorTP,mSt,Xtr_MarkLabel(tf,Xtr_Text_TP),dg,info);
        }
     }
   //--- 4) Die Pfeile an den Kerzen, die sich an der Zone entscheiden
   if(!Xtr_ShowArrow)return;
   int maxA=(int)Xtr_ArrowMax; if(maxA<1)maxA=1;
   int from=(Xtr_ArrowScope==XTRS_ALL?n-1:ex-1);
   if(from<0)return;
   int aShift[64];
   ArrayInitialize(aShift,0);
   int aCnt=0;
   //--- Ab der Ungueltigkeit wird auf Wunsch nichts mehr markiert.
   int aStop=0;
   if(invalid&&Xtr_InvalidStopArrows)aStop=invShift;
   //--- Ohne Neuscharfschaltung faengt jede Kerze frei an.
   bool armed=true;
   //--- Von hinten nach vorn laufen, dann stehen die aeltesten Treffer vorn.
   for(int s=from;s>=aStop;s--)
     {
      if(s==ex)continue;
      if(!armed)
        {
         //--- Erst wenn der Kurs wieder in die Box hineinlaeuft, ist der naechste
         //--- Pfeil frei. Die eintauchende Kerze selbst darf gleich mitzaehlen -
         //--- sonst faellt die Kerze weg, die eintaucht UND wieder herauskommt.
         if(!Xtr_IsInside(sym,tf,s,wantHigh,top,bot))continue;
         armed=true;
        }
      if(!Xtr_ArrowHit(sym,tf,s,wantHigh,top,bot,tip))continue;
      if(aCnt<64){aShift[aCnt]=s;aCnt++;}
      if(Xtr_ArrowRearm)armed=false;
     }
   if(aCnt<=0)return;
   //--- Welche davon bleiben stehen? Bei "die neuesten" das Ende der Liste, bei
   //--- "die ersten" der Anfang. Die beiden anderen Lesarten sortieren erst
   //--- nach Rang - dann steht vorn, was am weitesten gegangen ist.
   int start=0;
   int take=maxA; if(take>aCnt)take=aCnt;
   if(Xtr_ArrowPick==XTRP_EXTREME||Xtr_ArrowPick==XTRP_REJECT)
     {
      double aRank[64];
      ArrayInitialize(aRank,0);
      for(int r=0;r<aCnt;r++)
        {
         int sr=aShift[r];
         if(Xtr_ArrowPick==XTRP_EXTREME)
           {
            //--- Wie weit ist die Kerze selbst gegangen? Beim HOCH zaehlt das
            //--- hoechste Hoch, beim TIEF das tiefste Tief.
            double vr=(wantHigh?iHigh(sym,tf,sr):iLow(sym,tf,sr));
            aRank[r]=(wantHigh?vr:-vr);
           }
         else
           {
            //--- Wie weit lag der Schluss ausserhalb der Box? Je weiter, desto
            //--- deutlicher hat die Zone die Kerze abgewiesen.
            double cr=iClose(sym,tf,sr);
            aRank[r]=(wantHigh?(bot-cr):(cr-top));
           }
        }
      //--- Absteigend sortieren, der groesste Rang kommt nach vorn.
      for(int p=0;p<aCnt-1;p++)
      for(int q=p+1;q<aCnt;q++)
      if(aRank[q]>aRank[p])
        {
         double rt=aRank[p];aRank[p]=aRank[q];aRank[q]=rt;
         int it=aShift[p];aShift[p]=aShift[q];aShift[q]=it;
        }
     }
   else if(Xtr_ArrowPick==XTRP_NEW)start=aCnt-take;
   double off=(atr>0?atr*Xtr_ArrowOffsetATR:0);
   for(int k=0;k<take;k++)
     {
      int sh=aShift[start+k];
      datetime tk2=iTime(sym,tf,sh);
      if(tk2<=0)continue;
      double h2=iHigh(sym,tf,sh),l2=iLow(sym,tf,sh);
      if(h2<=0||l2<=0)continue;
      double o2=off; if(o2<=0)o2=(h2-l2)*0.5;
      double pos=(wantHigh?(h2+o2):(l2-o2));
      string na="WWG_XTR_A"+key+IntegerToString((int)tk2);
      if(ObjectFind(0,na)<0){ObjectCreate(0,na,OBJ_ARROW,0,tk2,pos);g_MACreated=true;}
      ObjectSetInteger(0,na,OBJPROP_TIME1,tk2);
      ObjectSetDouble(0,na,OBJPROP_PRICE1,pos);
      ObjectSetInteger(0,na,OBJPROP_ARROWCODE,wantHigh?Xtr_ArrowCodeHigh:Xtr_ArrowCodeLow);
      ObjectSetInteger(0,na,OBJPROP_COLOR,wantHigh?Xtr_ArrowColorHigh:Xtr_ArrowColorLow);
      int aw=Xtr_ArrowWidth; if(aw<1)aw=1; if(aw>5)aw=5;
      ObjectSetInteger(0,na,OBJPROP_WIDTH,aw);
      ObjectSetInteger(0,na,OBJPROP_ANCHOR,wantHigh?ANCHOR_BOTTOM:ANCHOR_TOP);
      ObjectSetInteger(0,na,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,na,OBJPROP_HIDDEN,true);
      if(Xtr_Tooltip)ObjectSetString(0,na,OBJPROP_TOOLTIP,info);
      //--- Der Text sitzt noch ein Stueck weiter aussen als der Pfeil, damit er
      //--- ihn nicht verdeckt.
      if(Xtr_ShowLabel)
        {
         string nt="WWG_XTR_T"+key+IntegerToString((int)tk2);
         double tpos=(wantHigh?(pos+o2*0.45):(pos-o2*0.45));
         if(ObjectFind(0,nt)<0){ObjectCreate(0,nt,OBJ_TEXT,0,tk2,tpos);g_MACreated=true;}
         ObjectSetInteger(0,nt,OBJPROP_TIME1,tk2);
         ObjectSetDouble(0,nt,OBJPROP_PRICE1,tpos);
         ObjectSetString(0,nt,OBJPROP_TEXT,(wantHigh?Xtr_Text_Sell:Xtr_Text_Buy));
         ObjectSetString(0,nt,OBJPROP_FONT,"Arial Bold");
         int ts=Xtr_LabelSize; if(ts<5)ts=5; if(ts>30)ts=30;
         ObjectSetInteger(0,nt,OBJPROP_FONTSIZE,ts);
         ObjectSetInteger(0,nt,OBJPROP_COLOR,wantHigh?Xtr_LabelColorHigh:Xtr_LabelColorLow);
         ObjectSetInteger(0,nt,OBJPROP_ANCHOR,wantHigh?ANCHOR_LOWER:ANCHOR_UPPER);
         ObjectSetInteger(0,nt,OBJPROP_SELECTABLE,false);
         ObjectSetInteger(0,nt,OBJPROP_HIDDEN,true);
         if(Xtr_Tooltip)ObjectSetString(0,nt,OBJPROP_TOOLTIP,info);
        }
      //--- Meldung nur fuer die zuletzt geschlossene Kerze, je Richtung einmal.
      if(Xtr_Alert&&sh==1)
        {
         datetime last=(wantHigh?g_XtrAlertHigh:g_XtrAlertLow);
         if(tk2!=last)
           {
            if(wantHigh)g_XtrAlertHigh=tk2; else g_XtrAlertLow=tk2;
            Alert((wantHigh?Xtr_Alert_High:Xtr_Alert_Low)+" | "+sym+" | "+MA_TfText(tf)+" | "+
            DoubleToString(tip,dg));
           }
        }
     }
  }

void Xtr_UpdateAll()
  {
   if(!Xtr_Active)
     {
      if(g_XtrDrawn){Xtr_RemoveAll();g_XtrLastBar=0;}
      return;
     }
   string sym=Symbol();
   int tf=Xtr_Tf();
   datetime bar0=iTime(sym,tf,0);
   if(bar0<=0)return;
   int n=(int)Xtr_Bars;
   int avail=iBars(sym,tf)-5;
   if(avail<30)return;
   if(n>avail)n=avail;
   //--- Die Box laeuft bis zur aktuellen Kerze mit, deshalb wird auch ohne
   //--- neue Kerze einmal nachgezogen.
   bool newBar=(bar0!=g_XtrLastBar);
   if(!newBar&&g_XtrDrawn)return;
   g_XtrLastBar=bar0;
   Xtr_RemoveAll();
   int ap=Sig_OffsetATRPeriod; if(ap<1)ap=14;
   double atr=ATR_Compute(sym,tf,ap,0);
   if(Xtr_DoHigh)Xtr_Draw(sym,tf,n,true ,atr);
   if(Xtr_DoLow) Xtr_Draw(sym,tf,n,false,atr);
   g_XtrDrawn=true;
   ChartRedraw();
  }

//--- Der OsMA-Wert zu einer Kerze des Signal-Zeitrahmens. Laeuft der OsMA
//--- auf einem anderen Zeitrahmen, wird die passende Kerze gesucht.
double Sig_OsMA_At(string sym,int tf,int otf,int shift)
  {
   if(shift<0)return EMPTY_VALUE;
   if(otf==tf)return iOsMA(sym,otf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,shift);
   datetime tt=iTime(sym,tf,shift);
   if(tt<=0)return EMPTY_VALUE;
   int osh=iBarShift(sym,otf,tt,false);
   if(osh<0)return EMPTY_VALUE;
   return iOsMA(sym,otf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,osh);
  }

//--- DIVERGENZ. Der Kurs macht ein neues Extrem, der Oszillator macht es
//--- nicht mehr mit - das klassische Zeichen dafuer, dass dem Zug die Kraft
//--- ausgeht. Gesucht wird der tiefste Tiefpunkt (bzw. hoechste Hochpunkt)
//--- der letzten Kerzen; unterbietet die Signalkerze ihn, der OsMA aber
//--- nicht, liegt eine Divergenz vor.
bool Sig_OsMA_Divergence(string sym,int tf,int k,int look,bool wantUp,int otf,double ov)
  {
   if(look<2)return false;
   int best=-1;
   double ext=0;
   for(int b=k+1;b<=k+look;b++)
     {
      double v=(wantUp?iLow(sym,tf,b):iHigh(sym,tf,b));
      if(v<=0)continue;
      if(best<0||(wantUp?(v<ext):(v>ext))){ext=v;best=b;}
     }
   if(best<0)return false;
   double now=(wantUp?iLow(sym,tf,k):iHigh(sym,tf,k));
   if(now<=0)return false;
   //--- Der Kurs muss den alten Extrempunkt wirklich ueberboten haben.
   if(wantUp){if(!(now<ext))return false;}
   else      {if(!(now>ext))return false;}
   //--- ... und der OsMA darf das NICHT mitgemacht haben.
   double ovOld=Sig_OsMA_At(sym,tf,otf,best);
   if(ovOld==EMPTY_VALUE)return false;
   return (wantUp?(ov>ovOld):(ov<ovOld));
  }

//--- Besteht das Signal die OsMA-Pruefung? info bekommt einen Satz fuer den
//--- Tooltip am Pfeil, damit man spaeter nachlesen kann, warum er da steht.
bool Sig_OsMA_Pass(string sym,int tf,int k,bool wantUp,int mode,double minDist,int divBars,string &info)
  {
   int otf=OSP_Tf();
   double ov  =Sig_OsMA_At(sym,tf,otf,k);
   if(ov==EMPTY_VALUE)return false;
   double ovP =Sig_OsMA_At(sym,tf,otf,k+1);
   double ovPP=Sig_OsMA_At(sym,tf,otf,k+2);
   bool osUp=(ov>minDist),osDn=(ov<-minDist);
   bool osRise=(ovP!=EMPTY_VALUE&&ov>ovP),osFall=(ovP!=EMPTY_VALUE&&ov<ovP);
   info=", OsMA "+((ov>=0)?"ueber":"unter")+" der Mittellinie und "+
   (osRise?"steigend":(osFall?"fallend":"unveraendert"));
   if(mode==(int)SIGOS_REVERSE)  return (wantUp?osDn:osUp);
   if(mode==(int)SIGOS_DIR)      return (wantUp?osRise:osFall);
   if(mode==(int)SIGOS_BOTH)     return (wantUp?(osUp&&osRise):(osDn&&osFall));
   if(mode==(int)SIGOS_REV_BOTH) return (wantUp?(osDn&&osRise):(osUp&&osFall));
   if(mode==(int)SIGOS_CROSS)
     {
      if(ovP==EMPTY_VALUE)return false;
      return (wantUp?(ovP<=0&&ov>0):(ovP>=0&&ov<0));
     }
   if(mode==(int)SIGOS_TURN)
     {
      if(ovP==EMPTY_VALUE||ovPP==EMPTY_VALUE)return false;
      return (wantUp?(ovP<ovPP&&ov>ovP):(ovP>ovPP&&ov<ovP));
     }
   if(mode==(int)SIGOS_DIVERGE)
     {
      if(!Sig_OsMA_Divergence(sym,tf,k,divBars,wantUp,otf,ov))return false;
      info=info+", Divergenz zum Kurs";
      return true;
     }
   //--- 0 = normal
   return (wantUp?osUp:osDn);
  }

//--- "HH:MM" in Minuten seit Mitternacht. Unbrauchbares gibt -1.
int Sig_HHMM(string s)
  {
   int p=StringFind(s,":");
   if(p<1)return -1;
   int h=(int)StringToInteger(StringSubstr(s,0,p));
   int m=(int)StringToInteger(StringSubstr(s,p+1));
   if(h<0||h>23||m<0||m>59)return -1;
   return h*60+m;
  }

//--- Liegt die Kerze in der erlaubten Spanne? Eine Spanne, die ueber
//--- Mitternacht geht (22:00 bis 03:00), wird richtig behandelt. Steht
//--- Unsinn in den Feldern, laesst der Filter alles durch, statt still
//--- jedes Signal zu schlucken.
bool Sig_TimeInWindow(datetime t)
  {
   int a=Sig_HHMM(Sig_TimeFrom),b=Sig_HHMM(Sig_TimeTo);
   if(a<0||b<0)return true;
   int cur=TimeHour(t)*60+TimeMinute(t);
   if(a<=b)return (cur>=a&&cur<=b);
   return (cur>=a||cur<=b);
  }

//--- Fortlaufende Tagesnummer, damit sich zwei Kerzen auf denselben Tag
//--- pruefen lassen, ohne Datum zu zerlegen.
int Sig_DayNr(datetime t){return (int)(t/86400);}

void Sig_ThinOut(datetime &tms[],int &dirs[],double &prcs[],int n,
int mode,int keep,int window,int tf,string prefix)
  {
   if(mode<=0||n<2)return;
   if(keep<1)keep=1;
   int secPerBar=tf*60; if(secPerBar<60)secPerBar=60;
   bool keepIt[];
   ArrayResize(keepIt,n);
   for(int a=0;a<n;a++)keepIt[a]=true;
   int i=0;
   while(i<n)
     {
      //--- Traube abstecken: gleiche Richtung, und falls ein Fenster gesetzt ist,
      //--- hoechstens so viele Kerzen ab der ersten der Traube.
      int j=i;
      while(j+1<n&&dirs[j+1]==dirs[i])
        {
         if(window>0)
           {
            int span=(int)((tms[j+1]-tms[i])/secPerBar);
            if(span>window)break;
           }
         j++;
        }
      int cnt=j-i+1;
      if(mode==(int)SIGTH_TREND||mode==(int)SIGTH_BETTER)
        {
         //--- Treppe. Der erste Pfeil der Traube bleibt immer stehen. Danach bleibt
         //--- nur, wer weiter geht als der zuletzt behaltene - entweder in
         //--- Signalrichtung (MIT dem Trend) oder dagegen (guenstigerer Einstieg).
         //--- Die Zahl "keep" spielt hier keine Rolle: die Treppe behaelt jede
         //--- Stufe, die wirklich eine ist.
         for(int f=i;f<=j;f++)keepIt[f]=false;
         keepIt[i]=true;
         double ref=prcs[i];
         for(int g=i+1;g<=j;g++)
           {
            bool ok;
            if(mode==(int)SIGTH_TREND)ok=((dirs[i]>0)?(prcs[g]>ref):(prcs[g]<ref));
            else                      ok=((dirs[i]>0)?(prcs[g]<ref):(prcs[g]>ref));
            if(ok){keepIt[g]=true;ref=prcs[g];}
           }
        }
      else if(cnt>keep)
        {
         for(int b=i;b<=j;b++)keepIt[b]=false;
         if(mode==(int)SIGTH_LAST)
           {
            //--- Die zeitlich letzten behalten.
            for(int c=j;c>j-keep&&c>=i;c--)keepIt[c]=true;
           }
         else
           {
            //--- Die extremsten behalten. Bei Kauf sitzt der Pfeil unter der Kerze,
            //--- der tiefste Wert ist also der extremste; bei Verkauf umgekehrt.
            for(int r=0;r<keep;r++)
              {
               int best=-1;
               for(int d=i;d<=j;d++)
                 {
                  if(keepIt[d])continue;
                  if(best<0){best=d;continue;}
                  if(dirs[i]>0){if(prcs[d]<prcs[best])best=d;}
                  else         {if(prcs[d]>prcs[best])best=d;}
                 }
               if(best<0)break;
               keepIt[best]=true;
              }
           }
        }
      i=j+1;
     }
   for(int e=0;e<n;e++)
     {
      if(keepIt[e])continue;
      string sfx=(dirs[e]>0?"B_":"S_")+IntegerToString((int)tms[e]);
      ObjectDelete(0,prefix+sfx);
      ObjectDelete(0,prefix+"T"+sfx);
     }
  }

//--- Ab V.214 kommt jeder Stufenwert aus einer eigenen Einstellung. Die
//--- Vorgaben sind genau die Zahlen, die bis V.213 fest im Code standen.
double RRL_MultOf(int i)
  {
   switch(i)
     {
      case 0: return RRL_V_N20; case 1: return RRL_V_N15; case 2: return RRL_V_N10; case 3: return RRL_V_MID;
      case 4: return RRL_V_05;  case 5: return RRL_V_10;  case 6: return RRL_V_15;  case 7: return RRL_V_20;
      case 8: return RRL_V_25;  case 9: return RRL_V_30;  case 10:return RRL_V_40;  case 11:return RRL_V_50;
      case 12:return RRL_V_60;  case 13:return RRL_V_70;  case 14:return RRL_V_80;  case 15:return RRL_V_90;
      case 16:return RRL_V_100;
     }
   return 0.0;
  }

//--- Der Wert einer Stufe ist einstellbar, die feste Beschriftung wuerde
//--- danach luegen. Darum wird sie ab V.214 aus dem Wert gebildet, sobald
//--- der Wert von seiner Vorgabe abweicht.
double RRL_DefMultOf(int i)
  {
   switch(i)
     {
      case 0: return -2.0; case 1: return -1.5; case 2: return -1.0; case 3: return -0.5;
      case 4: return  0.5; case 5: return  1.0; case 6: return  1.5; case 7: return 2.0;
      case 8: return  2.5; case 9: return  3.0; case 10:return  4.0; case 11:return 5.0;
      case 12:return  6.0; case 13:return  7.0; case 14:return  8.0; case 15:return 9.0;
      case 16:return 10.0;
     }
   return 0.0;
  }

//--- 2.00 wird zu 2R, 1.50 zu 1.5R - Nullen am Ende sehen im Chart falsch aus.
string RRL_FmtR(double v)
  {
   string s=DoubleToString(v,2);
   while(StringLen(s)>1&&StringSubstr(s,StringLen(s)-1,1)=="0")s=StringSubstr(s,0,StringLen(s)-1);
   if(StringLen(s)>1&&StringSubstr(s,StringLen(s)-1,1)==".")s=StringSubstr(s,0,StringLen(s)-1);
   return s+"R";
  }

string RRL_NameOf(int i)
  {
   if((int)RRL_LabelMode==(int)RRLB_VALUE)return RRL_FmtR(RRL_MultOf(i));
   if((int)RRL_LabelMode==(int)RRLB_AUTO&&MathAbs(RRL_MultOf(i)-RRL_DefMultOf(i))>0.0001)
   return RRL_FmtR(RRL_MultOf(i));
   switch(i)
     {
      case 0: return "-2R"; case 1: return "-1.5R"; case 2: return "-1R";  case 3: return "SL/2";
      case 4: return "0.5R";case 5: return "1R";    case 6: return "1.5R"; case 7: return "2R";
      case 8: return "2.5R";case 9: return "3R";    case 10:return "4R";   case 11:return "5R";
      case 12:return "6R";  case 13:return "7R";    case 14:return "8R";   case 15:return "9R";
      case 16:return "10R";
     }
   return "";
  }

//--- Der Sammelschalter nimmt alle Ziel-Stufen auf einmal weg. Einstiegs-
//--- und Stopplinie haengen nicht daran, die kommen aus RRL_Active.
bool RRL_OnOf(int i)
  {
   if(!RRL_LevelsMaster)return false;
   switch(i)
     {
      case 0: return RRL_L_N20; case 1: return RRL_L_N15; case 2: return RRL_L_N10; case 3: return RRL_L_MID;
      case 4: return RRL_L_05;  case 5: return RRL_L_10;  case 6: return RRL_L_15;  case 7: return RRL_L_20;
      case 8: return RRL_L_25;  case 9: return RRL_L_30;  case 10:return RRL_L_40;  case 11:return RRL_L_50;
      case 12:return RRL_L_60;  case 13:return RRL_L_70;  case 14:return RRL_L_80;  case 15:return RRL_L_90;
      case 16:return RRL_L_100;
     }
   return false;
  }

color RRL_ColorOf(int i)
  {
   switch(i)
     {
      case 0: return RRL_C_N20; case 1: return RRL_C_N15; case 2: return RRL_C_N10; case 3: return RRL_C_MID;
      case 4: return RRL_C_05;  case 5: return RRL_C_10;  case 6: return RRL_C_15;  case 7: return RRL_C_20;
      case 8: return RRL_C_25;  case 9: return RRL_C_30;  case 10:return RRL_C_40;  case 11:return RRL_C_50;
      case 12:return RRL_C_60;  case 13:return RRL_C_70;  case 14:return RRL_C_80;  case 15:return RRL_C_90;
      case 16:return RRL_C_100;
     }
   return clrWhite;
  }

string RRL_Head(datetime key){return "WWG_RRL_"+IntegerToString((int)key)+"_";}

void RRL_DeleteSet(datetime key)
  {
   string head=RRL_Head(key);
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      if(StringFind(nm,head)==0)ObjectDelete(0,nm);
     }
  }

void RRL_RemoveAll()
  {
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      if(StringFind(nm,"WWG_RRL_")==0)ObjectDelete(0,nm);
     }
   g_rrlSetN=0;
  }

//--- Jeder gezeichnete Satz wird gemerkt, aeltester zuerst. Was ueber die
//--- Grenze hinausgeht, verschwindet - sonst haengen an einem alten Chart
//--- irgendwann hunderte Linien.
void RRL_Register(datetime key,double entry,double sl,int dir)
  {
   for(int i=0;i<g_rrlSetN;i++)if(g_rrlSet[i]==key){g_rrlEntry[i]=entry;g_rrlSL[i]=sl;g_rrlDir[i]=dir;return;}
   if(g_rrlSetN<RRL_MAX_SETS){g_rrlSet[g_rrlSetN]=key;g_rrlEntry[g_rrlSetN]=entry;g_rrlSL[g_rrlSetN]=sl;g_rrlDir[g_rrlSetN]=dir;g_rrlSetN++;}
   int lim=(RRL_MaxSets>0?RRL_MaxSets:RRL_MAX_SETS);
   if(lim>RRL_MAX_SETS)lim=RRL_MAX_SETS;
   while(g_rrlSetN>lim)
     {
      RRL_DeleteSet(g_rrlSet[0]);
      for(int k=1;k<g_rrlSetN;k++){g_rrlSet[k-1]=g_rrlSet[k];g_rrlEntry[k-1]=g_rrlEntry[k];g_rrlSL[k-1]=g_rrlSL[k];g_rrlDir[k-1]=g_rrlDir[k];}
      g_rrlSetN--;
     }
  }

void RRL_Line(datetime key,int seq,datetime t1,datetime t2,double price,color clr,int width,int stil=-1)
  {
   string nm=RRL_Head(key)+"L"+IntegerToString(seq);
   if(ObjectFind(0,nm)<0)
     {
      if(!ObjectCreate(0,nm,OBJ_TREND,0,t1,price,t2,price))return;
      g_MACreated=true;
      ObjectSetInteger(0,nm,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,nm,OBJPROP_RAY_LEFT,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   //--- V.43: Linienart einstellbar. -1 = die Art der Hauptlinien.
   ObjectSetInteger(0,nm,OBJPROP_STYLE,(stil>=0?stil:(int)RRL_Style));
   ObjectSetInteger(0,nm,OBJPROP_TIME1,t1);
   ObjectSetDouble(0,nm,OBJPROP_PRICE1,price);
   ObjectSetInteger(0,nm,OBJPROP_TIME2,t2);
   ObjectSetDouble(0,nm,OBJPROP_PRICE2,price);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,clr);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,width);
   ObjectSetInteger(0,nm,OBJPROP_BACK,RRL_Background);
  }

void RRL_Text(datetime key,int seq,datetime t,double price,string txt,color clr)
  {
   string nm=RRL_Head(key)+"T"+IntegerToString(seq);
   if(ObjectFind(0,nm)<0)
     {
      if(!ObjectCreate(0,nm,OBJ_TEXT,0,t,price))return;
      g_MACreated=true;
      ObjectSetInteger(0,nm,OBJPROP_ANCHOR,ANCHOR_LEFT);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   ObjectSetInteger(0,nm,OBJPROP_TIME1,t);
   ObjectSetDouble(0,nm,OBJPROP_PRICE1,price);
   ObjectSetText(nm," "+txt,RRL_FontSize,"Arial",clr);
  }

//--- Der Stop, aus dem 1 R gerechnet wird.
double RRL_StopFor(string sym,int tf,int shift,bool up,double entry,double pip,double atr)
  {
   double buf=RRL_SLBufferPips*pip;
   if((int)RRL_SLMode==(int)RRSL_ATR)
     {
      double d=atr*RRL_SLATR;
      if(d<=0)d=buf;
      return (up?(entry-d):(entry+d));
     }
   double candle=(up?(iLow(sym,tf,shift)-buf):(iHigh(sym,tf,shift)+buf));
   if((int)RRL_SLMode==(int)RRSL_CANDLE)return candle;
   int look=RRL_SLSwingBars; if(look<1)look=1;
   if(up)
     {
      int il=iLowest(sym,tf,MODE_LOW,look,shift);
      if(il<0)return candle;
      return iLow(sym,tf,il)-buf;
     }
   int ih=iHighest(sym,tf,MODE_HIGH,look,shift);
   if(ih<0)return candle;
   return iHigh(sym,tf,ih)+buf;
  }

//--- Ein kompletter Satz Linien an einem Signalpfeil.
void RRL_DrawSet(string sym,int tf,int shift,bool up,double pip,double atr)
  {
   if(!g_RRLOn)return;
   datetime key=iTime(sym,tf,shift);
   if(key<=0)return;
   double entry=iClose(sym,tf,shift);
   if((int)RRL_EntryRef==(int)RREN_NEXT&&shift>0)
     {
      double nx=iOpen(sym,tf,shift-1);
      if(nx>0)entry=nx;
     }
   if(entry<=0)return;
   double sl=RRL_StopFor(sym,tf,shift,up,entry,pip,atr);
   double risk=MathAbs(entry-sl);
   if(risk<=0)return;
   int dir=(up?1:-1);
   RRL_EmitSet(sym,tf,shift,key,dir,entry,sl);
  }

//--- Der eigentliche Satz Linien. Steht seit V.211 fuer sich, weil ihn jetzt
//--- zwei Seiten brauchen: der Signalpfeil und die manuellen R-Level.
void RRL_EmitSet(string sym,int tf,int shift,datetime key,int dir,double entry,double sl)
  {
   double risk=MathAbs(entry-sl);
   if(risk<=0)return;
   //--- Wie weit nach rechts? Bei fester Zahl ab dem Signal, sonst ab der
   //--- laufenden Kerze. Rechts vom Kurs gibt es keine Kerzen mehr, deshalb
   //--- wird die Zeit dort hochgerechnet.
   int ext=RRL_ExtendBars; if(ext<0)ext=0;
   datetime t1=key;
   datetime t2;
   if((int)RRL_ExtendMode==(int)RREX_FIXED)
     {
      int es=shift-((ext<1)?1:ext);
      if(es>=0)t2=iTime(sym,tf,es);
      else t2=iTime(sym,tf,0)+(datetime)((-es)*tf*60);
     }
   else if((int)RRL_ExtendMode==(int)RREX_PLUS)t2=iTime(sym,tf,0)+(datetime)(ext*tf*60);
   else t2=iTime(sym,tf,0);
   if(t2<=t1)t2=iTime(sym,tf,0)+(datetime)(tf*60);
   if(t2<=t1)return;
   int lw=RRL_LineWidth; if(lw<1)lw=1; if(lw>5)lw=5;
   int vw=RRL_LevelWidth; if(vw<1)vw=1; if(vw>5)vw=5;
   int seq=0;
   RRL_Line(key,seq,t1,t2,entry,RRL_EntryColor,lw);
   if(RRL_Labels)RRL_Text(key,seq,t2,entry,RRL_TextEntry,RRL_EntryColor);
   seq++;
   //--- Die Stopplinie IST -1 R. Sie bekommt darum auf Wunsch gleich diese
   //--- Beschriftung, und die Stufe -1 R weiter unten wird uebersprungen -
   //--- sonst laegen zwei Linien auf demselben Kurs uebereinander.
   RRL_Line(key,seq,t1,t2,sl,RRL_SlColor,lw);
   if(RRL_Labels)RRL_Text(key,seq,t2,sl,(RRL_SLIsMinus1R?RRL_TextSLR:RRL_TextSL),RRL_SlColor);
   seq++;
   for(int i=0;i<17;i++)
     {
      if(!RRL_OnOf(i))continue;
      //--- i == 2 ist die Stufe -1 R und damit genau die Stopplinie von oben.
      if(i==2&&RRL_SLIsMinus1R)continue;
      double price=entry+dir*RRL_MultOf(i)*risk;
      if(price<=0)continue;
      bool halbR=(MathAbs(RRL_MultOf(i)-MathRound(RRL_MultOf(i)))>0.0001);
      RRL_Line(key,seq,t1,t2,price,RRL_ColorOf(i),vw,(int)(halbR?RRL_HalbStyle:RRL_LevelStyle));
      if(RRL_Labels)RRL_Text(key,seq,t2,price,RRL_NameOf(i),RRL_ColorOf(i));
      seq++;
     }
   RRL_Register(key,entry,sl,dir);
  }

void RRL_Unregister(datetime key)
  {
   for(int i=0;i<g_rrlSetN;i++)
     {
      if(g_rrlSet[i]!=key)continue;
      for(int k=i+1;k<g_rrlSetN;k++)
      {g_rrlSet[k-1]=g_rrlSet[k];g_rrlEntry[k-1]=g_rrlEntry[k];g_rrlSL[k-1]=g_rrlSL[k];g_rrlDir[k-1]=g_rrlDir[k];}
      g_rrlSetN--;
      return;
     }
  }

void Sig_UpdateAll()
  {
   //--- Ebenso der SIG-Knopf fuer die Pfeile.
   if(!g_SigOn){if(g_SigDrawn>0||g_SigLastBar>0){Sig_RemoveAll();RRL_RemoveAll();g_SigLastBar=0;g_SigScanned=0;}return;}
   //--- Der RR-Knopf steht auf AUS oder der Block ist abgeschaltet: die Linien
   //--- kommen weg, die Pfeile bleiben. Beides haengt bewusst getrennt.
   if(!g_RRLOn&&g_rrlSetN>0)RRL_RemoveAll();
   string sym=Symbol();
   int tfUse=((int)Sig_Timeframe<=0)?Period():(int)Sig_Timeframe;
   datetime bar0=iTime(sym,tfUse,0);
   if(bar0<=0)return;
   int n=Sig_Bars;if(n<10)n=10;if(n>2000)n=2000;
   int avail=iBars(sym,tfUse)-5;
   //--- WICHTIG: hier wird NICHTS gemerkt und NICHTS geloescht. Direkt nach dem
   //--- Aufziehen hat MT4 die Historie noch nicht geladen, avail ist dann winzig.
   //--- Bis V.162 stand der Merker in dem Fall schon auf der laufenden Kerze, und
   //--- der EA hat es erst mit der NAECHSTEN Kerze wieder versucht - auf H1 also
   //--- bis zu einer Stunde spaeter. Jetzt wird beim naechsten Zyklus erneut
   //--- geschaut, bis die Historie wirklich da ist.
   if(avail<10)
     {
      Sig_WaitLog("Zeitrahmen "+MA_TfText(tfUse)+" hat erst "+IntegerToString(iBars(sym,tfUse))+" Kerzen");
      return;
     }
   if(n>avail)n=avail;
   double pip=GetPipSize(sym);
   //--- Reicht die Historie fuer die tiefste Linie? iMA gibt sonst 0 zurueck und
   //--- der ganze Durchgang faende gar nichts - dann lieber gleich noch mal.
   if(Sig_MAValue(Sig_SlowLine,tfUse,n+1)<=0)
     {
      Sig_WaitLog("Linie "+IntegerToString(Sig_SlowLine)+" liefert auf Kerze "+IntegerToString(n+1)+
      " noch keinen Wert ("+IntegerToString(iBars(sym,tfUse))+" Kerzen geladen)");
      return;
     }
   //--- Neue Kerze? Oder ist inzwischen mehr Historie nachgeladen worden?
   bool newBar=(bar0!=g_SigLastBar);
   bool grew  =(n>g_SigScanned);
   //--- Ohne neue Kerze, ohne neue Historie und ohne laufende Kerze gibt es
   //--- nichts zu tun.
   if(!newBar&&!grew&&!Sig_IncludeCurrent)return;
   //--- Voller Durchgang oder nur die laufende Kerze auffrischen?
   bool light=(!newBar&&!grew);
   if(!light){Sig_RemoveAll();RRL_RemoveAll();}
   else
     {
      //--- Im leichten Durchgang nur die Linien der laufenden Kerze auffrischen.
      RRL_DeleteSet(bar0);
      //--- Nur den Pfeil der laufenden Kerze wegnehmen, der Rest bleibt stehen.
      string bk=IntegerToString((int)bar0);
      ObjectDelete(0,"WWG_SIG_B_"+bk);
      ObjectDelete(0,"WWG_SIG_S_"+bk);
      ObjectDelete(0,"WWG_SIG_TB_"+bk);
      ObjectDelete(0,"WWG_SIG_TS_"+bk);
      ObjectDelete(0,"WWG_SIG2_B_"+bk);
      ObjectDelete(0,"WWG_SIG2_S_"+bk);
      ObjectDelete(0,"WWG_SIG2_TB_"+bk);
      ObjectDelete(0,"WWG_SIG2_TS_"+bk);
     }
   //--- Der Abstand des Pfeils. Beim ATR-Modus einmal vorweg gerechnet - er ist
   //--- fuer alle Pfeile derselbe und muss nicht je Kerze neu bestimmt werden.
   double atrOff=0;
   //--- Den rohen ATR brauchen auch die Zusatzfilter (Mindestkerze und
   //--- Mindestabstand), deshalb wird er immer gerechnet, nicht nur im
   //--- ATR-Abstandsmodus.
   int ap2=Sig_OffsetATRPeriod; if(ap2<1)ap2=14;
   double atrRaw=ATR_Compute(sym,tfUse,ap2,0);
   if(Sig_OffsetMode==SIGOFF_ATR)atrOff=atrRaw*Sig_OffsetATR;
   double offMin=(Sig_OffsetMinPips_Use&&Sig_OffsetMinPips>0)?(Sig_OffsetMinPips*pip):0;
   int aw=Sig_ArrowWidth;if(aw<1)aw=1;if(aw>5)aw=5;
   int drawn=0;
   //--- Merkt sich die Richtung des zuletzt gefundenen Signals, fuer OnlyOnChange.
   int lastDir=0;
   //--- Derselbe Merker noch einmal fuer das zweite Signal.
   int lastDir2=0;
   //--- Zeit, Preis und Tag des zuletzt behaltenen Pfeils - daran messen die
   //--- Zusatzfilter Wartezeit, Mindestabstand und "nur einer je Tag".
   datetime lastSigT=0,lastSig2T=0;
   double   lastSigP=0,lastSig2P=0;
   int      lastSigDay=-1,lastSig2Day=-1;
   //--- Merkliste aller gesetzten Pfeile, fuer das Ausduennen danach. Einmal
   //--- vorweg auf volle Groesse gebracht - waechst sie je Pfeil, kostet das
   //--- bei 500 Kerzen spuerbar Zeit.
   datetime thT[]; int thD[]; double thP[]; int thN=0;
   datetime th2T[]; int th2D[]; double th2P[]; int th2N=0;
   int thCap=n+2;
   ArrayResize(thT,thCap); ArrayResize(thD,thCap); ArrayResize(thP,thCap);
   ArrayResize(th2T,thCap); ArrayResize(th2D,thCap); ArrayResize(th2P,thCap);
   //--- Bis zu welcher Kerze gezaehlt wird. 1 = nur abgeschlossene Kerzen,
   //--- 0 = die laufende zaehlt mit. Im leichten Durchgang nur die laufende.
   int kLow=(Sig_IncludeCurrent?0:1);
   int kHigh=(light?0:n);
   if(light)kLow=0;
   for(int k=kHigh;k>=kLow;k--)
     {
      double f0=Sig_MAValue(Sig_FastLine,tfUse,k),  f1=Sig_MAValue(Sig_FastLine,tfUse,k+1);
      double s0=Sig_MAValue(Sig_SlowLine,tfUse,k),  s1=Sig_MAValue(Sig_SlowLine,tfUse,k+1);
      if(f0<=0||f1<=0||s0<=0||s1<=0)continue;
      double t0=Sig_MAValue(Sig_TrendLine,tfUse,k),t1=Sig_MAValue(Sig_TrendLine,tfUse,k+1);
      //--- Die Kerze selbst. Wird fuer den Kerzenschluss, die Durchschlagskerze,
      //--- den Mindestkoerper und die Position des Pfeils gebraucht.
      double cl=iClose(sym,tfUse,k),op=iOpen(sym,tfUse,k);
      double hi=iHigh(sym,tfUse,k),lo=iLow(sym,tfUse,k);
      if(cl<=0||op<=0||hi<=0||lo<=0)continue;
      //--- ZWEITES SIGNAL ----------------------------------------------------
      //--- Steht ganz vorn im Durchgang und zieht seine eigene Bilanz. Es haengt
      //--- an keiner Einstellung des ersten Signals, damit man z.B. die 5er und
      //--- die 21er nebeneinander beobachten kann. Gezeichnet wird sofort - die
      //--- Regeln weiter unten gelten nur fuer das erste Signal.
      if(Sig2_Active)
        {
         double b2=Sig_MAValue(Sig2_Line,tfUse,k);
         if(b2>0)
           {
            double b2Lo=MathMin(op,cl),b2Hi=MathMax(op,cl);
            bool up2=false,dn2=false;
            if(Sig2_UseBody){up2=(b2Lo>b2);dn2=(b2Hi<b2);}
            else
              {
               up2=(cl>b2);dn2=(cl<b2);
               //--- Eroeffnung auf der anderen Seite: die Kerze zieht durch die Linie.
               if(Sig2_MustCross)
                 {
                  if(up2&&!(op<=b2))up2=false;
                  if(dn2&&!(op>=b2))dn2=false;
                 }
              }
            //--- Hat die Kerze davor schon auf derselben Seite geschlossen, ist es kein
            //--- Wechsel mehr - sonst stuende ueber jeder Kerze eines Trends ein Pfeil.
            if(Sig2_OnlyFirst&&(up2||dn2))
              {
               double c2P=iClose(sym,tfUse,k+1),o2P=iOpen(sym,tfUse,k+1);
               double b2P=Sig_MAValue(Sig2_Line,tfUse,k+1);
               if(c2P>0&&o2P>0&&b2P>0)
                 {
                  double p2Lo=MathMin(o2P,c2P),p2Hi=MathMax(o2P,c2P);
                  bool u2P,d2P;
                  if(Sig2_UseBody){u2P=(p2Lo>b2P);d2P=(p2Hi<b2P);}
                  else            {u2P=(c2P>b2P);d2P=(c2P<b2P);}
                  if(up2&&u2P)up2=false;
                  if(dn2&&d2P)dn2=false;
                 }
              }
            //--- Bestaetigung durch den OsMA, eigener Schalter.
            string os2Info="";
            if((up2||dn2)&&Sig2_UseOsMA)
              {
               double omd2=(Sig2_OsMA_MinDist_Use&&Sig2_OsMA_MinDistPips>0)?(Sig2_OsMA_MinDistPips*pip):0;
               if(up2&&!Sig_OsMA_Pass(sym,tfUse,k,true ,(int)Sig2_OsMA_Mode,omd2,(int)Sig2_OsMA_DivBars,os2Info))up2=false;
               if(dn2&&!Sig_OsMA_Pass(sym,tfUse,k,false,(int)Sig2_OsMA_Mode,omd2,(int)Sig2_OsMA_DivBars,os2Info))dn2=false;
              }
            //--- Divergenz als eigenstaendige Bedingung, wie beim ersten Signal.
            if((up2||dn2)&&Sig2_Div_Use)
              {
               int otfD2=OSP_Tf();
               double ovD2=Sig_OsMA_At(sym,tfUse,otfD2,k);
               if(ovD2==EMPTY_VALUE){up2=false;dn2=false;}
               else
                 {
                  if(up2&&!Sig_OsMA_Divergence(sym,tfUse,k,(int)Sig2_OsMA_DivBars,true ,otfD2,ovD2))up2=false;
                  if(dn2&&!Sig_OsMA_Divergence(sym,tfUse,k,(int)Sig2_OsMA_DivBars,false,otfD2,ovD2))dn2=false;
                  if(up2||dn2)os2Info=os2Info+", Divergenz zum Kurs";
                 }
              }
            //--- Zusatzfilter. Hier wird nicht mit continue abgebrochen, sondern nur
            //--- die Richtung geloescht - der Durchgang muss weiterlaufen, weil danach
            //--- noch das erste Signal geprueft wird.
            if(up2||dn2)
              {
               datetime t2F=iTime(sym,tfUse,k);
               if(t2F<=0){up2=false;dn2=false;}
               else
                 {
                  if(Sig_TimeFilter&&!Sig_TimeInWindow(t2F)){up2=false;dn2=false;}
                  if(Sig_MinBodyATR_Use&&Sig_MinBodyATR>0&&atrRaw>0&&MathAbs(cl-op)<Sig_MinBodyATR*atrRaw){up2=false;dn2=false;}
                  if(Sig2_Cooldown_Use&&(int)Sig2_CooldownBars>0&&lastSig2T>0&&(int)(t2F-lastSig2T)<(int)Sig2_CooldownBars*tfUse*60){up2=false;dn2=false;}
                  if(Sig2_MinGapATR_Use&&Sig2_MinGapATR>0&&atrRaw>0&&lastSig2P>0&&MathAbs(cl-lastSig2P)<Sig2_MinGapATR*atrRaw){up2=false;dn2=false;}
                  if(Sig2_FirstPerDay&&lastSig2Day>=0&&Sig_DayNr(t2F)==lastSig2Day){up2=false;dn2=false;}
                 }
              }
            if(Sig2_OnlyOnChange)
              {
               if(up2&&lastDir2==1)up2=false;
               if(dn2&&lastDir2==-1)dn2=false;
              }
            if(up2||dn2)
              {
               lastDir2=(up2?1:-1);
               datetime tk2=iTime(sym,tfUse,k);
               if(tk2>0)
                 {
                  //--- Derselbe Abstand wie beim ersten Signal, nur weiter weg von der Kerze,
                  //--- damit sich die Pfeile beider Signale nicht ueberdecken.
                  double off2=0;
                  if(Sig_OffsetMode==SIGOFF_ATR)off2=atrOff;
                  else if(Sig_OffsetMode==SIGOFF_PCT)off2=(hi-lo)*Sig_OffsetPct/100.0;
                  if(off2<=0)off2=Sig_OffsetPips*pip;
                  if(off2<offMin)off2=offMin;
                  if(Sig2_OffsetFactor>0)off2=off2*Sig2_OffsetFactor;
                  double pos2=up2?(lo-off2):(hi+off2);
                  string nm2="WWG_SIG2_"+(up2?"B_":"S_")+IntegerToString((int)tk2);
                  if(ObjectFind(0,nm2)<0){ObjectCreate(0,nm2,OBJ_ARROW,0,tk2,pos2);g_MACreated=true;}
                  ObjectSetInteger(0,nm2,OBJPROP_TIME1,tk2);
                  ObjectSetDouble(0,nm2,OBJPROP_PRICE1,pos2);
                  ObjectSetInteger(0,nm2,OBJPROP_ARROWCODE,up2?Sig2_BuyArrowCode:Sig2_SellArrowCode);
                  ObjectSetInteger(0,nm2,OBJPROP_COLOR,up2?Sig2_BuyColor:Sig2_SellColor);
                  int aw2=Sig2_ArrowWidth;if(aw2<1)aw2=1;if(aw2>5)aw2=5;
                  ObjectSetInteger(0,nm2,OBJPROP_WIDTH,aw2);
                  ObjectSetInteger(0,nm2,OBJPROP_SELECTABLE,false);
                  ObjectSetInteger(0,nm2,OBJPROP_HIDDEN,true);
                  if(Sig_ArrowAnchor)ObjectSetInteger(0,nm2,OBJPROP_ANCHOR,up2?ANCHOR_TOP:ANCHOR_BOTTOM);
                  ObjectSetInteger(0,nm2,OBJPROP_BACK,Sig_ArrowBackground);
                  if(Sig_Tooltip)
                  ObjectSetString(0,nm2,OBJPROP_TOOLTIP,(up2?"KAUF":"VERKAUF")+" (2. Signal): Kerze schliesst "+
                  (up2?"ueber":"unter")+" Linie "+IntegerToString(Sig2_Line)+
                  os2Info+
                  ". NUR ANZEIGE - der EA handelt danach nicht.");
                  if(Sig2_ShowText)
                    {
                     string tn2="WWG_SIG2_T"+(up2?"B_":"S_")+IntegerToString((int)tk2);
                     double tp2=up2?(pos2-off2):(pos2+off2);
                     if(ObjectFind(0,tn2)<0){ObjectCreate(0,tn2,OBJ_TEXT,0,tk2,tp2);g_MACreated=true;}
                     ObjectSetInteger(0,tn2,OBJPROP_TIME1,tk2);
                     ObjectSetDouble(0,tn2,OBJPROP_PRICE1,tp2);
                     ObjectSetText(tn2,up2?Sig2_BuyText:Sig2_SellText,Sig_TextSize,"Arial Bold",up2?Sig2_BuyColor:Sig2_SellColor);
                     ObjectSetInteger(0,tn2,OBJPROP_SELECTABLE,false);
                     ObjectSetInteger(0,tn2,OBJPROP_HIDDEN,true);
                    }
                  //--- Gemeldet wird nur die frische Kerze, und je Kerze und Richtung genau
                  //--- einmal. Sonst gaebe es beim Start hunderte Fenster.
                  if(Sig2_Alert&&((k==1)||(k==0&&Sig_Alert_OnCurrent)))
                    {
                     int dir2=(up2?1:-1);
                     if(g_Sig2AlertBar!=tk2||g_Sig2AlertDir!=dir2)
                       {
                        g_Sig2AlertBar=tk2;
                        g_Sig2AlertDir=dir2;
                        Alert((up2?Sig2_Alert_TitleLong:Sig2_Alert_TitleShort)+Sig_Alert_Sep+sym+Sig_Alert_Sep+MA_TfText(tfUse));
                       }
                    }
                  if(Sig_Log)Print("SIGNAL 2 ",(up2?"LONG":"SHORT")," auf ",sym," ",TimeToString(tk2,TIME_DATE|TIME_MINUTES));
                  //--- Fuer das Ausduennen merken. Gespeichert wird die Hoehe des Pfeils -
                  //--- damit steht die Rangfolge innerhalb einer Traube schon fest.
                  if(th2N<thCap){th2T[th2N]=tk2;th2D[th2N]=(up2?1:-1);th2P[th2N]=pos2;th2N++;}
                  //--- Stand fuer die Zusatzfilter fortschreiben.
                  lastSig2T=tk2;lastSig2P=cl;lastSig2Day=Sig_DayNr(tk2);
                 }
              }
           }
        }
      //--- Wieviele Linien zaehlen? Gilt fuer den Kerzenschluss UND fuer die
      //--- Durchschlagskerze - beide sollen dieselbe Messlatte haben.
      int closeNeed=(int)SIGC_ALL3;
      if(Sig_RuleMode==SIGR_DETAIL)closeNeed=(int)Sig_CloseMode;
      //--- Regelsatz 2 prueft den Kerzenschluss selbst, gegen seine eigene Linie.
      //--- Die Stufe hier wuerde sonst zusaetzlich alle drei Linien verlangen.
      else if(Sig_RuleMode==SIGR_BODY)closeNeed=(int)SIGC_OFF;
      else if(!Sig_RequireClose)closeNeed=(int)SIGC_OFF;
      else if(!Sig_CloseVsAll)closeNeed=(int)SIGC_FAST;
      //--- Steht der Kerzenschluss auf "egal", waere die Durchschlagskerze ohne
      //--- Messlatte. Dann zaehlen fuer sie alle drei Linien.
      int lineNeed=closeNeed;
      if(lineNeed<(int)SIGC_FAST)lineNeed=(int)SIGC_ALL3;
      //--- 1) Die klassische Kreuzung: die schnelle geht ueber die langsame.
      bool crossUp  =(f1<=s1&&f0>s0);
      bool crossDown=(f1>=s1&&f0<s0);
      //--- 2) Die Durchschlagskerze. Sie beginnt auf der einen Seite ALLER
      //--- geforderten Linien und schliesst auf der anderen. Dafuer muss vorher
      //--- nichts gekreuzt haben - die Kerze zieht selbst durch. Genau die Faelle,
      //--- die bei einer reinen Kreuzungs-Regel durchfallen.
      double upStart=Sig_PierceUseBody?op:lo;
      double dnStart=Sig_PierceUseBody?op:hi;
      bool pierceUp  =(upStart<f0&&cl>f0);
      bool pierceDown=(dnStart>f0&&cl<f0);
      if(lineNeed>=(int)SIGC_FAST_SLOW)
        {
         if(pierceUp  &&!(upStart<s0&&cl>s0))pierceUp=false;
         if(pierceDown&&!(dnStart>s0&&cl<s0))pierceDown=false;
        }
      if(lineNeed>=(int)SIGC_ALL3&&t0>0)
        {
         if(pierceUp  &&!(upStart<t0&&cl>t0))pierceUp=false;
         if(pierceDown&&!(dnStart>t0&&cl<t0))pierceDown=false;
        }
      bool up=false,down=false;
      if(Sig_RuleMode==SIGR_DETAIL)
        {
         if(Sig_CrossMode==SIGX_NONE)
           {
            //--- Keine Kreuzung verlangt. Dann entscheidet allein der Kerzenschluss
            //--- weiter unten - hier lassen wir beide Richtungen offen.
            up=true;down=true;
           }
         else if(Sig_CrossMode==SIGX_FAST_SLOW){up=crossUp;down=crossDown;}
         else if(Sig_CrossMode==SIGX_FAST_TREND&&t0>0&&t1>0){up=(f1<=t1&&f0>t0);down=(f1>=t1&&f0<t0);}
         else if(Sig_CrossMode==SIGX_SLOW_TREND&&t0>0&&t1>0){up=(s1<=t1&&s0>t0);down=(s1>=t1&&s0<t0);}
         else if(Sig_CrossMode==SIGX_ALIGNED&&t0>0&&t1>0)
           {
            //--- Erst in dem Moment, in dem sich die Reihenfolge herstellt.
            bool nowUp =(f0>s0&&s0>t0), wasUp =(f1>s1&&s1>t1);
            bool nowDn =(f0<s0&&s0<t0), wasDn =(f1<s1&&s1<t1);
            up=(nowUp&&!wasUp);
            down=(nowDn&&!wasDn);
           }
         else if(Sig_CrossMode==SIGX_PIERCE){up=pierceUp;down=pierceDown;}
         else if(Sig_CrossMode==SIGX_ANY){up=(crossUp||pierceUp);down=(crossDown||pierceDown);}
        }
      else if(Sig_RuleMode==SIGR_BODY)
        {
         //--- Nur der Kerzenschluss zaehlt. Schliesst die Kerze ueber der gewaehlten
         //--- Linie, ist es ein Kauf, darunter ein Verkauf. Steht Sig_Body_UseBody an,
         //--- muss der ganze Koerper darueber liegen - also auch die Eroeffnung.
         double bl=Sig_MAValue(Sig_Body_Line,tfUse,k);
         if(bl<=0)continue;
         double bLo=MathMin(op,cl),bHi=MathMax(op,cl);
         if(Sig_Body_UseBody){up=(bLo>bl);down=(bHi<bl);}
         else
           {
            up=(cl>bl); down=(cl<bl);
            //--- Eroeffnung auf der anderen Seite: die Kerze zieht durch die Linie.
            if(Sig_Body_MustCross)
              {
               if(up&&!(op<=bl))up=false;
               if(down&&!(op>=bl))down=false;
              }
           }
         //--- Ohne diese Pruefung stuende ueber JEDER Kerze eines Trends ein Pfeil.
         //--- Mit ihr nur ueber der ersten, bei der die Kerze die Seite wechselt.
         if(Sig_Body_OnlyFirst&&(up||down))
           {
            double clP=iClose(sym,tfUse,k+1),opP=iOpen(sym,tfUse,k+1);
            double blP=Sig_MAValue(Sig_Body_Line,tfUse,k+1);
            if(clP>0&&opP>0&&blP>0)
              {
               double pLo=MathMin(opP,clP),pHi=MathMax(opP,clP);
               bool upPrev,dnPrev;
               if(Sig_Body_UseBody){upPrev=(pLo>blP);dnPrev=(pHi<blP);}
               else                {upPrev=(clP>blP);dnPrev=(clP<blP);}
               if(up&&upPrev)up=false;
               if(down&&dnPrev)down=false;
              }
           }
        }
      else
        {
         //--- Einfache Regel wie bisher: die schnelle kreuzt die langsame.
         up=crossUp;down=crossDown;
         //--- Richtungsfilter: bei Long muss die langsame ueber der dritten liegen.
         if(Sig_UseTrendLine&&t0>0)
           {
            if(up&&s0<=t0)up=false;
            if(down&&s0>=t0)down=false;
           }
        }
      if(!up&&!down)continue;
      //--- Regel B: wo muss die Kerze schliessen?
      if(closeNeed!=(int)SIGC_OFF)
        {
         if(up)
           {
            if(cl<=f0)up=false;
            if(closeNeed>=(int)SIGC_FAST_SLOW&&cl<=s0)up=false;
            if(closeNeed>=(int)SIGC_ALL3&&t0>0&&cl<=t0)up=false;
           }
         if(down)
           {
            if(cl>=f0)down=false;
            if(closeNeed>=(int)SIGC_FAST_SLOW&&cl>=s0)down=false;
            if(closeNeed>=(int)SIGC_ALL3&&t0>0&&cl>=t0)down=false;
           }
        }
      //--- Beide Richtungen gleichzeitig kann es nicht geben. Passiert nur, wenn
      //--- ohne Kreuzung und ohne Kerzenschluss gearbeitet wird - dann kein Signal.
      if(up&&down)continue;
      if(!up&&!down)continue;
      //--- Richtungsfilter: zeigt die Linie ueberhaupt dorthin, wo das Signal
      //--- hinwill? Ohne das kann eine einzelne Gegenkerze mitten im Trend ein
      //--- Signal setzen - genau der Fall, der keinen Sinn ergibt.
      if(Sig_SlopeMode!=SIGSL_OFF)
        {
         int sb=Sig_SlopeBars; if(sb<1)sb=1; if(sb>50)sb=50;
         double m0=Sig_MAValue(Sig_SlopeLine,tfUse,k);
         double m1=Sig_MAValue(Sig_SlopeLine,tfUse,k+sb);
         double m2=Sig_MAValue(Sig_SlopeLine,tfUse,k+2*sb);
         if(m0>0&&m1>0)
           {
            double minD=(Sig_SlopeMinPips_Use?Sig_SlopeMinPips*pip:0);
            bool risingNow =((m0-m1)>minD);
            bool fallingNow=((m1-m0)>minD);
            if(Sig_SlopeMode==SIGSL_DIR)
              {
               if(up&&!risingNow)up=false;
               if(down&&!fallingNow)down=false;
              }
            else if(Sig_SlopeMode==SIGSL_TURN)
              {
               //--- U-Turn: vorher lief die Linie gegenlaeufig, jetzt dreht sie.
               if(m2>0)
                 {
                  bool wasFalling=((m1-m2)>0);
                  bool wasRising =((m2-m1)>0);
                  if(up&&!(risingNow&&wasFalling))up=false;
                  if(down&&!(fallingNow&&wasRising))down=false;
                 }
               else{up=false;down=false;}
              }
           }
        }
      if(!up&&!down)continue;
      //--- Trendfilter: Kaufsignale nur oberhalb der langen Linie, Verkaufsignale
      //--- nur darunter. Laesst sich die Linie nicht rechnen, gibt es lieber gar
      //--- kein Signal, als eines ohne den Filter, den man eingeschaltet hat.
      if(Sig_FilterLine_Use)
        {
         double fl=Sig_MAValue(Sig_FilterLine,tfUse,k);
         if(fl<=0)continue;
         double md=(Sig_FilterLine_MinPips_Use&&Sig_FilterLine_MinPips>0)?(Sig_FilterLine_MinPips*pip):0;
         double refUp=cl,refDn=cl;
         if(Sig_FilterLine_Ref==SIGF_FAST){refUp=f0;refDn=f0;}
         else if(Sig_FilterLine_Ref==SIGF_ALL3)
           {
            double lo3=MathMin(f0,s0),hi3=MathMax(f0,s0);
            if(t0>0){lo3=MathMin(lo3,t0);hi3=MathMax(hi3,t0);}
            refUp=lo3;refDn=hi3;
           }
         if(up&&!(refUp>fl+md))up=false;
         if(down&&!(refDn<fl-md))down=false;
         if(!up&&!down)continue;
        }
      //--- Bestaetigung durch den OsMA. Kaufsignale nur, wenn er ueber der
      //--- Mittellinie steht, Verkaufsignale nur darunter. Gerechnet wird mit
      //--- demselben OsMA, der unten im Feld zu sehen ist.
      string osInfo="";
      if(Sig_UseOsMA)
        {
         //--- Der OsMA rechnet in Kurseinheiten, deshalb wird der Mindestabstand
         //--- von Pips in Kurs umgerechnet.
         double omd=(Sig_OsMA_MinDist_Use&&Sig_OsMA_MinDistPips>0)?(Sig_OsMA_MinDistPips*pip):0;
         if(up  &&!Sig_OsMA_Pass(sym,tfUse,k,true ,(int)Sig_OsMA_Mode,omd,(int)Sig_OsMA_DivBars,osInfo))up=false;
         if(down&&!Sig_OsMA_Pass(sym,tfUse,k,false,(int)Sig_OsMA_Mode,omd,(int)Sig_OsMA_DivBars,osInfo))down=false;
         if(!up&&!down)continue;
        }
      //--- Divergenz als eigenstaendige Bedingung. Sie steht neben der Pruefung
      //--- oben, nicht an ihrer Stelle - und laeuft auch, wenn Sig_UseOsMA aus ist.
      if(Sig_Div_Use)
        {
         int otfD=OSP_Tf();
         double ovD=Sig_OsMA_At(sym,tfUse,otfD,k);
         if(ovD==EMPTY_VALUE)continue;
         if(up  &&!Sig_OsMA_Divergence(sym,tfUse,k,(int)Sig_OsMA_DivBars,true ,otfD,ovD))up=false;
         if(down&&!Sig_OsMA_Divergence(sym,tfUse,k,(int)Sig_OsMA_DivBars,false,otfD,ovD))down=false;
         if(!up&&!down)continue;
         osInfo=osInfo+", Divergenz zum Kurs";
        }
      //--- Zu kleine Kerze? Dann kein Signal.
      if(Sig_MinBodyPips_Use&&Sig_MinBodyPips>0&&pip>0)
        {
         if(MathAbs(cl-op)<Sig_MinBodyPips*pip)continue;
        }
      //--- Zusatzfilter. Sie stehen VOR dem Trauben-Aufraeumen, damit ein
      //--- weggefilterter Pfeil den Richtungsmerker gar nicht erst umstellt.
      datetime tkF=iTime(sym,tfUse,k);
      if(tkF<=0)continue;
      if(Sig_TimeFilter&&!Sig_TimeInWindow(tkF))continue;
      if(Sig_MinBodyATR_Use&&Sig_MinBodyATR>0&&atrRaw>0&&MathAbs(cl-op)<Sig_MinBodyATR*atrRaw)continue;
      if(Sig_Cooldown_Use&&(int)Sig_CooldownBars>0&&lastSigT>0&&(int)(tkF-lastSigT)<(int)Sig_CooldownBars*tfUse*60)continue;
      if(Sig_MinGapATR_Use&&Sig_MinGapATR>0&&atrRaw>0&&lastSigP>0&&MathAbs(cl-lastSigP)<Sig_MinGapATR*atrRaw)continue;
      if(Sig_FirstPerDay&&lastSigDay>=0&&Sig_DayNr(tkF)==lastSigDay)continue;
      //--- Signal-Trauben aufraeumen: nur die Richtungswechsel behalten.
      if(Sig_OnlyOnChange)
        {
         if(up&&lastDir==1)continue;
         if(down&&lastDir==-1)continue;
        }
      lastDir=(up?1:-1);
      datetime tk=iTime(sym,tfUse,k);
      if(tk<=0)continue;
      //--- Abstand je nach Modus. Faellt einer aus (kein ATR, keine Spanne), gilt
      //--- ersatzweise der Pips-Wert - ein Pfeil ohne Abstand klebt sonst am Docht.
      double off=0;
      if(Sig_OffsetMode==SIGOFF_ATR)off=atrOff;
      else if(Sig_OffsetMode==SIGOFF_PCT)off=(hi-lo)*Sig_OffsetPct/100.0;
      if(off<=0)off=Sig_OffsetPips*pip;
      if(off<offMin)off=offMin;
      double pos=up?(lo-off):(hi+off);
      string nm="WWG_SIG_"+(up?"B_":"S_")+IntegerToString((int)tk);
      if(ObjectFind(0,nm)<0){ObjectCreate(0,nm,OBJ_ARROW,0,tk,pos);g_MACreated=true;}
      ObjectSetInteger(0,nm,OBJPROP_TIME1,tk);
      ObjectSetDouble(0,nm,OBJPROP_PRICE1,pos);
      //--- War es eine reine Durchschlagskerze, also ohne Kreuzung davor?
      //--- Im Regelsatz 2 gibt es keine Durchschlagskerze - dort wurde weder
      //--- gekreuzt noch durchgeschlagen, sondern nur der Schlusskurs geprueft.
      bool isPierce=(Sig_RuleMode!=SIGR_BODY)&&(up?(pierceUp&&!crossUp):(pierceDown&&!crossDown));
      bool markP=(Sig_MarkPierce&&isPierce);
      ObjectSetInteger(0,nm,OBJPROP_ARROWCODE,markP?(up?Sig_PierceBuyCode:Sig_PierceSellCode):(up?Sig_BuyArrowCode:Sig_SellArrowCode));
      ObjectSetInteger(0,nm,OBJPROP_COLOR,markP?(up?Sig_PierceBuyColor:Sig_PierceSellColor):(up?Sig_BuyColor:Sig_SellColor));
      ObjectSetInteger(0,nm,OBJPROP_WIDTH,aw);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      //--- MT4 setzt ein Pfeilsymbol sonst mittig auf den Ankerpunkt, und dann ragt
      //--- die halbe Grafik in die Kerze - genau deshalb klebten die Verkaufpfeile
      //--- oben an, waehrend die Kaufpfeile unten frei standen. Mit dem Anker haengt
      //--- der Kaufpfeil unter dem Punkt und der Verkaufpfeil steht darueber, und
      //--- der eingestellte Abstand bleibt auf beiden Seiten wirklich frei.
      if(Sig_ArrowAnchor)
      ObjectSetInteger(0,nm,OBJPROP_ANCHOR,up?ANCHOR_TOP:ANCHOR_BOTTOM);
      ObjectSetInteger(0,nm,OBJPROP_BACK,Sig_ArrowBackground);
      //--- Kurzinfo an den Pfeil: was hat ihn ausgeloest?
      if(Sig_Tooltip)
      ObjectSetString(0,nm,OBJPROP_TOOLTIP,(up?"KAUF":"VERKAUF")+": "+
      ((Sig_RuleMode==SIGR_BODY)?("Kerze schliesst "+(up?"ueber":"unter")+" Linie "+IntegerToString(Sig_Body_Line))
      :isPierce?("Durchschlagskerze durch die Linien "+IntegerToString(Sig_FastLine)+"/"+IntegerToString(Sig_SlowLine)+"/"+IntegerToString(Sig_TrendLine))
      :("Linie "+IntegerToString(Sig_FastLine)+" kreuzt Linie "+IntegerToString(Sig_SlowLine)))+
      osInfo+
      ". NUR ANZEIGE - der EA handelt danach nicht.");
      drawn++;
      //--- Einstiegs-, Stopp- und Ziel-Linien an genau diesen Pfeil haengen.
      RRL_DrawSet(sym,tfUse,k,up,pip,atrRaw);
      //--- Fuer das Ausduennen merken, siehe Sig_ThinOut weiter oben.
      if(thN<thCap){thT[thN]=tk;thD[thN]=(up?1:-1);thP[thN]=pos;thN++;}
      //--- Stand fuer die Zusatzfilter fortschreiben.
      lastSigT=tk;lastSigP=cl;lastSigDay=Sig_DayNr(tk);
      if(Sig_ShowText)
        {
         string tn="WWG_SIG_T"+(up?"B_":"S_")+IntegerToString((int)tk);
         double tpos=up?(pos-off):(pos+off);
         if(ObjectFind(0,tn)<0){ObjectCreate(0,tn,OBJ_TEXT,0,tk,tpos);g_MACreated=true;}
         ObjectSetInteger(0,tn,OBJPROP_TIME1,tk);
         ObjectSetDouble(0,tn,OBJPROP_PRICE1,tpos);
         ObjectSetText(tn,up?Sig_BuyText:Sig_SellText,Sig_TextSize,"Arial Bold",up?Sig_BuyColor:Sig_SellColor);
         ObjectSetInteger(0,tn,OBJPROP_SELECTABLE,false);
         ObjectSetInteger(0,tn,OBJPROP_HIDDEN,true);
        }
      if(Sig_Log)Print("SIGNAL ",(up?"LONG":"SHORT")," auf ",sym," ",TimeToString(tk,TIME_DATE|TIME_MINUTES));
      //--- Gemeldet wird die gerade geschlossene Kerze - und auf Wunsch auch die
      //--- laufende. Die historischen Pfeile bleiben still, sonst gaebe es beim
      //--- Start 500 Fenster. Je Kerze und Richtung genau eine Meldung: sonst
      //--- ruft die laufende Kerze bei jedem Tick erneut.
      bool fresh=((k==1)||(k==0&&Sig_Alert_OnCurrent));
      if(fresh)
        {
         int dirNow=(up?1:-1);
         if(g_SigAlertBar!=tk||g_SigAlertDir!=dirNow)
           {
            g_SigAlertBar=tk;
            g_SigAlertDir=dirNow;
            Sig_Fire(up,isPierce,sym,tfUse,tk,cl);
           }
        }
     }
   //--- Ausduennen. Nur im vollen Durchgang: im leichten wird nur die laufende
   //--- Kerze angefasst, da kennt die Liste die Traube gar nicht und wuerde
   //--- aeltere Pfeile zu Unrecht wegnehmen.
   if(!light)
     {
      Sig_ThinOut(thT,thD,thP,thN,(Sig_Thin_Use?(int)Sig_Thin_Mode:0),(int)Sig_Thin_Keep,(int)Sig_Thin_Window,tfUse,"WWG_SIG_");
      if(Sig2_Active)
      Sig_ThinOut(th2T,th2D,th2P,th2N,(Sig2_Thin_Use?(int)Sig2_Thin_Mode:0),(int)Sig2_Thin_Keep,(int)Sig2_Thin_Window,tfUse,"WWG_SIG2_");
     }
   //--- Erst JETZT merken, dass dieser Stand gezeichnet ist. Waere das oben
   //--- passiert, haette ein Abbruch wegen fehlender Historie den Durchgang bis
   //--- zur naechsten Kerze blockiert.
   if(!light)
     {
      g_SigDrawn=drawn;
      g_SigLastBar=bar0;
      g_SigScanned=n;
      //--- Entwarnung, aber nur wenn vorher wirklich gewartet wurde.
      if(Sig_LogWait&&g_SigWaitLog>0)
        {
         Print("SIGNALE: Historie ist da - ",drawn," Pfeile ueber ",n," Kerzen gezeichnet.");
         g_SigWaitLog=0;
        }
     }
  }

void SetLabel(string name,int x,int y,string text,color clr,int fs=9)
  {
   if(ObjectFind(0,name)<0)ObjectCreate(0,name,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetText(name,text,fs,"Arial Bold",clr);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);
   //--- Ohne eigenen Tooltip zeigt MT4 beim Ueberfahren den Objektnamen.
   //--- Ein einzelner Zeilenumbruch unterdrueckt den Kasten, "" stellt ihn her.
   ObjectSetString(0,name,OBJPROP_TOOLTIP,DashTip_Hide?"\n":"");
  }

void CreateBtn(string name,string text,int x,int y,int w,int h,color bgClr,color txtClr,int fontSize)
  {
   if(ObjectFind(0,name)<0)ObjectCreate(0,name,OBJ_BUTTON,0,0,0);
   ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,name,OBJPROP_YSIZE,h);
   ObjectSetString(0,name,OBJPROP_TEXT,text);
   ObjectSetString(0,name,OBJPROP_FONT,"Arial Bold");
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
   ObjectSetInteger(0,name,OBJPROP_COLOR,BtnTxt(txtClr));
   ObjectSetInteger(0,name,OBJPROP_BGCOLOR,bgClr);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,false);
   ObjectSetInteger(0,name,OBJPROP_STATE,false);
  }

int OSP_Tf(){ int t=(int)OSP_Timeframe; if(t<=0)return (int)Period(); return t; }

void OSP_SetRect(string nm,int x,int y,int w,int h,color bg,color border,int borderW)
  {
   //--- Die Ebene wird bei JEDEM Aufruf gesetzt, damit ein Umschalten
   //--- von OSP_InFront sofort wirkt und nicht erst beim Neuanlegen.
   if(ObjectFind(0,nm)<0)
     {
      ObjectCreate(0,nm,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nm,OBJPROP_BORDER_TYPE,BORDER_FLAT);
     }
   ObjectSetInteger(0,nm,OBJPROP_BACK,!OSP_InFront);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,nm,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,nm,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,border);
   ObjectSetInteger(0,nm,OBJPROP_WIDTH,borderW);
  }

//--- Raeumt nur das Feld ab. Der Knopf traegt einen anderen Vorsatz und
//--- bleibt deshalb stehen - sonst gaebe es keinen Weg zurueck.
void OSP_Delete()
  {
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
     {
      string nm=ObjectName(0,i);
      if(StringFind(nm,"WWG_OS_")==0)ObjectDelete(0,nm);
     }
   g_OspDrawn=false;
   g_OspSig="";
   g_OspBarObj=0;
   g_OspBar0Obj=-1;
  }

void OSP_RemoveAll()
  {
   OSP_Delete();
   ObjectDelete(0,"WWG_OSB_BTN");
   ObjectDelete(0,"WWG_OSB_UP");
   ObjectDelete(0,"WWG_OSB_DN");
  }

//--- Eine waagerechte Linie im Feld. Durchgezogen ist ein einziges
//--- Rechteck; gestrichelt und gepunktet werden aus kurzen Stuecken
//--- gebaut, weil ein Rechteck keine Strichelung kennt.
void OSP_DrawLine(string base,int left,int y,int w,int th,color c,int style)
  {
   if(th<1)th=1; if(th>5)th=5;
   if(style==(int)OSPL_SOLID)
     {
      OSP_SetRect(base,left,y,w,th,c,c,0);
      return;
     }
   int seg=(style==(int)OSPL_DOT)?th:OSP_DashLength;
   if(seg<1)seg=1;
   int gap=OSP_DashGap; if(gap<1)gap=1;
   int n=0,x=left;
   //--- Der Deckel verhindert, dass ein breiter Chart mit winzigen Strichen
   //--- hunderte Objekte anlegt.
   while(x<left+w&&n<400)
     {
      int sw=seg;
      if(x+sw>left+w)sw=left+w-x;
      if(sw<1)break;
      OSP_SetRect(base+"_"+IntegerToString(n),x,y,sw,th,c,c,0);
      x+=seg+gap;
      n++;
     }
  }

color OSP_BarColor(double v,double prev)
  {
   if(v>=0)
     {
      if(OSP_ColorByDirection&&v<prev)return OSP_ColorAboveWeak;
      return OSP_ColorAbove;
     }
   if(OSP_ColorByDirection&&v>prev)return OSP_ColorBelowWeak;
   return OSP_ColorBelow;
  }

string OSP_TitleText()
  {
   string wl=OSP_TitleWrapL,wr=OSP_TitleWrapR,sp=OSP_TitleSep;
   //--- 1) Name mit den drei Perioden
   string t=wl+OSP_TitleName+"("+IntegerToString(OSP_Fast)+","+IntegerToString(OSP_Slow)+","+
   IntegerToString(OSP_Signal)+")"+wr;
   //--- 2) Zeitrahmen
   t=t+sp+wl+ATR_TfToString(OSP_Tf())+wr;
   //--- 3) Der aktuelle Wert. Eigenes Zeichenpaar, siehe Erklaerung oben.
   double v=iOsMA(Symbol(),OSP_Tf(),OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,0);
   string val=DoubleToString(v,OSP_ScaleDigits>0?OSP_ScaleDigits:5);
   if(OSP_ValueShowSign&&v>=0)val="+"+val;
   t=t+sp+OSP_ValueWrapL+val+OSP_ValueWrapR;
   //--- 4) Auf welcher Seite der Mittellinie er steht
   t=t+sp+wl+((v>=0)?OSP_Text_Above:OSP_Text_Below)+wr;
   return t;
  }

//--- Unten im Feld steht, was bei den Signalpfeilen eingestellt ist. Der
//--- IndikatorTrader zeigt hier den Zustand seines Handelsmoduls - das gibt
//--- es in diesem EA nicht, also kommt die eigene Signalzeile hin.
string OSP_StatusText()
  {
   if(!g_handelAn)return OSP_Text_Paused;
   return OSP_Text_SigPrefix+SignalStatusText(OSP_StatusUseOwnSep?OSP_StatusSep:"");
  }

//--- Der Knopf steht auch dann da, wenn das Feld ausgeblendet ist.
void OSP_DrawButton(int panelTop,int chartW)
  {
   if(!OSP_Btn_Show){ObjectDelete(0,"WWG_OSB_BTN");return;}
   int w=OSP_Btn_Width;  if(w<20)w=20;
   int h=OSP_Btn_Height; if(h<10)h=10;
   int y=panelTop-OSP_Btn_YOverPanel-h;
   if(y<0)y=0;
   int x=OSP_Btn_AlignRight?(chartW-OSP_Btn_X-w):OSP_Btn_X;
   if(x<0)x=0;
   CreateBtn("WWG_OSB_BTN",g_OspOn?OSP_Btn_TextOn:OSP_Btn_TextOff,x,y,w,h,
   g_OspOn?OSP_Btn_ColorOn:OSP_Btn_ColorOff,OSP_Btn_TextColor,OSP_Btn_FontSize);
   //--- V.46: zwei kleine Knoepfe daneben machen das Feld hoeher und
   //--- niedriger. Sie stehen links vom Hauptknopf.
   if(!OSP_Btn_Hoehe_Zeigen)
     {
      ObjectDelete(0,"WWG_OSB_UP");
      ObjectDelete(0,"WWG_OSB_DN");
      return;
     }
   int hw=h; if(hw<16)hw=16;
   CreateBtn("WWG_OSB_DN","-",x-2*(hw+2),y,hw,h,
             OSP_Btn_ColorOff,OSP_Btn_TextColor,OSP_Btn_FontSize);
   CreateBtn("WWG_OSB_UP","+",x-(hw+2),y,hw,h,
             OSP_Btn_ColorOff,OSP_Btn_TextColor,OSP_Btn_FontSize);
  }

void OSP_Update()
  {
   if(IsOptimization())return;
   if(IsTesting()&&!IsVisualMode())return;
   int chartW=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   int chartH=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(chartW<60||chartH<80)return;
   //--- Wechselt man auf einen anderen Chart desselben Terminals und kommt
   //--- zurueck, meldet MT4 die Chartflaeche fuer einen Moment zu klein. Das
   //--- Feld rechnet seine Lage aus der Charthoehe aus und landete dadurch kurz
   //--- in der Bildschirmmitte. Kleiner werden darf die Flaeche deshalb erst,
   //--- wenn derselbe Wert eine Weile stehen bleibt - der falsche Zwischenwert
   //--- ist bis dahin laengst wieder weg. Groesser werden darf sie sofort.
   if(OSP_GeoDebounce&&g_OspDrawn&&g_OspGoodH>0&&g_OspGoodW>0)
     {
      int tol=OSP_GeoTolerance; if(tol<0)tol=0;
      if(chartH<g_OspGoodH-tol||chartW<g_OspGoodW-tol)
        {
         uint tNow=GetTickCount();
         if(chartH!=g_OspPendH||chartW!=g_OspPendW)
         {g_OspPendW=chartW;g_OspPendH=chartH;g_OspPendMs=tNow;}
         uint settle=(uint)(OSP_GeoSettleMs>0?OSP_GeoSettleMs:0);
         if(tNow>=g_OspPendMs&&(tNow-g_OspPendMs)<settle)
           {
            //--- Noch nicht bestaetigt: Feld und Knopf bleiben stehen, wo sie sind.
            g_OspLastMs=0;
            return;
           }
        }
     }
   g_OspPendW=chartW; g_OspPendH=chartH;
   g_OspGoodW=chartW; g_OspGoodH=chartH;
   //--- Feldgeometrie. Alles wird von der linken oberen Ecke aus gerechnet,
   //--- dann stimmt die Lage unabhaengig von der MT4-Version.
   int panelH=OSP_HoeheJetzt(); if(panelH<40)panelH=40; if(panelH>chartH-30)panelH=chartH-30;
   int left=OSP_LeftMargin; if(left<0)left=0;
   int rightM=OSP_RightMargin; if(rightM<0)rightM=0;
   //--- Neben dem Dashboard beginnen, wenn gewuenscht. Das Dashboard sitzt
   //--- bei Dashboard_X und ist PanelBreite() breit; sein Hintergrund
   //--- faengt sechs Bildpunkte weiter links an.
   if(OSP_KeepClearOfDash&&Dashboard_An&&!g_minimiert)
     {
      int gapD=OSP_DashClearGap; if(gapD<0)gapD=0;
      int dashRight=Dashboard_X-6+PanelBreite()+gapD;
      if(dashRight>left)left=dashRight;
     }
   int panelW=chartW-left-rightM; if(panelW<60)panelW=60;
   int bottomOff=OSP_BottomOffset; if(bottomOff<0)bottomOff=0;
   int top=chartH-bottomOff-panelH; if(top<20)top=20;
   //--- V.46: Lage merken, fuer Ziehen und Klick.
   g_ospLeft=left; g_ospTop=top; g_ospW=panelW; g_ospH=panelH;
   OSP_DrawButton(top,chartW);
   if(!g_OspOn)
     {
      if(g_OspDrawn)OSP_Delete();
      return;
     }
   //--- Auffrischung drosseln - aber NICHT, wenn sich die Chartgroesse geaendert
   //--- hat. Sonst stuende das Feld nach einem Fensterwechsel bis zu einer
   //--- Sekunde an der alten Stelle.
   bool geoChanged=(chartW!=g_OspLastChartW||chartH!=g_OspLastChartH);
   g_OspLastChartW=chartW;
   g_OspLastChartH=chartH;
   uint nowMs=GetTickCount();
   uint gapMs=(uint)((OSP_RefreshSec>0?OSP_RefreshSec:1)*1000);
   if(!geoChanged&&g_OspDrawn&&nowMs>=g_OspLastMs&&(nowMs-g_OspLastMs)<gapMs)return;
   g_OspLastMs=nowMs;
   string sym=Symbol();
   int osTf=OSP_Tf();
   int chartTf=(int)Period();
   int midY=top+panelH/2;
   int half=panelH/2-OSP_Padding; if(half<5)half=5;
   //--- sichtbaren Kerzenbereich bestimmen
   int firstBar=(int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR,0);
   int barsVis=(int)ChartGetInteger(0,CHART_WIDTH_IN_BARS,0); if(barsVis<1)barsVis=1;
   int chartBars=iBars(sym,chartTf); if(chartBars<2)return;
   if(firstBar>chartBars-1)firstBar=chartBars-1;
   if(firstBar<0)firstBar=0;
   int lastSh=firstBar-barsVis+1; if(lastSh<0)lastSh=0;
   int maxBars=OSP_MaxBars; if(maxBars<20)maxBars=20;
   if(firstBar-lastSh+1>maxBars)lastSh=firstBar-maxBars+1;
   int n=firstBar-lastSh+1; if(n<1)return;
   //--- Werte und Bildpunkte einsammeln
   double vals[]; int xs[];
   ArrayResize(vals,n); ArrayResize(xs,n);
   double midPrice=(ChartGetDouble(0,CHART_PRICE_MIN,0)+ChartGetDouble(0,CHART_PRICE_MAX,0))/2.0;
   double ppb=(double)chartW/(double)barsVis;
   double maxAbs=0;
   int cnt=0;
   int bar0Idx=-1;
   for(int sh=firstBar;sh>=lastSh;sh--)
     {
      datetime tb=iTime(sym,chartTf,sh);
      if(tb<=0)continue;
      int px=0,py=0;
      if(!ChartTimePriceToXY(0,0,tb,midPrice,px,py))px=(int)MathRound((firstBar-sh+0.5)*ppb);
      if(px<left||px>left+panelW)continue;
      double v;
      if(osTf==chartTf)v=iOsMA(sym,osTf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,sh);
      else
        {
         int osh=iBarShift(sym,osTf,tb,false);
         if(osh<0)continue;
         v=iOsMA(sym,osTf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,osh);
        }
      if(v==EMPTY_VALUE)continue;
      vals[cnt]=v;
      xs[cnt]=px;
      if(sh==0)bar0Idx=cnt;
      if(MathAbs(v)>maxAbs)maxAbs=MathAbs(v);
      cnt++;
     }
   if(cnt<1)return;
   if(maxAbs<=0)maxAbs=MarketInfo(sym,MODE_POINT);
   if(maxAbs<=0)maxAbs=0.0001;
   double scale=maxAbs*1.1;
   //--- Muss das Feld komplett neu gezeichnet werden? Solange sich Groesse,
   //--- Ausschnitt und Kerze nicht aendern, genuegt das Nachfuehren des letzten
   //--- Balkens - das spart bei jedem Tick hunderte Objektzugriffe.
   string sig=IntegerToString(chartW)+"|"+IntegerToString(chartH)+"|"+IntegerToString(top)+"|"+
   IntegerToString(panelH)+"|"+IntegerToString(panelW)+"|"+IntegerToString(left)+"|"+
   IntegerToString(firstBar)+"|"+IntegerToString(barsVis)+"|"+IntegerToString(cnt)+"|"+
   IntegerToString((int)iTime(sym,chartTf,0))+"|"+IntegerToString(osTf);
   bool rebuild=(!g_OspDrawn||sig!=g_OspSig||g_OspScale<=0);
   //--- Skala gesprengt? Dann ebenfalls neu zeichnen, sonst stuende der
   //--- laufende Balken ueber dem Feldrand.
   if(!rebuild&&maxAbs>g_OspScale*0.98)rebuild=true;
   //--- Balkenbreite: entweder fest, oder mit dem Kerzenabstand mitwachsend.
   //--- Letzteres sieht aus wie ein echtes Indikatorfenster - beim Hineinzoomen
   //--- werden die Balken breiter, beim Herauszoomen duenner.
   int barW;
   if(OSP_BarAutoWidth)
     {
      double f=OSP_BarWidthFactor; if(f<0.1)f=0.1; if(f>1.0)f=1.0;
      barW=(int)MathRound(ppb*f);
     }
   else barW=OSP_BarWidth;
   if(barW<1)barW=1; if(barW>40)barW=40;
   if(rebuild)
     {
      OSP_Delete();
      //--- Hintergrund zuerst, danach Mittellinie, danach die Balken, zuletzt die
      //--- Beschriftung. MT4 zeichnet in der Reihenfolge des Anlegens.
      OSP_SetRect("WWG_OS_BG",left,top,panelW,panelH,OSP_BgColor,OSP_BorderColor,1);
      OSP_SetRect("WWG_OS_TOP",left,top,panelW,2,OSP_BorderColor,OSP_BorderColor,1);
      if(OSP_ShowMidline)
      OSP_DrawLine("WWG_OS_MID",left,midY,panelW,OSP_MidlineThickness,OSP_MidlineColor,(int)OSP_MidlineStyle);
      //--- Obere und untere Skalenhoehe. Zusammen mit der Mittellinie sieht das
      //--- Feld damit aus wie ein Indikatorfenster mit Gitter.
      if(OSP_ShowGridLines)
        {
         OSP_DrawLine("WWG_OS_GT",left,midY-half,panelW,OSP_GridThickness,OSP_GridColor,(int)OSP_GridStyle);
         OSP_DrawLine("WWG_OS_GB",left,midY+half,panelW,OSP_GridThickness,OSP_GridColor,(int)OSP_GridStyle);
        }
      for(int i=0;i<cnt;i++)
        {
         double v=vals[i];
         double prev=(i>0)?vals[i-1]:v;
         int hh=(int)MathRound(MathAbs(v)/scale*half);
         if(hh<1)hh=1;
         int yy=(v>=0)?(midY-hh):(midY+1);
         int xx=xs[i]-barW/2;
         if(xx<left)xx=left;
         if(xx+barW>left+panelW)xx=left+panelW-barW;
         color c=OSP_BarColor(v,prev);
         OSP_SetRect("WWG_OS_B"+IntegerToString(i),xx,yy,barW,hh,c,c,0);
        }
      g_OspBarObj=cnt;
      g_OspBar0Obj=bar0Idx;
      g_OspBar0X=(bar0Idx>=0)?xs[bar0Idx]:0;
      g_OspScale=scale;
      g_OspMidY=midY;
      g_OspHalf=half;
      if(OSP_ShowScale)
        {
         int sx=left+panelW-OSP_ScaleXOffset;
         SetLabel("WWG_OS_SCT",sx,top+2,OSP_ScalePlus+DoubleToString(scale,OSP_ScaleDigits),OSP_ScaleColor,OSP_ScaleSize);
         SetLabel("WWG_OS_SCM",sx,midY-8,OSP_ScaleMidText,OSP_ScaleMidColor,OSP_ScaleSize);
         SetLabel("WWG_OS_SCB",sx,top+panelH-16,OSP_ScaleMinus+DoubleToString(scale,OSP_ScaleDigits),OSP_ScaleColor,OSP_ScaleSize);
        }
      if(OSP_ShowTitle)SetLabel("WWG_OS_TTL",left+OSP_TitleXOffset,top+OSP_TitleYOffset,OSP_TitleText(),OSP_TitleColor,OSP_TitleSize);
      if(OSP_ShowSignalText)SetLabel("WWG_OS_SIG",left+OSP_StatusXOffset,top+panelH+OSP_StatusYOffset,OSP_StatusText(),OSP_StatusColor,OSP_StatusSize);
      g_OspSig=sig;
      g_OspDrawn=true;
      ChartRedraw();
      return;
     }
   //--- Leichtes Nachfuehren: nur die laufende Kerze und die Beschriftung
   if(g_OspBar0Obj>=0&&g_OspBar0Obj<g_OspBarObj)
     {
      double v0=iOsMA(sym,osTf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,0);
      if(v0!=EMPTY_VALUE)
        {
         double prev0=iOsMA(sym,osTf,OSP_Fast,OSP_Slow,OSP_Signal,OSP_Price,1);
         int hh=(int)MathRound(MathAbs(v0)/g_OspScale*g_OspHalf);
         if(hh<1)hh=1;
         if(hh>g_OspHalf)hh=g_OspHalf;
         int yy=(v0>=0)?(g_OspMidY-hh):(g_OspMidY+1);
         int xx=g_OspBar0X-barW/2;
         if(xx<left)xx=left;
         if(xx+barW>left+panelW)xx=left+panelW-barW;
         color c=OSP_BarColor(v0,prev0);
         OSP_SetRect("WWG_OS_B"+IntegerToString(g_OspBar0Obj),xx,yy,barW,hh,c,c,0);
        }
     }
   if(OSP_ShowTitle)SetLabel("WWG_OS_TTL",left+OSP_TitleXOffset,top+OSP_TitleYOffset,OSP_TitleText(),OSP_TitleColor,OSP_TitleSize);
   if(OSP_ShowSignalText)SetLabel("WWG_OS_SIG",left+OSP_StatusXOffset,top+panelH+OSP_StatusYOffset,OSP_StatusText(),OSP_StatusColor,OSP_StatusSize);
   ChartRedraw();
  }



//--- Klebecode: was der Manager an anderer Stelle hatte.
string WinTitle(string t) { return t; }
color  BtnTxt(color c)    { return c; }

//--- Kurzer Signalstand fuer das OsMA-Feld. Der Manager baut dort seine
//--- ganze Signal-Zeile; der EA zeigt die letzte Pfeilrichtung.
string SignalStatusText(string sep = "")
  {
   if(!g_SigOn) return "Signale aus";
   if(g_SigAlertDir > 0) return "letztes Signal LONG";
   if(g_SigAlertDir < 0) return "letztes Signal SHORT";
   return "kein frisches Signal";
  }

//--- Chart-Objekte, die NICHT vom EA stammen. Kommen welche dazu, wird das
//--- Panel nach vorn geholt. Die eigenen Linien und Pfeile zaehlen nicht.
int FremdeObjekte()
  {
   int n = 0;
   for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i);
      if(StringFind(nm, WW_PRE) == 0) continue;
      if(StringFind(nm, "WWG_") == 0) continue;
      n++;
     }
   return n;
  }

//--- Klartext eines EMA-Presets fuer Knopf und Rueckfrage. 0 = aus.
string EMA_PresetName(int p)
  {
   switch(p)
     {
      case 0: return "aus";
      case 1: return StringConcatenate("Preset 1 (EMA ", IntegerToString(EMA_Periode), ")");
      case 2: return "Preset 2 (5/8/13)";
      case 3: return "Preset 3 (21/50/200)";
      case 4: return "Preset 4 (Fibonacci 5-377)";
      case 5: return "Preset 5 (eigene MA-Linien)";
     }
   return "-";
  }

//==================================================================
//  MODUL: INDIKATOREN - EMA und VWAP als Linien im Chart
//  Die Einstellungen folgen -EMA8-VWAP-Cross-Pro-V.25-:
//  EMA 8 / weiss / Staerke 2, VWAP taeglich / typischer Kurs /
//  DodgerBlue / Staerke 2, EMA ueber dem VWAP.
//==================================================================
class CIndikator
  {
private:
   double   m_vwap[];
   double   m_ema[];
   int      m_anz;
   datetime m_letzteBar;
   datetime m_wertBar;    // fuer SorgeFuerWerte()
   bool     m_letztEma;
   bool     m_letztVwap;

   //--- Der Kurs, der in den VWAP eingeht.
   double VPreis(int tf, int shift)
     {
      double h = iHigh(g_sym, tf, shift);
      double l = iLow(g_sym, tf, shift);
      double c = iClose(g_sym, tf, shift);
      double o = iOpen(g_sym, tf, shift);
      switch(VWAP_Preis)
        {
         case VWP_GEWICHT: return (h + l + c + c) / 4.0;
         case VWP_MEDIAN:  return (h + l) / 2.0;
         case VWP_SCHLUSS: return c;
         case VWP_EROEFF:  return o;
        }
      return (h + l + c) / 3.0;      // VWP_TYPISCH
     }
   //--- Beginnt bei dieser Kerze eine neue VWAP-Periode?
   bool IstAnker(int tf, int shift)
     {
      datetime t0 = iTime(g_sym, tf, shift);
      datetime t1 = iTime(g_sym, tf, shift + 1);
      if(t0 <= 0 || t1 <= 0) return false;
      switch(VWAP_Reset)
        {
         case VWR_TAG:
            return (TimeDay(t0) != TimeDay(t1) || TimeMonth(t0) != TimeMonth(t1)
                    || TimeYear(t0) != TimeYear(t1));
         case VWR_WOCHE:
            return (((long)t0 / 604800) != ((long)t1 / 604800));
         case VWR_MONAT:
            return (TimeMonth(t0) != TimeMonth(t1) || TimeYear(t0) != TimeYear(t1));
         case VWR_STUNDE:
           {
            bool tagWechsel = (TimeDay(t0) != TimeDay(t1));
            int  h0 = TimeHour(t0), h1 = TimeHour(t1);
            return (tagWechsel || (h1 < VWAP_StartStunde && h0 >= VWAP_StartStunde));
           }
        }
      return false;   // VWR_ROLLEND
     }
   //--- Ein Liniensegment zwischen zwei Kerzen.
   //--- WICHTIG: beide Linien liegen IMMER hinten (OBJPROP_BACK).
   //--- Bis V.10 hing das an EMA_UeberVWAP - damit landete die EMA im
   //--- Vordergrund und malte durch das Dashboard. Zwei verschiedene
   //--- Dinge steckten in einem Schalter: "EMA ueber VWAP" (Reihenfolge
   //--- der beiden Linien) und "im Vordergrund" (vor dem Panel).
   //--- Die Reihenfolge der beiden Linien macht jetzt die Zeichenfolge.
   void Segment(string basis, int i, double yAlt, double yNeu,
                color c, int breite)
     {
      int tf = Period();
      datetime t1 = iTime(g_sym, tf, i + 1);
      datetime t2 = iTime(g_sym, tf, i);
      if(t1 <= 0 || t2 <= 0) return;

      string nm = WW_PRE + basis + IntegerToString(i);
      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_TREND, 0, t1, yAlt, t2, yNeu);
         g_MACreated = true;      // neu angelegt: das Panel muss wieder nach vorn
        }
      ObjectSetInteger(0, nm, OBJPROP_TIME1,  (long)t1);
      ObjectSetDouble (0, nm, OBJPROP_PRICE1, yAlt);
      ObjectSetInteger(0, nm, OBJPROP_TIME2,  (long)t2);
      ObjectSetDouble (0, nm, OBJPROP_PRICE2, yNeu);
      ObjectSetInteger(0, nm, OBJPROP_COLOR,      c);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH,      breite);
      ObjectSetInteger(0, nm, OBJPROP_STYLE,      STYLE_SOLID);
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT,  false);
      ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       !VWAP_VorKerzen);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
     }
   //--- Ueberzaehlige Segmente wegraeumen.
   void RaeumeAb(string basis, int abIndex)
     {
      for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
        {
         string nm = ObjectName(0, i);
         if(StringFind(nm, WW_PRE + basis) != 0) continue;
         int idx = (int)StringToInteger(StringSubstr(nm, StringLen(WW_PRE + basis)));
         if(idx >= abIndex) ObjectDelete(0, nm);
        }
     }

public:
   void Init()
     {
      m_anz = 0; m_letzteBar = 0; m_wertBar = 0;
      m_letztEma = false; m_letztVwap = false;
     }

   //--- Werte sicherstellen, auch wenn KEINE Linie gezeichnet wird.
   //--- Berechne() lief bis V.18 nur aus dem Zeichnen heraus - bei
   //--- abgeschalteter EMA oder VWAP waeren die Reihen leer oder
   //--- veraltet, und die Richtungsmodi 9 und 10 haetten daneben
   //--- gegriffen. Einmal je Kerze genuegt.
   void SorgeFuerWerte()
     {
      datetime b = iTime(g_sym, Period(), 0);
      if(m_anz > 0 && m_wertBar == b) return;
      Berechne();
      m_wertBar = b;
     }
   //--- V.38: wieviele Kerzen die Linien GEZEICHNET werden. Gerechnet wird
   //--- fuer die Signale womoeglich weiter - Objekte kosten Zeit.
   int ZeichenAnz()
     {
      int d = Linien_Kerzen;
      if(d < 10)    d = 10;
      if(d > m_anz) d = m_anz;
      return d;
     }
   //--- V.37: fuer die VWAP-Signale - beginnt bei dieser Kerze eine neue Periode?
   bool AnkerBei(int shift) { return IstAnker(Period(), shift); }
   int  Anzahl() { return m_anz; }
   double VWAPWert(int shift)
     {
      if(shift < 0 || shift >= m_anz) return 0.0;
      return m_vwap[shift];
     }
   double EMAWert(int shift)
     {
      if(shift < 0 || shift >= m_anz) return 0.0;
      return m_ema[shift];
     }

   //--- Beide Reihen neu rechnen.
   void Berechne()
     {
      int tf = Period();
      int n  = Linien_Kerzen;
      //--- V.38: fuer die VWAP-Signale weiter zurueck RECHNEN als gezeichnet wird.
      if(VWS_Active && VWS_ScanKerzen + VWS_TrendKerzen + 5 > n) n = VWS_ScanKerzen + VWS_TrendKerzen + 5;
      if(n < 10)   n = 10;
      if(n > 2000) n = 2000;
      int verf = iBars(g_sym, tf);
      if(n > verf - 2) n = verf - 2;
      if(n < 2) { m_anz = 0; return; }

      ArrayResize(m_vwap, n);
      ArrayResize(m_ema,  n);
      m_anz = n;

      int emaTf = (EMA_Zeit == ATF_CHART ? tf : (int)EMA_Zeit);
      int per   = EMA_Periode; if(per < 1) per = 8;

      //--- Von der aeltesten gezeichneten Kerze nach vorn. Bei
      //--- Neustart 5 (rollend) wird innerhalb des Fensters nicht
      //--- zurueckgesetzt - der Anker ist die aelteste Kerze.
      double pv = 0.0, vv = 0.0;
      for(int i = n - 1; i >= 0; i--)
        {
         if(VWAP_Reset != VWR_ROLLEND && i < n - 1 && IstAnker(tf, i))
           { pv = 0.0; vv = 0.0; }

         double kurs = VPreis(tf, i);
         double vol  = (double)iVolume(g_sym, tf, i);
         if(vol <= 0.0) vol = 1.0;
         pv += kurs * vol;
         vv += vol;
         m_vwap[i] = (vv > 0.0 ? pv / vv : kurs);
         m_ema[i]  = iMA(g_sym, emaTf, per, 0, EMA_Methode, EMA_Preis, i);
        }
     }

   //--- Zeichnen. Laeuft nur, wenn eine neue Kerze da ist oder ein
   //--- Knopf umgelegt wurde - 600 Objekte je Takt waeren zuviel.
   void Zeichne(bool erzwingen = false)
     {
      datetime bar = iTime(g_sym, Period(), 0);
      bool umschaltung = (g_emaAn != m_letztEma || g_vwapAn != m_letztVwap);
      bool noetig = (erzwingen || bar != m_letzteBar || umschaltung);
      if(!noetig) return;
      m_letzteBar = bar;
      m_letztEma  = g_emaAn;
      m_letztVwap = g_vwapAn;

      if(!g_emaAn && !g_vwapAn) { Raeume(); return; }

      //--- Wurde ein Schalter umgelegt, werden die Segmente komplett
      //--- neu angelegt. Nur so stimmt die Zeichenfolge - und damit,
      //--- welche Linie oben liegt - auch nach dem Wiedereinschalten.
      if(umschaltung) Raeume();

      Berechne();
      if(m_anz < 2) return;

      if(!g_vwapAn) RaeumeAb("VWP_", 0);
      if(!g_emaAn)  RaeumeAb("EMA_", 0);

      //--- Was zuerst angelegt wird, liegt weiter hinten. Damit die
      //--- Reihenfolge auch nach einem Ein-/Ausschalten stimmt, werden
      //--- beim Umschalten erst alle Segmente verworfen (siehe oben).
      //--- Seit V.30 zeichnet hier nur noch der VWAP. Die EMAs kommen aus
      //--- dem Manager-Teil (Presets); gerechnet wird die Handels-EMA
      //--- weiterhin hier fuer Richtung, Kreuzung und EMA-SL.
      ZeichneVWAP();
      RaeumeAb("VWP_", ZeichenAnz() - 1);
      RaeumeAb("EMA_", ZeichenAnz() - 1);

      //--- Das Panel soll ueber den frisch gezeichneten Linien bleiben.
      g_letzteObjAnz = FremdeObjekte();
     }

   void ZeichneVWAP()
     {
      if(!g_vwapAn) return;
      for(int i = 0; i < ZeichenAnz() - 1; i++)
         if(m_vwap[i] > 0.0 && m_vwap[i + 1] > 0.0)
            Segment("VWP_", i, m_vwap[i + 1], m_vwap[i], VWAP_Farbe, VWAP_Breite);
     }
   //--- VWAP ganz neu anlegen. Gebraucht, wenn er UEBER frisch gezeichneten
   //--- EMAs liegen soll (EMA_UeberVWAP = false).
   void NeuAnlegen()
     {
      Raeume();
      Zeichne(true);
     }
   void Raeume()
     {
      RaeumeAb("VWP_", 0);
      RaeumeAb("EMA_", 0);
      m_anz = 0;
     }
  };
CIndikator Indi;

//==================================================================
//  LIMIT-AUFTRAG UEBER BUY/SELL
//==================================================================
//--- Abstand des Limit-Auftrags fuer DIESES Symbol. Dieselbe Erkennung wie
//--- beim Spread-Filter: BTC bzw. BITCOIN, XAU bzw. GOLD im Symbolnamen.
double LimitAbstand()
  {
   string u = g_sym;
   StringToUpper(u);
   if(StringFind(u, "BTC") >= 0 || StringFind(u, "BITCOIN") >= 0) return Limit_Abstand_BTC;
   if(StringFind(u, "XAU") >= 0 || StringFind(u, "GOLD")    >= 0) return Limit_Abstand_Gold;
   return Limit_AbstandPips;
  }

//--- SL und TP stehen vom LIMIT-KURS aus, wie beim Pivot-Auftrag. Der
//--- Auftrag gehoert zur Leiter: Stufe und Soll werden sofort gemerkt;
//--- loest er aus, laeuft er wie jede andere Stufe weiter.
bool LimitAufgeben(bool kauf)
  {
   string grund;
   bool   nurSpread = false;
   if(!DarfEinsteigen(grund, nurSpread) && !nurSpread)
     {
      g_hinweis      = grund;
      g_hinweisFarbe = Farbe_Warnung;
      Log.Schreib("Limit abgelehnt: " + grund);
      return false;
     }
   double pip    = Sym.PipSize();
   int    typ    = (kauf ? OP_BUYLIMIT : OP_SELLLIMIT);
   double preis  = (kauf ? MarketInfo(g_sym, MODE_ASK) - LimitAbstand() * pip
                         : MarketInfo(g_sym, MODE_BID) + LimitAbstand() * pip);
   double betrag = Leiter.Betrag(g_aktStufe);
   double slDist = Markt.SL_Distanz(kauf ? OP_BUY : OP_SELL);
   if(slDist <= 0.0)
     {
      g_hinweis      = "SL-Abstand ist 0 - ATR pruefen";
      g_hinweisFarbe = Farbe_Minus;
      return false;
     }
   string meld;
   double lots = Markt.BerechneLot(betrag, slDist, meld);
   if(meld != "") Log.Schreib("Lot-Hinweis: " + meld);
   if(lots <= 0.0)
     {
      g_hinweis      = (meld != "" ? meld : "Lot konnte nicht bestimmt werden");
      g_hinweisFarbe = Farbe_Minus;
      return false;
     }
   double tpDist = Markt.TP_Distanz(slDist);
   int tk = Handel.EroeffneStop(typ, lots, preis, slDist, tpDist, g_aktStufe);
   if(tk <= 0)
     {
      g_hinweis      = "Limit-Auftrag abgelehnt - Abstand zum Kurs pruefen";
      g_hinweisFarbe = Farbe_Minus;
      return false;
     }
   Maschine.MerkeTicket(tk, g_aktStufe, betrag, lots);
   SchutzMerke(tk);
   g_limitTk        = tk;
   g_limitSeit      = TimeCurrent();
   g_letzteStufe    = g_aktStufe;
   g_letzteRichtung = (kauf ? OP_BUY : OP_SELL);
   Log.Schreib(StringConcatenate("LIMIT T", IntegerToString(tk), " | ",
               (kauf ? "BUYLIMIT" : "SELLLIMIT"), " @ ", DoubleToString(preis, g_digits),
               " | Stufe ", IntegerToString(g_aktStufe), "/", IntegerToString(g_stufenN),
               " | Risiko ", DoubleToString(betrag, 2), " | Lots ", DoubleToString(lots, 2),
               " | Abstand ", DoubleToString(LimitAbstand(), 1), "P"));
   g_hinweis      = StringConcatenate((kauf ? "BUY LIMIT" : "SELL LIMIT"), " @ ",
                    DoubleToString(preis, g_digits), " aufgegeben");
   g_hinweisFarbe = Farbe_Warnung;
   Zustand.Speichere();
   return true;
  }

//--- Den Limit-Auftrag dieser Leiter loeschen.
bool LimitLoeschen(string warum)
  {
   if(g_limitTk <= 0) return false;
   bool ok = Handel.LoescheStop(g_limitTk);
   Maschine.VergissTicket(g_limitTk);
   Log.Schreib(StringConcatenate("LIMIT T", IntegerToString(g_limitTk), " geloescht: ", warum));
   g_limitTk      = 0;
   g_limitSeit    = 0;
   g_hinweis      = "Limit-Auftrag geloescht: " + warum;
   g_hinweisFarbe = Farbe_Warnung;
   return ok;
  }

//--- In jedem Takt der Leiter: ausgeloest, geloescht, abgelaufen?
void LimitPflege()
  {
   if(g_limitTk <= 0) return;
   if(!OrderSelect(g_limitTk, SELECT_BY_TICKET))
     {
      g_limitTk = 0; g_limitSeit = 0;
      return;
     }
   if(OrderType() <= OP_SELL)
     {
      //--- Ausgeloest: ab jetzt eine normale Position der Leiter.
      Log.Schreib(StringConcatenate("LIMIT T", IntegerToString(g_limitTk), " ausgeloest @ ",
                  DoubleToString(OrderOpenPrice(), g_digits)));
      if(g_zyklusStart == 0)
        {
         g_zyklusStart = TimeCurrent();
         if(Kapital_Quelle == KQ_KONTO && g_kapLeiter <= 0.0)
            g_kapLeiter = Leiter.KapitalLive();
        }
      //--- War sie zwischen zwei Takten schon wieder zu, stand sie nie in
      //--- der Merkliste - dann jetzt dazu, damit sie verbucht wird.
      if(OrderCloseTime() != 0 && g_bekanntAnz < 64)
        {
         g_bekannt[g_bekanntAnz] = g_limitTk;
         g_bekanntAnz++;
        }
      g_hinweis      = StringConcatenate("Limit ausgeloest - Stufe ", IntegerToString(g_aktStufe), " laeuft");
      g_hinweisFarbe = Farbe_Plus;
      g_limitTk = 0; g_limitSeit = 0;
      Zustand.Speichere();
      return;
     }
   if(OrderCloseTime() != 0)
     {
      //--- Von Hand oder vom Broker geloescht.
      Maschine.VergissTicket(g_limitTk);
      Log.Schreib(StringConcatenate("LIMIT T", IntegerToString(g_limitTk), " ist nicht mehr da (geloescht)"));
      g_limitTk = 0; g_limitSeit = 0;
      Zustand.Speichere();
      return;
     }
   if(Limit_GueltigMin > 0 && TimeCurrent() - g_limitSeit >= Limit_GueltigMin * 60)
     {
      LimitLoeschen(StringConcatenate("nach ", IntegerToString(Limit_GueltigMin), " Minuten nicht ausgeloest"));
      Zustand.Speichere();
     }
  }

//==================================================================
//  WARTESCHLANGE UND AUTOMATIK-EINSTIEG
//==================================================================

//--- Einen Einstieg anfordern. Geht er sofort, wird er eroeffnet.
//--- Steht nur der Spread im Weg, wird er VORGEMERKT statt verworfen -
//--- bis V.16 war ein Knopfdruck bei zu hohem Spread schlicht weg.
void EinstiegAnfordern(int typ, string woher)
  {
   string grund;
   bool   nurSpread = false;
   if(DarfEinsteigen(grund, nurSpread))
     {
      OeffneStufe(typ);
      return;
     }

   if(Warte_Spread_An && nurSpread)
     {
      g_warteTyp  = typ;
      g_warteArt  = 0;
      g_warteKerze= 0;
      g_warteSeit = TimeCurrent();
      g_hinweis   = StringConcatenate((typ == OP_BUY ? "BUY" : "SELL"),
                    " vorgemerkt - wartet auf den Spread");
      g_hinweisFarbe = Farbe_Warnung;
      Log.Schreib(StringConcatenate("VORGEMERKT (", woher, "): ",
                  (typ == OP_BUY ? "BUY" : "SELL"), " | ", grund,
                  " | Grenze ", IntegerToString(Warte_Spread_Sek), "s"));
      return;
     }

   g_hinweis      = grund;
   g_hinweisFarbe = Farbe_Warnung;
   Log.Schreib("Einstieg abgelehnt: " + grund);
  }

//--- Die gewaehlte Order-Art als Wort.
string OrderArtTxt()
  {
   if(g_orderArt == OA_LIMIT) return "2-LIMIT";
   if(g_orderArt == OA_KERZE) return "3-KERZEN-OPEN";
   return "1-MARKET";
  }

//--- Die Zeiteinheit, auf deren Kerze der Knopf K wartet.
int KerzenOpenTF() { return Markt.TF(Kerzen_Open_TF); }

//--- Name dieser Zeiteinheit fuer die Anzeige: M1, M5, H1 ...
string KerzenOpenTxt()
  {
   int tf = KerzenOpenTF();
   if(tf < 60)    return "M" + IntegerToString(tf);
   if(tf < 1440)  return "H" + IntegerToString(tf / 60);
   return "D1";
  }

//--- V.42: geschaetzte Serverzeit JETZT. TimeCurrent() ist die Zeit des
//--- letzten Ticks und steht zwischen zwei Ticks still - bis V.41 blieb der
//--- Countdown bis zum Kerzen-Open deshalb stehen. Hier laeuft die PC-Uhr
//--- seit dem letzten Tick dazu.
datetime g_tcLetzt = 0;
datetime g_tcLokal = 0;
datetime ServerJetzt()
  {
   datetime tc = TimeCurrent();
   if(tc != g_tcLetzt) { g_tcLetzt = tc; g_tcLokal = TimeLocal(); }
   datetime s = tc + (TimeLocal() - g_tcLokal);
   return (s > tc ? s : tc);
  }

//--- Wieviele Sekunden die laufende Kerze noch hat.
int KerzenRestSek()
  {
   int tf = KerzenOpenTF();
   datetime auf = iTime(g_sym, tf, 0);
   if(auf <= 0) return 0;
   int rest = (int)(auf + tf * 60 - ServerJetzt());
   if(rest < 0) rest = 0;
   return rest;
  }

//--- Rest als mm:ss.
string KerzenRestTxt()
  {
   int r = KerzenRestSek();
   return StringConcatenate(IntegerToString(r / 60), ":",
          (r % 60 < 10 ? "0" : ""), IntegerToString(r % 60));
  }

//--- Einstieg auf das naechste Kerzen-Open vormerken. Eroeffnet wird
//--- beim ERSTEN TICK der neuen Kerze, also zum Markt - nicht genau
//--- zum Open-Kurs, den es als handelbaren Preis nicht gibt.
//--- V.42: Text der Statuszeile, solange auf das Kerzen-Open gewartet wird.
//--- Wird bei jedem Zeichnen neu gebildet, damit die Restzeit herunterzaehlt.
string KerzeWarteHinweis(int typ)
  {
   return StringConcatenate((typ == OP_BUY ? "BUY" : "SELL"),
          " wartet auf das naechste ", KerzenOpenTxt(), "-Open (noch ",
          KerzenRestTxt(), ")");
  }

void KerzeAnfordern(int typ, string woher)
  {
   g_warteTyp   = typ;
   g_warteArt   = 1;
   g_warteKerze = iTime(g_sym, KerzenOpenTF(), 0);
   g_warteSeit  = TimeCurrent();
   g_hinweis    = KerzeWarteHinweis(typ);
   g_hinweisFarbe = Farbe_Warnung;
   Log.Schreib(StringConcatenate("VORGEMERKT (", woher, "): ",
               (typ == OP_BUY ? "BUY" : "SELL"), " auf das naechste ",
               KerzenOpenTxt(), "-Open | Rest ", KerzenRestTxt()));
  }

//--- Ist dieser Slot frei fuer einen neuen Einstieg?
//--- Voraussetzung: der richtige Stand muss geladen sein.
bool SlotIstFrei()
  {
   Handel.SammleOffene();
   if(Handel.LeiterAnzahl() > 0) return false;
   if(PivotLaeuft())             return false;
   if(g_limitTk > 0)             return false;
   if(g_warteTyp >= 0)           return false;
   if(g_pvWunsch >= 0)           return false;
   return true;
  }

//--- Eine Vormerkung zuruecknehmen.
void WarteAbbrechen(string warum)
  {
   if(g_warteTyp < 0) return;
   Log.Schreib(StringConcatenate("Vormerkung ",
               (g_warteTyp == OP_BUY ? "BUY" : "SELL"), " verworfen: ", warum));
   g_warteTyp   = -1;
   g_warteSeit  = 0;
   g_warteArt   = 0;
   g_warteKerze = 0;
   g_hinweis    = "Vormerkung verworfen: " + warum;
   g_hinweisFarbe = Farbe_Warnung;
  }

//--- Bei jedem Takt: ist der Spread wieder in Ordnung?
void PruefeWarteschlange()
  {
   if(g_warteTyp < 0) return;

   //--- Wartegrund 1: auf die naechste Kerze.
   if(g_warteArt == 1)
     {
      if(Kerzen_Open_MaxSek > 0 &&
         TimeCurrent() - g_warteSeit >= Kerzen_Open_MaxSek)
        {
         WarteAbbrechen(StringConcatenate("Zeitgrenze von ",
                        IntegerToString(Kerzen_Open_MaxSek), "s erreicht"));
         return;
        }
      datetime jetztK = iTime(g_sym, KerzenOpenTF(), 0);
      if(jetztK <= 0 || jetztK == g_warteKerze) return;   // laeuft noch

      string grundK;
      bool   nurSpreadK = false;
      if(!DarfEinsteigen(grundK, nurSpreadK))
        {
         //--- Die Kerze ist da, aber der Spread steht im Weg: nicht
         //--- verwerfen, sondern auf den Spread weiterwarten.
         if(Warte_Spread_An && nurSpreadK)
           {
            g_warteArt   = 0;
            g_warteKerze = 0;
            g_warteSeit  = TimeCurrent();
            g_hinweis    = StringConcatenate((g_warteTyp == OP_BUY ? "BUY" : "SELL"),
                           " - Kerze offen, wartet jetzt auf den Spread");
            g_hinweisFarbe = Farbe_Warnung;
            Log.Schreib("Kerzen-Open erreicht, aber " + grundK +
                        " - Vormerkung laeuft als Spread-Vormerkung weiter");
            return;
           }
         WarteAbbrechen(grundK);
         return;
        }

      int typK = g_warteTyp;
      g_warteTyp   = -1;
      g_warteArt   = 0;
      g_warteKerze = 0;
      g_warteSeit  = 0;
      Log.Schreib(StringConcatenate(KerzenOpenTxt(), "-Kerze hat aufgemacht - ",
                  (typK == OP_BUY ? "BUY" : "SELL"), " wird eroeffnet"));
      OeffneStufe(typK);
      return;
     }

   if(Warte_Spread_Sek > 0 &&
      TimeCurrent() - g_warteSeit >= Warte_Spread_Sek)
     {
      WarteAbbrechen(StringConcatenate("Zeitgrenze von ",
                     IntegerToString(Warte_Spread_Sek), "s erreicht"));
      return;
     }

   string grund;
   bool   nurSpread = false;
   if(!DarfEinsteigen(grund, nurSpread))
     {
      //--- Liegt es weiter nur am Spread, wird weiter gewartet.
      //--- Ist etwas ANDERES dazugekommen, faellt die Vormerkung weg.
      if(!nurSpread) WarteAbbrechen(grund);
      return;
     }

   int typ = g_warteTyp;
   g_warteTyp   = -1;
   g_warteSeit  = 0;
   g_warteArt   = 0;
   g_warteKerze = 0;
   Log.Schreib(StringConcatenate("Spread wieder unter der Grenze (",
               IntegerToString(Sym.Spread()), ") - vorgemerkte ",
               (typ == OP_BUY ? "BUY" : "SELL"), "-Order wird eroeffnet"));
   OeffneStufe(typ);
  }

//--- Letztes Pivot-Hoch und -Tief. Dieselbe Technik wie die
//--- Swing-Suche fuer den Stop-Loss: das hoechste Hoch bzw. tiefste
//--- Tief der letzten N ABGESCHLOSSENEN Kerzen.
bool PivotWerteN(int tf, int kerzen, double &hoch, double &tief)
  {
   int n = kerzen; if(n < 2) n = 2;
   int ih = iHighest(g_sym, tf, MODE_HIGH, n, 1);
   int il = iLowest (g_sym, tf, MODE_LOW,  n, 1);
   if(ih < 0 || il < 0) return false;
   hoch = iHigh(g_sym, tf, ih);
   tief = iLow (g_sym, tf, il);
   return (hoch > 0.0 && tief > 0.0);
  }

//--- Dieselbe Suche mit der Kerzenzahl des Richtungsmodus 11.
bool PivotWerte(int tf, double &hoch, double &tief)
  {
   return PivotWerteN(tf, Auto_PivotKerzen, hoch, tief);
  }

//--- Wie viele Kerzen ist die letzte Kreuzung EMA gegen VWAP her?
//--- -1 heisst: in den geprueften Kerzen keine gefunden.
int CrossAlter()
  {
   Indi.SorgeFuerWerte();
   int n = Indi.Anzahl();
   if(n < 3) return -1;
   bool jetztOben = (Indi.EMAWert(0) >= Indi.VWAPWert(0));
   for(int i = 1; i < n - 1; i++)
     {
      if(Indi.VWAPWert(i) <= 0.0) break;
      bool oben = (Indi.EMAWert(i) >= Indi.VWAPWert(i));
      if(oben != jetztOben) return i;
     }
   return -1;
  }

//==================================================================
//  MODUL: RICHTUNGSFILTER (V.48/V.49/V.50, Abschnitte 5 bis 18)
//
//  Jeder Filter prueft nur EINES: Darf die Seite, die die Automatik
//  gerade nehmen will (Long oder Short aus Auto_Richtung), jetzt
//  eroeffnet werden? Sperrt ein Filter, wartet die Automatik und das
//  Dashboard nennt unter -Auto-Status: den Grund. Offene Trades bleiben
//  unberuehrt, geschlossen wird hier nie etwas.
//
//  Ab Werk sind alle Filter AUS - mit V.47-Sets handelt V.48 genau wie
//  V.47.
//
//  Vorbild fuer die Filter 4 bis 10: xBest Rv3.48. Dort gefundene Fehler
//  sind hier behoben (siehe SPEC, Punkt 212):
//   - Vergleiche immer mit dem Bid. Kerzen-Hochs, -Tiefs und -Schluesse
//     sind Bid-Kurse; mit dem Ask steckte der Spread im Vergleich (bei
//     BTC gut 16 USD), ein Kurs knapp unter dem Hoch galt als Ausbruch.
//   - Abstaende wahlweise in ATR statt Pips. 20 Pips sind bei Gold 2 USD,
//     bei BTC 0,20 USD - eine feste Pip-Zahl passt nie fuer beide.
//   - Tagestrend im ODER-Modus: eine Methode "keine" zaehlte als
//     Zustimmung, damit war der ganze Filter wirkungslos. Hier zaehlen
//     nur benutzte Methoden.
//   - RSI und MA-Steigung auf Wunsch nur mit geschlossenen Kerzen,
//     damit das Ergebnis innerhalb einer Kerze nicht hin und her springt.
//==================================================================

//--- Der Kurs, gegen den alle Filter pruefen: der Bid (siehe oben).
double FiltKurs()
  {
   return MarketInfo(g_sym, MODE_BID);
  }

string FiltSeite(int typ)
  {
   return (typ == OP_BUY ? "Long" : "Short");
  }

//--- Wert einer gleitenden Linie. schicht 0 = laufende Kerze.
double FiltMA(ENUM_ATR_TF zeit, int per, ENUM_MA_METHOD meth, int preis, int schicht)
  {
   if(per < 1) per = 1;
   return iMA(g_sym, Markt.TF(zeit), per, 0, meth, preis, schicht);
  }

//--- ATR der letzten GESCHLOSSENEN Kerze in Kurspunkten.
double FiltATR(ENUM_ATR_TF zeit, int per)
  {
   if(per < 1) per = 14;
   return iATR(g_sym, Markt.TF(zeit), per, 1);
  }

//--- Abstand in Kurspunkten: Pips oder ein Vielfaches des ATR.
double FiltStrecke(double wert, ENUM_FILT_EINHEIT einheit, ENUM_ATR_TF zeit, int atrPer)
  {
   if(einheit == FE_ATR) return wert * FiltATR(zeit, atrPer);
   return wert * g_pip;
  }

string FiltZahl(double v)
  {
   return DoubleToString(v, g_digits);
  }

//------------------------------------------------------------------
//  FILTER 1: EMA-KOMBI - Trend auf dem hoeheren Zeitrahmen (Abschnitt 5)
//  Long nur, wenn die schnelle EMA ueber der langsamen liegt und - auf
//  Wunsch - auch der Kurs ueber der langsamen. Short spiegelbildlich.
//------------------------------------------------------------------
bool Filt1_Trend(int typ, string &grund)
  {
   if(!Filt_Trend_Aktiv) return true;
   double s = FiltMA(Filt_Trend_TF, Filt_Trend_Schnell, Filt_Trend_Methode, PRICE_CLOSE, 0);
   double l = FiltMA(Filt_Trend_TF, Filt_Trend_Langsam, Filt_Trend_Methode, PRICE_CLOSE, 0);
   double k = FiltKurs();
   if(s <= 0.0 || l <= 0.0 || k <= 0.0)
     { grund = "Filter 1 Trend: keine Kursdaten"; return false; }
   bool ok;
   if(typ == OP_BUY) ok = (s > l && (!Filt_Trend_KursPruefen || k > l));
   else              ok = (s < l && (!Filt_Trend_KursPruefen || k < l));
   if(!ok)
      grund = StringConcatenate("Filter 1 Trend sperrt ", FiltSeite(typ), ": MA ",
              IntegerToString(Filt_Trend_Schnell), " ", (s > l ? "ueber" : "unter"),
              " MA ", IntegerToString(Filt_Trend_Langsam), ", Kurs ", (k > l ? "ueber" : "unter"),
              " MA ", IntegerToString(Filt_Trend_Langsam));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 2: EINSTIEG AUF DEM KURZEN ZEITRAHMEN (Abschnitt 6)
//  Long nur ueber der kurzen EMA (nicht in die laufende Korrektur
//  hinein kaufen), Short nur darunter.
//------------------------------------------------------------------
bool Filt2_Einstieg(int typ, string &grund)
  {
   if(!Filt_Einstieg_Aktiv) return true;
   double e = FiltMA(Filt_Einstieg_TF, Filt_Einstieg_Periode, Filt_Einstieg_Methode, PRICE_CLOSE, 0);
   double k = FiltKurs();
   if(e <= 0.0 || k <= 0.0)
     { grund = "Filter 2 Einstieg: keine Kursdaten"; return false; }
   bool ok = (typ == OP_BUY ? k > e : k < e);
   if(!ok)
      grund = StringConcatenate("Filter 2 Einstieg sperrt ", FiltSeite(typ), ": Kurs ",
              (k > e ? "ueber" : "unter"), " MA ", IntegerToString(Filt_Einstieg_Periode));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 3: HOECHSTABSTAND ZUR MA - kein Kauf am Top (Abschnitt 7)
//  Liegt der Kurs mehr als X ATR UEBER der Linie, ist Long gesperrt;
//  mehr als X ATR DARUNTER, ist Short gesperrt. Die Gegenseite bleibt
//  frei - sie wird von den anderen Filtern beurteilt.
//------------------------------------------------------------------
bool Filt3_Abstand(int typ, string &grund)
  {
   if(!Filt_Abst_Aktiv || Filt_Abst_MaxATR <= 0.0) return true;
   double e   = FiltMA(Filt_Abst_TF, Filt_Abst_Periode, Filt_Abst_Methode, PRICE_CLOSE, 0);
   double atr = FiltATR(Filt_Abst_TF, Filt_Abst_ATR_Periode);
   double k   = FiltKurs();
   if(e <= 0.0 || atr <= 0.0 || k <= 0.0)
     { grund = "Filter 3 Abstand: keine Kursdaten"; return false; }
   double abst = (typ == OP_BUY ? k - e : e - k) / atr;   // in ATR, positiv = ueberdehnt
   if(abst > Filt_Abst_MaxATR)
     {
      grund = StringConcatenate("Filter 3 Abstand sperrt ", FiltSeite(typ), ": Kurs ",
              DoubleToString(abst, 1), " ATR von der MA ", IntegerToString(Filt_Abst_Periode),
              " (erlaubt ", DoubleToString(Filt_Abst_MaxATR, 1), ")");
      return false;
     }
   return true;
  }

//------------------------------------------------------------------
//  FILTER 4: TAGESTREND A + B + C (Abschnitt 8, Vorbild xBest)
//  Bis zu drei Methoden: Kurs gegen Tages-Open, gegen den Vortages-
//  Schluss oder gegen eine MA auf hoeherem Zeitrahmen. UND = alle
//  benutzten muessen zustimmen, ODER = eine reicht.
//------------------------------------------------------------------
//--- Eine Methode. benutzt = false bei "keine"; ok sagt, ob sie die Seite erlaubt.
bool FiltTagMethode(ENUM_TAG_METHODE m, int typ, double puffer, bool &benutzt, string &name)
  {
   benutzt = (m != TGM_KEINE);
   if(!benutzt) return true;
   double ref = 0.0;
   switch(m)
     {
      case TGM_TAGESOPEN: ref = iOpen (g_sym, PERIOD_D1, 0); name = "Tages-Open";    break;
      case TGM_VORTAG:    ref = iClose(g_sym, PERIOD_D1, 1); name = "Vortag-Close";  break;
      case TGM_MA:
         ref  = FiltMA(Filt_Tag_MA_TF, Filt_Tag_MA_Periode, Filt_Tag_MA_Methode, PRICE_CLOSE, 0);
         name = StringConcatenate("MA ", IntegerToString(Filt_Tag_MA_Periode));
         break;
     }
   double k = FiltKurs();
   if(ref <= 0.0 || k <= 0.0) return false;
   return (typ == OP_BUY ? k > ref + puffer : k < ref - puffer);
  }

bool Filt4_Tag(int typ, string &grund)
  {
   if(!Filt_Tag_Aktiv) return true;
   double puffer = Filt_Tag_PufferPips * g_pip;
   ENUM_TAG_METHODE m[3];
   m[0] = Filt_Tag_Methode1; m[1] = Filt_Tag_Methode2; m[2] = Filt_Tag_Methode3;
   int  benutzt = 0, ja = 0;
   string nein = "";
   for(int i = 0; i < 3; i++)
     {
      bool b = false; string n = "";
      bool ok = FiltTagMethode(m[i], typ, puffer, b, n);
      if(!b) continue;
      benutzt++;
      if(ok) ja++;
      else   nein = (nein == "" ? n : nein + ", " + n);
     }
   if(benutzt == 0) return true;                       // keine Methode gewaehlt
   bool frei = (Filt_Tag_Verknuepfung == VK_UND ? ja == benutzt : ja > 0);
   if(!frei)
      grund = StringConcatenate("Filter 4 Tagestrend sperrt ", FiltSeite(typ), " (", nein, ")");
   return frei;
  }

//------------------------------------------------------------------
//  FILTER 5: STUPID-TRADE-SCHUTZ (Abschnitt 9, Vorbild xBest "Protector")
//  a) Top-Killer: kein Long knapp UNTER dem hoechsten Hoch der letzten
//     N Kerzen (liegt der Kurs darueber, ist es ein Ausbruch und frei).
//     Short spiegelbildlich am tiefsten Tief.
//  b) Momentum: Long erst, wenn der Kurs gegenueber dem Schluss vor N
//     Kerzen um mindestens X GEFALLEN ist (Einstieg nach Ruecksetzer,
//     nicht in den Anstieg hinein). Short erst nach einem Anstieg.
//------------------------------------------------------------------
bool Filt5_Schutz(int typ, string &grund)
  {
   if(!Filt_Schutz_Aktiv) return true;
   int    tf = Markt.TF(Filt_Schutz_TF);
   double k  = FiltKurs();
   if(k <= 0.0) { grund = "Filter 5 Schutz: keine Kursdaten"; return false; }

   if(Filt_Schutz_TopAktiv && Filt_Schutz_TopKerzen > 0)
     {
      double puffer = FiltStrecke(Filt_Schutz_TopAbstand, Filt_Schutz_Einheit, Filt_Schutz_TF, Filt_Schutz_ATR_Periode);
      if(puffer <= 0.0) { grund = "Filter 5 Schutz: ATR nicht lesbar"; return false; }
      if(typ == OP_BUY)
        {
         int ih = iHighest(g_sym, tf, MODE_HIGH, Filt_Schutz_TopKerzen, 1);
         double hoch = (ih >= 0 ? iHigh(g_sym, tf, ih) : 0.0);
         if(hoch > 0.0 && k < hoch && hoch - k < puffer)
           {
            grund = StringConcatenate("Filter 5 Top-Killer sperrt Long: Kurs knapp unter dem Hoch ", FiltZahl(hoch));
            return false;
           }
        }
      else
        {
         int il = iLowest(g_sym, tf, MODE_LOW, Filt_Schutz_TopKerzen, 1);
         double tief = (il >= 0 ? iLow(g_sym, tf, il) : 0.0);
         if(tief > 0.0 && k > tief && k - tief < puffer)
           {
            grund = StringConcatenate("Filter 5 Top-Killer sperrt Short: Kurs knapp ueber dem Tief ", FiltZahl(tief));
            return false;
           }
        }
     }

   if(Filt_Schutz_MomAktiv && Filt_Schutz_MomKerzen > 0)
     {
      double mind = FiltStrecke(Filt_Schutz_MomMin, Filt_Schutz_Einheit, Filt_Schutz_TF, Filt_Schutz_ATR_Periode);
      double alt  = iClose(g_sym, tf, Filt_Schutz_MomKerzen);
      if(alt <= 0.0 || mind < 0.0) { grund = "Filter 5 Schutz: keine Kursdaten"; return false; }
      double weg = (typ == OP_BUY ? alt - k : k - alt);   // positiv = Ruecksetzer gegen die Seite
      if(weg < mind)
        {
         grund = StringConcatenate("Filter 5 Momentum sperrt ", FiltSeite(typ), ": noch kein Ruecksetzer (",
                 (typ == OP_BUY ? "gefallen " : "gestiegen "), FiltZahl(MathMax(weg, 0.0)),
                 ", noetig ", FiltZahl(mind), ")");
         return false;
        }
     }
   return true;
  }

//------------------------------------------------------------------
//  FILTER 6: RSI (Abschnitt 10, Vorbild xBest)
//  Long nur, wenn der RSI in den letzten N Kerzen mindestens einmal
//  UNTER der Kauf-Schwelle war (Kauf nach Abkuehlung). Short nur, wenn
//  er UEBER der Verkaufs-Schwelle war.
//------------------------------------------------------------------
bool Filt6_RSI(int typ, string &grund)
  {
   if(!Filt_RSI_Aktiv) return true;
   int tf  = Markt.TF(Filt_RSI_TF);
   int per = Filt_RSI_Periode; if(per < 2) per = 14;
   int n   = Filt_RSI_Kerzen;  if(n < 1)   n = 1;
   int ab  = (Filt_RSI_NurGeschlossen ? 1 : 0);
   for(int i = ab; i < ab + n; i++)
     {
      double r = iRSI(g_sym, tf, per, PRICE_CLOSE, i);
      if(typ == OP_BUY  && r < Filt_RSI_KaufUnter)     return true;
      if(typ == OP_SELL && r > Filt_RSI_VerkaufUeber)  return true;
     }
   grund = StringConcatenate("Filter 6 RSI sperrt ", FiltSeite(typ), ": RSI war in ", IntegerToString(n),
           " Kerzen nicht ", (typ == OP_BUY ? "unter " + DoubleToString(Filt_RSI_KaufUnter, 0)
                                            : "ueber " + DoubleToString(Filt_RSI_VerkaufUeber, 0)));
   return false;
  }

//------------------------------------------------------------------
//  FILTER 7: KURS GEGEN MA (Abschnitt 11, Vorbild xBest "SMA 50")
//  Modus 1 mit dem Trend: Long nur ueber der Linie, Short nur darunter.
//  Modus 2 gegen den Trend: umgekehrt (Rueckkehr zum Mittel).
//------------------------------------------------------------------
bool Filt7_Seite(int typ, string &grund)
  {
   if(!Filt_MA_Aktiv) return true;
   double m = FiltMA(Filt_MA_TF, Filt_MA_Periode, Filt_MA_Methode, PRICE_CLOSE, 0);
   double k = FiltKurs();
   if(m <= 0.0 || k <= 0.0) { grund = "Filter 7 MA: keine Kursdaten"; return false; }
   bool oben = (k > m), unten = (k < m);
   bool ok;
   if(Filt_MA_Modus == FM_TREND) ok = (typ == OP_BUY ? oben : unten);
   else                          ok = (typ == OP_BUY ? unten : oben);
   if(!ok)
      grund = StringConcatenate("Filter 7 MA sperrt ", FiltSeite(typ), ": Kurs ",
              (oben ? "ueber" : (unten ? "unter" : "auf")), " MA ", IntegerToString(Filt_MA_Periode),
              (Filt_MA_Modus == FM_TREND ? " (mit Trend)" : " (gegen Trend)"));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 8: STEIGUNG DER MA (Abschnitt 12, Vorbild xBest "SMA Trend Check")
//  Verglichen wird die Linie jetzt mit ihrem Wert vor N Kerzen.
//  Modus 1: Long nur bei steigender, Short nur bei fallender Linie.
//  Modus 2: umgekehrt.
//------------------------------------------------------------------
bool Filt8_Steigung(int typ, string &grund)
  {
   if(!Filt_Steig_Aktiv) return true;
   int ab = (Filt_Steig_NurGeschlossen ? 1 : 0);
   int n  = Filt_Steig_Kerzen; if(n < 1) n = 1;
   double jetzt = FiltMA(Filt_Steig_TF, Filt_Steig_Periode, Filt_Steig_Methode, PRICE_CLOSE, ab);
   double vorher = FiltMA(Filt_Steig_TF, Filt_Steig_Periode, Filt_Steig_Methode, PRICE_CLOSE, ab + n);
   if(jetzt <= 0.0 || vorher <= 0.0) { grund = "Filter 8 Steigung: keine Kursdaten"; return false; }
   bool steigt = (jetzt > vorher), faellt = (jetzt < vorher);
   bool ok;
   if(Filt_Steig_Modus == FM_TREND) ok = (typ == OP_BUY ? steigt : faellt);
   else                             ok = (typ == OP_BUY ? faellt : steigt);
   if(!ok)
      grund = StringConcatenate("Filter 8 Steigung sperrt ", FiltSeite(typ), ": MA ",
              IntegerToString(Filt_Steig_Periode), (steigt ? " steigt" : (faellt ? " faellt" : " flach")),
              (Filt_Steig_Modus == FM_TREND ? " (mit Trend)" : " (gegen Trend)"));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 9: HILO (Abschnitt 13, Vorbild xBest)
//  Zwei Linien: MA der Hochs und MA der Tiefs. Modus 1 mit dem Trend:
//  Long nur ueber der Hoch-Linie, Short nur unter der Tief-Linie.
//  Modus 2 gegen den Trend: Long nur unter der Tief-Linie, Short nur
//  ueber der Hoch-Linie. Dazwischen ist in beiden Modi gesperrt.
//------------------------------------------------------------------
bool Filt9_HILO(int typ, string &grund)
  {
   if(!Filt_HILO_Aktiv) return true;
   double hi = FiltMA(Filt_HILO_TF, Filt_HILO_Periode, Filt_HILO_Methode, PRICE_HIGH, 0);
   double lo = FiltMA(Filt_HILO_TF, Filt_HILO_Periode, Filt_HILO_Methode, PRICE_LOW, 0);
   double k  = FiltKurs();
   if(hi <= 0.0 || lo <= 0.0 || k <= 0.0) { grund = "Filter 9 HILO: keine Kursdaten"; return false; }
   bool ueber = (k > hi), unter = (k < lo);
   bool ok;
   if(Filt_HILO_Modus == FM_TREND) ok = (typ == OP_BUY ? ueber : unter);
   else                            ok = (typ == OP_BUY ? unter : ueber);
   if(!ok)
      grund = StringConcatenate("Filter 9 HILO sperrt ", FiltSeite(typ), ": Kurs ",
              (ueber ? "ueber der Hoch-Linie" : (unter ? "unter der Tief-Linie" : "zwischen den Linien")));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 10: ZEITFILTER (Abschnitt 14)
//  Je Wochentag an/aus und ein Zeitfenster in Brokerzeit. Liegt der
//  Start nach dem Ende (z.B. 22:00 bis 06:00), gilt das Fenster ueber
//  Mitternacht.
//------------------------------------------------------------------
//--- "HH:MM" in Minuten seit Mitternacht. Unlesbar -> dflt.
int FiltMinuten(string t, int dflt)
  {
   t = StringTrimLeft(StringTrimRight(t));
   int p = StringFind(t, ":");
   if(p < 1) return dflt;
   int h = (int)StringToInteger(StringSubstr(t, 0, p));
   int m = (int)StringToInteger(StringSubstr(t, p + 1));
   if(h < 0 || h > 23 || m < 0 || m > 59) return dflt;
   return h * 60 + m;
  }

bool Filt10_Zeit(string &grund)
  {
   if(!Filt_Zeit_Aktiv) return true;
   datetime jetzt = TimeCurrent();
   int tag = TimeDayOfWeek(jetzt);              // 0 = Sonntag
   bool   an[7];
   string von[7], bis[7];
   an[0] = Filt_Zeit_So; von[0] = Filt_Zeit_So_Von; bis[0] = Filt_Zeit_So_Bis;
   an[1] = Filt_Zeit_Mo; von[1] = Filt_Zeit_Mo_Von; bis[1] = Filt_Zeit_Mo_Bis;
   an[2] = Filt_Zeit_Di; von[2] = Filt_Zeit_Di_Von; bis[2] = Filt_Zeit_Di_Bis;
   an[3] = Filt_Zeit_Mi; von[3] = Filt_Zeit_Mi_Von; bis[3] = Filt_Zeit_Mi_Bis;
   an[4] = Filt_Zeit_Do; von[4] = Filt_Zeit_Do_Von; bis[4] = Filt_Zeit_Do_Bis;
   an[5] = Filt_Zeit_Fr; von[5] = Filt_Zeit_Fr_Von; bis[5] = Filt_Zeit_Fr_Bis;
   an[6] = Filt_Zeit_Sa; von[6] = Filt_Zeit_Sa_Von; bis[6] = Filt_Zeit_Sa_Bis;
   string namen[7] = {"Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"};
   if(!an[tag])
     {
      grund = StringConcatenate("Filter 10 Zeit: am ", namen[tag], " kein Handel");
      return false;
     }
   int a = FiltMinuten(von[tag], 0);
   int b = FiltMinuten(bis[tag], 1439);
   int m = TimeHour(jetzt) * 60 + TimeMinute(jetzt);
   bool drin = (a <= b ? (m >= a && m <= b) : (m >= a || m <= b));
   if(!drin)
      grund = StringConcatenate("Filter 10 Zeit: ausserhalb ", von[tag], " bis ", bis[tag]);
   return drin;
  }

//------------------------------------------------------------------
//  FILTER 11: KERZEN IN FOLGE (Abschnitt 15, V.49)
//  Erst "scharf", wenn eine Serie gleichfarbiger GESCHLOSSENER Kerzen
//  da war - auf bis zu drei Zeitrahmen, alle gewaehlten muessen passen.
//  Modus 1 mit dem Trend: nach gruener Serie Long, nach roter Short.
//  Modus 2 gegen den Trend: nach gruener Serie Short, nach roter Long.
//------------------------------------------------------------------
//--- Farbe einer Kerze: 1 gruen, -1 rot, 0 Doji (Koerper unter X % der Spanne).
int FiltKerzenFarbe(int tf, int i)
  {
   double o = iOpen(g_sym, tf, i), c = iClose(g_sym, tf, i);
   double h = iHigh(g_sym, tf, i), l = iLow(g_sym, tf, i);
   double sp = h - l;
   if(sp <= 0.0 || MathAbs(c - o) < sp * Filt_Folge_DojiPct / 100.0) return 0;
   return (c > o ? 1 : -1);
  }

//--- Gibt es auf diesem Zeitrahmen eine Serie von mind. n Kerzen der Farbe f,
//--- die hoechstens Filt_Folge_MaxAlter Kerzen vor der letzten geschlossenen endet?
bool FiltSerieDa(ENUM_ATR_TF zeit, int n, int f)
  {
   if(n <= 0) return true;
   int tf = Markt.TF(zeit);
   int alter = Filt_Folge_MaxAlter; if(alter < 0) alter = 0;
   for(int ende = 1; ende <= 1 + alter; ende++)
     {
      int zahl = 0;
      for(int i = ende; i < ende + n + 100; i++)
        {
         int fb = FiltKerzenFarbe(tf, i);
         if(fb == 0)
           {
            if(Filt_Folge_DojiBricht) break;
            continue;                             // Doji ueberspringen
           }
         if(fb != f) break;
         zahl++;
         if(zahl >= n) return true;
        }
     }
   return false;
  }

bool Filt11_Folge(int typ, string &grund)
  {
   if(!Filt_Folge_Aktiv) return true;
   //--- Welche Farbe muss die Serie haben?
   int f = (typ == OP_BUY ? 1 : -1);
   if(Filt_Folge_Modus == FM_GEGEN) f = -f;
   ENUM_ATR_TF z[3]; int n[3];
   z[0] = Filt_Folge1_TF; n[0] = Filt_Folge1_Anzahl;
   z[1] = Filt_Folge2_TF; n[1] = Filt_Folge2_Anzahl;
   z[2] = Filt_Folge3_TF; n[2] = Filt_Folge3_Anzahl;
   for(int k = 0; k < 3; k++)
     {
      if(n[k] <= 0) continue;
      if(!FiltSerieDa(z[k], n[k], f))
        {
         grund = StringConcatenate("Filter 11 Folge sperrt ", FiltSeite(typ), ": keine ",
                 IntegerToString(n[k]), " ", (f > 0 ? "gruenen" : "roten"), " Kerzen in Folge auf ",
                 ATR_TfToString(Markt.TF(z[k])));
         return false;
        }
     }
   return true;
  }

//------------------------------------------------------------------
//  FILTER 12: ANTEIL GRUEN / ROT (Abschnitt 16, V.49)
//  Ueber die letzten N geschlossenen Kerzen (auf Wunsch 2 oder 3 Bloecke
//  hintereinander, jeder muss passen) wird der gruene Anteil gemessen:
//  1 Anzahl | 2 Kerzenkoerper (Qstick) | 3 Kauf- gegen Verkaufsdruck mit
//  Dochten | 4 Balance of Power. Long bei gruenem Anteil >= X %, Short bei
//  rotem Anteil >= X % (Modus 2 umgekehrt).
//------------------------------------------------------------------
//--- Gruener Anteil 0..100 eines Blocks ab Kerze ab. -1 = nicht messbar.
double FiltGruenAnteil(int tf, int ab, int n)
  {
   double g = 0.0, r = 0.0, bop = 0.0;
   int    m = 0;
   for(int i = ab; i < ab + n; i++)
     {
      double o = iOpen(g_sym, tf, i), c = iClose(g_sym, tf, i);
      double h = iHigh(g_sym, tf, i), l = iLow(g_sym, tf, i);
      if(o <= 0.0 || h <= 0.0) return -1.0;
      switch(Filt_Anteil_Methode)
        {
         case AM_ANZAHL:  if(c > o) g += 1.0; else if(c < o) r += 1.0; break;
         case AM_KOERPER: if(c > o) g += c - o; else r += o - c; break;
         case AM_DRUCK:   g += c - l; r += h - c; break;
         case AM_BOP:     if(h > l) { bop += (c - o) / (h - l); m++; } break;
        }
     }
   if(Filt_Anteil_Methode == AM_BOP)
      return (m > 0 ? (bop / m + 1.0) * 50.0 : -1.0);
   if(g + r <= 0.0) return -1.0;
   return 100.0 * g / (g + r);
  }

bool Filt12_Anteil(int typ, string &grund)
  {
   if(!Filt_Anteil_Aktiv) return true;
   int tf = Markt.TF(Filt_Anteil_TF);
   int n  = Filt_Anteil_Kerzen; if(n < 1) n = 10;
   int b  = Filt_Anteil_Bloecke; if(b < 1) b = 1; if(b > 3) b = 3;
   bool willGruen = (typ == OP_BUY);
   if(Filt_Anteil_Modus == FM_GEGEN) willGruen = !willGruen;
   for(int k = 0; k < b; k++)
     {
      double gr = FiltGruenAnteil(tf, 1 + k * n, n);
      if(gr < 0.0) { grund = "Filter 12 Anteil: keine Kursdaten"; return false; }
      double anteil = (willGruen ? gr : 100.0 - gr);
      if(anteil < Filt_Anteil_MinPct)
        {
         grund = StringConcatenate("Filter 12 Anteil sperrt ", FiltSeite(typ), ": ",
                 (willGruen ? "gruen " : "rot "), DoubleToString(anteil, 0), " % (Block ",
                 IntegerToString(k + 1), ", noetig ", DoubleToString(Filt_Anteil_MinPct, 0), " %)");
         return false;
        }
     }
   return true;
  }

//------------------------------------------------------------------
//  FILTER 13: MEAN REVERSION / UEBERDEHNUNG (Abschnitt 17, V.49)
//  Einstieg NUR, wenn der Kurs weit von der Linie weg ist: Long erst
//  mindestens X UNTER der MA, Short erst mindestens X DARUEBER.
//  Messart: 1 ATR (Keltner) | 2 Standardabweichungen (Bollinger/Z-Score)
//  | 3 Prozent (Envelope) | 4 CCI (dann gilt X als CCI-Schwelle, z.B. 100).
//  Achtung: widerspricht Trendfiltern (1, 7 und 9 mit dem Trend).
//------------------------------------------------------------------
bool Filt13_MeanRev(int typ, string &grund)
  {
   if(!Filt_MR_Aktiv || Filt_MR_Min <= 0.0) return true;
   int tf = Markt.TF(Filt_MR_TF);
   double k = FiltKurs();
   double d = 0.0;                                   // positiv = ueber der Linie
   string einheit = "";
   if(Filt_MR_Messart == MR_CCI)
     {
      int cp = Filt_MR_CCI_Periode; if(cp < 2) cp = 20;
      d = iCCI(g_sym, tf, cp, PRICE_TYPICAL, 0);
      einheit = " CCI";
     }
   else
     {
      double ma = FiltMA(Filt_MR_TF, Filt_MR_Periode, Filt_MR_Methode, PRICE_CLOSE, 0);
      if(ma <= 0.0 || k <= 0.0) { grund = "Filter 13 Mean Reversion: keine Kursdaten"; return false; }
      if(Filt_MR_Messart == MR_ATR)
        {
         double atr = FiltATR(Filt_MR_TF, Filt_MR_ATR_Periode);
         if(atr <= 0.0) { grund = "Filter 13 Mean Reversion: ATR nicht lesbar"; return false; }
         d = (k - ma) / atr; einheit = " ATR";
        }
      else if(Filt_MR_Messart == MR_STDABW)
        {
         double sd = iStdDev(g_sym, tf, (Filt_MR_Periode < 2 ? 20 : Filt_MR_Periode), 0, Filt_MR_Methode, PRICE_CLOSE, 0);
         if(sd <= 0.0) { grund = "Filter 13 Mean Reversion: Standardabweichung nicht lesbar"; return false; }
         d = (k - ma) / sd; einheit = " Std.-Abw.";
        }
      else
        {
         d = (k - ma) / ma * 100.0; einheit = " %";
        }
     }
   bool ok = (typ == OP_BUY ? d <= -Filt_MR_Min : d >= Filt_MR_Min);
   if(!ok)
      grund = StringConcatenate("Filter 13 Mean Reversion sperrt ", FiltSeite(typ), ": Abstand ",
              DoubleToString(d, 1), einheit, ", noetig ", (typ == OP_BUY ? "-" : "+"),
              DoubleToString(Filt_MR_Min, 1));
   return ok;
  }

//------------------------------------------------------------------
//  FILTER 14: MARKTPHASE - TREND ODER SEITWAERTS (Abschnitt 18, V.50)
//
//  Dieser Filter fragt nicht nach der Richtung, sondern nach der
//  VERFASSUNG des Marktes: laeuft er oder pendelt er? Bis zu DREI
//  Messungen koennen zugleich verlangt werden (UND) oder es genuegt eine
//  (ODER). Jede Messung hat eigene Methode, eigenen Zeitrahmen, eigene
//  Periode, eigenen Vergleich und eigene Schwelle. Sperrt der Filter,
//  pausiert die Automatik - offene Trades bleiben unberuehrt.
//
//  Die zehn Methoden und wofuer die Fachwelt sie benutzt:
//   1 ADX (Wilder)            Trendstaerke. Ueber 20-25 laeuft der Markt,
//                             unter 15-20 pendelt er.
//   2 Choppiness Index        Zurueckgelegter Weg gegen die Spanne, 0-100.
//                             Ueber 61,8 = seitwaerts, unter 38,2 = Trend.
//   3 Effizienz-Verhaeltnis   Kaufman: Netto-Strecke geteilt durch den Weg,
//     (Kaufman ER)            0-100. Der Kern der KAMA.
//   4 R-Quadrat               Guete einer Regressionsgeraden durch die
//                             Kurse, 0-100 - dieselbe Zahl, die in der
//                             Backtest-Uebersicht als "Gerade" steht.
//   5 ATR-Verhaeltnis         kurzer ATR gegen langen ATR in %. Unter 100
//                             schlaeft die Bewegung ein (Vol-Regime).
//   6 Bollinger-Bandbreite    Bandbreite in % vom Kurs. Enge Baender =
//                             Squeeze, Ruhe vor der Bewegung.
//   7 Kanalbreite in ATR      Hoch minus Tief der letzten N Kerzen,
//                             gemessen in ATR. Kleine Werte = Klemme.
//   8 Autokorrelation         Zusammenhang aufeinanderfolgender
//                             Kursschritte, -100 bis +100. Plus =
//                             Trendneigung, Minus = Rueckkehr zum Mittel.
//   9 Varianz-Verhaeltnis     Lo/MacKinlay: Streuung ueber k Kerzen gegen
//                             die k-fache Streuung einer Kerze, in %.
//                             Ueber 100 = Trend, unter 100 = Pendeln.
//                             Verwandt mit dem Hurst-Exponenten.
//  10 Steigung in ATR         Steigung der Regressionsgeraden je Kerze in
//                             % eines ATR - so normieren CTAs Trends.
//
//  SCHWELLE ALS PERZENTIL (Filt_Phase_Perzentil): dann ist die Schwelle
//  kein fester Wert, sondern ein Rang. 80 heisst "nur handeln, wenn der
//  Messwert zu den obersten 20 % der letzten Filt_Phase_RangFenster
//  Kerzen gehoert". Damit passt sich der Filter von selbst an Gold, an
//  BTC und an ruhige wie wilde Monate an. Genau so rechnen Profis: in
//  Rangzahlen, nicht in festen Schwellen.
//
//  Gerechnet wird nur mit GESCHLOSSENEN Kerzen (Schicht 1) und nur EINMAL
//  je Kerze; bis zur naechsten Kerze gilt der gemerkte Wert. Das haelt
//  den Filter im Backtest schnell und das Ergebnis innerhalb einer Kerze
//  ruhig.
//------------------------------------------------------------------

//--- Gedaechtnis je Messung: wann gerechnet, Messwert, wirksame Schwelle.
datetime g_phZeit[3]    = {0, 0, 0};
double   g_phWert[3]    = {0.0, 0.0, 0.0};
double   g_phSchwelle[3] = {0.0, 0.0, 0.0};
bool     g_phOk[3]      = {false, false, false};

//--- Hoechstes Hoch / tiefstes Tief von n Kerzen ab Schicht ab.
double PhaseHoch(int tf, int ab, int n)
  {
   double h = iHigh(g_sym, tf, ab);
   for(int i = ab + 1; i < ab + n; i++)
     {
      double x = iHigh(g_sym, tf, i);
      if(x > h) h = x;
     }
   return h;
  }

double PhaseTief(int tf, int ab, int n)
  {
   double l = iLow(g_sym, tf, ab);
   for(int i = ab + 1; i < ab + n; i++)
     {
      double x = iLow(g_sym, tf, i);
      if(x > 0.0 && x < l) l = x;
     }
   return l;
  }

//--- Methode 2: Choppiness Index. 100 * log(Summe der echten Spannen /
//--- Gesamtspanne) / log(n). Viel Weg auf wenig Strecke = hoher Wert.
bool PhaseChop(int tf, int ab, int n, double &wert)
  {
   double summe = 0.0;
   for(int i = ab; i < ab + n; i++)
     {
      double h = iHigh(g_sym, tf, i), l = iLow(g_sym, tf, i), cv = iClose(g_sym, tf, i + 1);
      if(h <= 0.0 || cv <= 0.0) return false;
      summe += MathMax(h, cv) - MathMin(l, cv);
     }
   double spanne = PhaseHoch(tf, ab, n) - PhaseTief(tf, ab, n);
   if(spanne <= 0.0 || summe <= 0.0 || n < 2) return false;
   wert = 100.0 * MathLog(summe / spanne) / MathLog((double)n);
   return true;
  }

//--- Methode 3: Kaufman-Effizienz. Netto-Strecke gegen zurueckgelegten Weg.
bool PhaseER(int tf, int ab, int n, double &wert)
  {
   double a = iClose(g_sym, tf, ab), b = iClose(g_sym, tf, ab + n);
   if(a <= 0.0 || b <= 0.0) return false;
   double weg = 0.0;
   for(int i = ab; i < ab + n; i++)
      weg += MathAbs(iClose(g_sym, tf, i) - iClose(g_sym, tf, i + 1));
   if(weg <= 0.0) return false;
   wert = 100.0 * MathAbs(a - b) / weg;
   return true;
  }

//--- Regressionsgerade durch n Schlusskurse: R-Quadrat in % und Steigung
//--- je Kerze in Kurspunkten. x laeuft von alt nach neu, das Vorzeichen
//--- der Steigung ist also die Trendrichtung.
bool PhaseRegression(int tf, int ab, int n, double &r2, double &steigung)
  {
   if(n < 3) return false;
   double sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0, syy = 0.0;
   for(int k = 0; k < n; k++)
     {
      double x = (double)k;
      double y = iClose(g_sym, tf, ab + n - 1 - k);
      if(y <= 0.0) return false;
      sx += x; sy += y; sxx += x * x; sxy += x * y; syy += y * y;
     }
   double nn = (double)n;
   double nenX = nn * sxx - sx * sx;
   if(nenX <= 0.0) return false;
   steigung = (nn * sxy - sx * sy) / nenX;
   double nenY = nn * syy - sy * sy;
   if(nenY <= 0.0) { r2 = 0.0; return true; }     // waagerechte Linie
   double r = (nn * sxy - sx * sy) / MathSqrt(nenX * nenY);
   r2 = 100.0 * r * r;
   return true;
  }

//--- Methode 8: Autokorrelation der Kursschritte, -100 bis +100.
//--- Plus = auf einen Schritt folgt meist ein gleichgerichteter (Trend),
//--- Minus = es folgt meist ein Gegenschritt (Pendeln).
bool PhaseAutokorr(int tf, int ab, int n, double &wert)
  {
   double sx = 0.0, sy = 0.0, sxx = 0.0, syy = 0.0, sxy = 0.0;
   int m = 0;
   for(int i = ab; i < ab + n; i++)
     {
      double c0 = iClose(g_sym, tf, i), c1 = iClose(g_sym, tf, i + 1), c2 = iClose(g_sym, tf, i + 2);
      if(c0 <= 0.0 || c1 <= 0.0 || c2 <= 0.0) return false;
      double a = c0 - c1, b = c1 - c2;
      sx += a; sy += b; sxx += a * a; syy += b * b; sxy += a * b;
      m++;
     }
   if(m < 5) return false;
   double mm = (double)m;
   double nen = (mm * sxx - sx * sx) * (mm * syy - sy * sy);
   if(nen <= 0.0) return false;
   wert = 100.0 * (mm * sxy - sx * sy) / MathSqrt(nen);
   return true;
  }

//--- Methode 9: Varianz-Verhaeltnis nach Lo/MacKinlay. Streuung der
//--- k-Kerzen-Schritte gegen die k-fache Streuung der Ein-Kerzen-Schritte.
//--- Ueber 100 % laeuft der Markt, unter 100 % holt er sich zurueck.
bool PhaseVarVerh(int tf, int ab, int n, int k, double &wert)
  {
   if(k < 2) k = 2;
   if(n < k + 5) return false;
   double s1 = 0.0, q1 = 0.0, sk = 0.0, qk = 0.0;
   for(int i = ab; i < ab + n; i++)
     {
      double c0 = iClose(g_sym, tf, i), c1 = iClose(g_sym, tf, i + 1), ck = iClose(g_sym, tf, i + k);
      if(c0 <= 0.0 || c1 <= 0.0 || ck <= 0.0) return false;
      double r1 = c0 - c1, rk = c0 - ck;
      s1 += r1; q1 += r1 * r1;
      sk += rk; qk += rk * rk;
     }
   double nn = (double)n;
   double var1 = (q1 - s1 * s1 / nn) / (nn - 1.0);
   double vark = (qk - sk * sk / nn) / (nn - 1.0);
   if(var1 <= 0.0) return false;
   wert = 100.0 * vark / ((double)k * var1);
   return true;
  }

//--- Wieviele Kerzen die Methode braucht. Ohne das wuerde eine Methode,
//--- die mit 30 Kerzen auskommt, an der Geschichte fuer eine andere
//--- scheitern.
int PhaseBraucht(ENUM_PHASE_METHODE m, int n, int fak, int ab)
  {
   switch(m)
     {
      case PM_ADX:      return ab + 2 * n + 5;
      case PM_ATRVERH:  return ab + n * fak + 5;
      case PM_VARVERH:  return ab + n + fak + 5;
      case PM_AUTOKORR: return ab + n + 5;
     }
   return ab + n + 5;
  }

//--- EIN Messwert einer Methode, Schicht ab (1 = letzte geschlossene
//--- Kerze). false = nicht messbar, dann sperrt der Filter nicht wegen
//--- fehlender Daten, sondern meldet es.
bool PhaseMessung(ENUM_PHASE_METHODE m, int tf, int per, int ab, double &wert)
  {
   wert = 0.0;
   int n = per; if(n < 3) n = 14;
   int fak = Filt_Phase_LangFaktor; if(fak < 2) fak = 2; if(fak > 20) fak = 20;
   int atrP = Filt_Phase_ATR_Periode; if(atrP < 2) atrP = 14;
   if(iBars(g_sym, tf) < PhaseBraucht(m, n, fak, ab)) return false;
   double r2 = 0.0, steig = 0.0;
   switch(m)
     {
      case PM_ADX:
        {
         wert = iADX(g_sym, tf, n, PRICE_CLOSE, MODE_MAIN, ab);
         return (wert > 0.0);
        }
      case PM_CHOP:  return PhaseChop(tf, ab, n, wert);
      case PM_ER:    return PhaseER(tf, ab, n, wert);
      case PM_R2:
        {
         if(!PhaseRegression(tf, ab, n, r2, steig)) return false;
         wert = r2; return true;
        }
      case PM_ATRVERH:
        {
         double ak = iATR(g_sym, tf, n, ab);
         double al = iATR(g_sym, tf, n * fak, ab);
         if(ak <= 0.0 || al <= 0.0) return false;
         wert = 100.0 * ak / al; return true;
        }
      case PM_BBBREITE:
        {
         double ma = iMA(g_sym, tf, n, 0, MODE_SMA, PRICE_CLOSE, ab);
         double sd = iStdDev(g_sym, tf, n, 0, MODE_SMA, PRICE_CLOSE, ab);
         if(ma <= 0.0 || sd <= 0.0) return false;
         wert = 100.0 * 4.0 * sd / ma; return true;      // (oben - unten) / Mitte
        }
      case PM_KANAL:
        {
         double atr = iATR(g_sym, tf, atrP, ab);
         double sp  = PhaseHoch(tf, ab, n) - PhaseTief(tf, ab, n);
         if(atr <= 0.0 || sp <= 0.0) return false;
         wert = sp / atr; return true;
        }
      case PM_AUTOKORR: return PhaseAutokorr(tf, ab, n, wert);
      case PM_VARVERH:  return PhaseVarVerh(tf, ab, n, fak, wert);
      case PM_STEIGUNG:
        {
         double atr2 = iATR(g_sym, tf, atrP, ab);
         if(atr2 <= 0.0) return false;
         if(!PhaseRegression(tf, ab, n, r2, steig)) return false;
         wert = 100.0 * MathAbs(steig) / atr2; return true;
        }
     }
   return false;
  }

//--- Die Schwelle als Rang: der Wert, unter dem p Prozent der letzten
//--- Kerzen lagen. Eigene Messung je Kerze, darum nur einmal je Kerze
//--- aufgerufen.
bool PhaseRang(ENUM_PHASE_METHODE m, int tf, int per, double p, double &schwelle)
  {
   int w = Filt_Phase_RangFenster;
   if(w < 20) w = 20;
   if(w > 500) w = 500;
   double liste[];
   ArrayResize(liste, w);
   int z = 0;
   for(int ab = 1; ab <= w; ab++)
     {
      double v = 0.0;
      if(PhaseMessung(m, tf, per, ab, v)) { liste[z] = v; z++; }
     }
   if(z < 20) return false;
   ArrayResize(liste, z);
   ArraySort(liste, WHOLE_ARRAY, 0, MODE_ASCEND);
   if(p < 0.0)   p = 0.0;
   if(p > 100.0) p = 100.0;
   int idx = (int)MathRound((p / 100.0) * (double)(z - 1));
   if(idx < 0)  idx = 0;
   if(idx >= z) idx = z - 1;
   schwelle = liste[idx];
   return true;
  }

//--- Kurzname einer Methode fuer das Dashboard.
string PhaseName(ENUM_PHASE_METHODE m)
  {
   switch(m)
     {
      case PM_ADX:      return "ADX";
      case PM_CHOP:     return "Choppiness";
      case PM_ER:       return "Effizienz";
      case PM_R2:       return "R-Quadrat";
      case PM_ATRVERH:  return "ATR-Verh.";
      case PM_BBBREITE: return "BB-Breite";
      case PM_KANAL:    return "Kanal/ATR";
      case PM_AUTOKORR: return "Autokorr.";
      case PM_VARVERH:  return "Varianz-Verh.";
      case PM_STEIGUNG: return "Steigung/ATR";
     }
   return "keine";
  }

//--- Eine Messung pruefen. nr 0-2 nur fuer das Gedaechtnis.
//--- text bekommt "ADX H1 18,4 < 22" fuer das Dashboard.
bool PhaseTestOk(int nr, ENUM_PHASE_METHODE m, ENUM_ATR_TF zeit, int per,
                 ENUM_PHASE_VGL vgl, double schwelleEin, string &text)
  {
   text = "";
   if(m == PM_KEINE) return true;                  // Messung nicht benutzt
   int tf = Markt.TF(zeit);
   datetime jetzt = iTime(g_sym, tf, 0);
   //--- Einmal je Kerze rechnen, dann merken.
   if(g_phZeit[nr] != jetzt || jetzt == 0)
     {
      double v = 0.0, s = schwelleEin;
      bool ok = PhaseMessung(m, tf, per, 1, v);
      if(ok && Filt_Phase_Perzentil)
         ok = PhaseRang(m, tf, per, schwelleEin, s);
      g_phOk[nr]       = ok;
      g_phWert[nr]     = v;
      g_phSchwelle[nr] = s;
      g_phZeit[nr]     = jetzt;
     }
   string name = PhaseName(m);
   if(!g_phOk[nr])
     {
      text = StringConcatenate(name, " ", ATR_TfToString(tf), " nicht messbar");
      return false;
     }
   bool passt = (vgl == PV_MEHR ? g_phWert[nr] > g_phSchwelle[nr]
                                : g_phWert[nr] < g_phSchwelle[nr]);
   text = StringConcatenate(name, " ", ATR_TfToString(tf), " ",
          DoubleToString(g_phWert[nr], 1), (vgl == PV_MEHR ? " noetig >" : " noetig <"),
          DoubleToString(g_phSchwelle[nr], 1));
   return passt;
  }

bool Filt14_Phase(string &grund)
  {
   if(!Filt_Phase_Aktiv) return true;
   ENUM_PHASE_METHODE m[3];
   ENUM_ATR_TF        z[3];
   int                p[3];
   ENUM_PHASE_VGL     v[3];
   double             s[3];
   m[0] = Filt_Phase1_Methode; z[0] = Filt_Phase1_TF; p[0] = Filt_Phase1_Periode;
   v[0] = Filt_Phase1_Vergl;   s[0] = Filt_Phase1_Schwelle;
   m[1] = Filt_Phase2_Methode; z[1] = Filt_Phase2_TF; p[1] = Filt_Phase2_Periode;
   v[1] = Filt_Phase2_Vergl;   s[1] = Filt_Phase2_Schwelle;
   m[2] = Filt_Phase3_Methode; z[2] = Filt_Phase3_TF; p[2] = Filt_Phase3_Periode;
   v[2] = Filt_Phase3_Vergl;   s[2] = Filt_Phase3_Schwelle;

   int    benutzt = 0, gut = 0;
   string schlecht = "", txt = "";
   for(int i = 0; i < 3; i++)
     {
      if(m[i] == PM_KEINE) continue;
      benutzt++;
      if(PhaseTestOk(i, m[i], z[i], p[i], v[i], s[i], txt)) gut++;
      else if(schlecht == "") schlecht = txt;
     }
   if(benutzt == 0) return true;                       // nichts eingestellt
   bool ok = (Filt_Phase_Verknuepf == VK_ODER ? gut > 0 : gut == benutzt);
   if(!ok)
      grund = StringConcatenate("Filter 14 Marktphase sperrt: ", schlecht);
   return ok;
  }

//------------------------------------------------------------------
//  Alle Filter zusammen. Reihenfolge: erst die Zeit, dann die Marktphase,
//  dann 1 bis 9 und 11 bis 13. Der erste, der sperrt, liefert den Grund
//  fuer das Dashboard.
//
//  V.50: Filt_NurStufe1 schaltet alle Filter ab Stufe 2 ab. Gedanke: der
//  erste Einstieg soll so gut wie moeglich sein, das Nachfassen der Leiter
//  soll aber nicht warten muessen, bis die Bedingung wieder da ist - sonst
//  holt die Leiter ihren Verlust unter Umstaenden nie zurueck.
//------------------------------------------------------------------
bool FilterErlaubt(int typ, string &grund)
  {
   grund = "";
   if(Filt_NurStufe1 && g_aktStufe > 1) return true;
   if(!Filt14_Phase(grund))         return false;   // V.50
   if(!Filt10_Zeit(grund))          return false;
   if(!Filt1_Trend(typ, grund))     return false;
   if(!Filt2_Einstieg(typ, grund))  return false;
   if(!Filt3_Abstand(typ, grund))   return false;
   if(!Filt4_Tag(typ, grund))       return false;
   if(!Filt5_Schutz(typ, grund))    return false;
   if(!Filt6_RSI(typ, grund))       return false;
   if(!Filt7_Seite(typ, grund))     return false;
   if(!Filt8_Steigung(typ, grund))  return false;
   if(!Filt9_HILO(typ, grund))      return false;
   if(!Filt11_Folge(typ, grund))    return false;   // V.49
   if(!Filt12_Anteil(typ, grund))   return false;   // V.49
   if(!Filt13_MeanRev(typ, grund))  return false;   // V.49
   return true;
  }

//--- Wieviele Filter sind eingeschaltet? Fuer die Einstellungs-Uebersicht.
int FilterAnzahlAn()
  {
   int n = 0;
   if(Filt_Trend_Aktiv)    n++;
   if(Filt_Einstieg_Aktiv) n++;
   if(Filt_Abst_Aktiv)     n++;
   if(Filt_Tag_Aktiv)      n++;
   if(Filt_Schutz_Aktiv)   n++;
   if(Filt_RSI_Aktiv)      n++;
   if(Filt_MA_Aktiv)       n++;
   if(Filt_Steig_Aktiv)    n++;
   if(Filt_HILO_Aktiv)     n++;
   if(Filt_Zeit_Aktiv)     n++;
   if(Filt_Folge_Aktiv)    n++;
   if(Filt_Anteil_Aktiv)   n++;
   if(Filt_MR_Aktiv)       n++;
   if(Filt_Phase_Aktiv)    n++;                     // V.50
   return n;
  }

//--- Namen der eingeschalteten Filter, fuer die Einstellungs-Uebersicht.
string FilterListe()
  {
   string s = "";
   if(Filt_Zeit_Aktiv)     s = s + " Zeit";
   if(Filt_Trend_Aktiv)    s = s + " 1-Trend";
   if(Filt_Einstieg_Aktiv) s = s + " 2-Einstieg";
   if(Filt_Abst_Aktiv)     s = s + " 3-Abstand";
   if(Filt_Tag_Aktiv)      s = s + " 4-Tagestrend";
   if(Filt_Schutz_Aktiv)   s = s + " 5-Schutz";
   if(Filt_RSI_Aktiv)      s = s + " 6-RSI";
   if(Filt_MA_Aktiv)       s = s + " 7-MA";
   if(Filt_Steig_Aktiv)    s = s + " 8-Steigung";
   if(Filt_HILO_Aktiv)     s = s + " 9-HILO";
   if(Filt_Folge_Aktiv)    s = s + " 11-Folge";
   if(Filt_Anteil_Aktiv)   s = s + " 12-Anteil";
   if(Filt_MR_Aktiv)       s = s + " 13-MeanRev";
   if(Filt_Phase_Aktiv)    s = s + " 14-Phase";
   if(Filt_NurStufe1)      s = s + " (nur Stufe 1)";
   if(s == "") return "alle aus";
   return StringConcatenate(IntegerToString(FilterAnzahlAn()), " an:", s);
  }

//--- Zusatzbedingung einiger Richtungen. Ohne sie wuerde Modus 10 bei
//--- jedem faelligen Takt einsteigen, auch wenn die Kreuzung Stunden
//--- her ist, und Modus 11 auch ohne jeden Ausbruch.
bool AutoSignalOK(string &grund)
  {
   grund = "";

   if(EffRichtung(g_slotAkt) == (int)RI_CROSS && Auto_CrossMaxKerzen > 0)
     {
      int alt = CrossAlter();
      if(alt < 0)
        { grund = "keine EMA/VWAP-Kreuzung gefunden"; return false; }
      if(alt > Auto_CrossMaxKerzen)
        {
         grund = StringConcatenate("Kreuzung ", IntegerToString(alt),
                 " Kerzen her, erlaubt sind ", IntegerToString(Auto_CrossMaxKerzen));
         return false;
        }
     }

   if(EffRichtung(g_slotAkt) == (int)RI_PIVOT)
     {
      int tf = Markt.TF(Auto_Kerzen_TF);
      double h = 0.0, t = 0.0;
      if(!PivotWerte(tf, h, t)) { grund = "Pivot nicht lesbar"; return false; }
      double c = iClose(g_sym, tf, 1);
      if(c <= h && c >= t)
        {
         grund = StringConcatenate("kein Pivot-Ausbruch (", DoubleToString(t, g_digits),
                 " bis ", DoubleToString(h, g_digits), ")");
         return false;
        }
     }
   //--- V.48/V.49/V.50: Richtungsfilter (Abschnitte 5 bis 18) fuer die Seite,
   //--- die die Automatik als naechstes nehmen will. Ab Werk alle aus.
   if(!FilterErlaubt(NaechsteRichtung(), grund)) return false;
   return true;
  }

//--- Welche Seite ist als naechstes dran?
int NaechsteRichtung()
  {
   int gegen = (g_letzteRichtung == OP_BUY ? OP_SELL : OP_BUY);
   int tf    = Markt.TF(Auto_Kerzen_TF);

   switch(EffRichtung(g_slotAkt))
     {
      case RI_LONG:      return OP_BUY;
      case RI_SHORT:     return OP_SELL;
      case RI_WECHSEL:   return gegen;

      //--- Nach einem Gewinn auf derselben Seite bleiben, nach einem
      //--- Verlust die Seite wechseln.
      case RI_NACH_VERL: return (g_letztTicket > 0 && !g_letztGewonnen
                                 ? gegen : g_letzteRichtung);

      //--- Erst nach mehreren Verlusten IN FOLGE wechseln.
      //--- g_verlusteSerie wird von der Leiter ohnehin gefuehrt und bei
      //--- jedem Gewinn auf null gesetzt.
      case RI_NACH_N:
        {
         int n = Auto_WechselNach; if(n < 1) n = 1;
         return (g_verlusteSerie >= n ? gegen : g_letzteRichtung);
        }

      //--- Richtung der letzten GESCHLOSSENEN Kerze. Schluss ueber
      //--- Eroeffnung heisst gruen, also Long.
      case RI_MIT_KERZE:
         return (iClose(g_sym, tf, 1) >= iOpen(g_sym, tf, 1) ? OP_BUY : OP_SELL);

      //--- Dasselbe, nur andersherum - fuer die Rueckkehr zum Mittel.
      case RI_GEGEN_KERZE:
         return (iClose(g_sym, tf, 1) >= iOpen(g_sym, tf, 1) ? OP_SELL : OP_BUY);

      //--- Kurs gegen die EMA. Direkt ueber iMA gerechnet, damit es
      //--- auch stimmt, wenn die Linie gar nicht gezeichnet wird.
      case RI_EMA:
        {
         int etf = Markt.TF(EMA_Zeit);
         int per = EMA_Periode; if(per < 1) per = 1;
         double ema = iMA(g_sym, etf, per, 0, EMA_Methode, EMA_Preis, 0);
         double kurs = MarketInfo(g_sym, MODE_BID);
         if(ema <= 0.0 || kurs <= 0.0) return g_letzteRichtung;
         return (kurs >= ema ? OP_BUY : OP_SELL);
        }

      //--- Kurs gegen den VWAP.
      case RI_VWAP:
        {
         Indi.SorgeFuerWerte();
         double v = Indi.VWAPWert(0);
         double kurs = MarketInfo(g_sym, MODE_BID);
         if(v <= 0.0 || kurs <= 0.0) return g_letzteRichtung;
         return (kurs >= v ? OP_BUY : OP_SELL);
        }

      //--- EMA gegen VWAP. Wie frisch die Kreuzung sein muss, steht in
      //--- Auto_CrossMaxKerzen und wird in AutoSignalOK geprueft.
      case RI_CROSS:
        {
         Indi.SorgeFuerWerte();
         double e = Indi.EMAWert(0);
         double v = Indi.VWAPWert(0);
         if(e <= 0.0 || v <= 0.0) return g_letzteRichtung;
         return (e >= v ? OP_BUY : OP_SELL);
        }

      //--- Ausbruch ueber das letzte Pivot-Hoch oder unter das Tief.
      case RI_PIVOT:
        {
         double h = 0.0, t = 0.0;
         if(!PivotWerte(tf, h, t)) return g_letzteRichtung;
         double c = iClose(g_sym, tf, 1);
         if(c > h) return OP_BUY;
         if(c < t) return OP_SELL;
         return g_letzteRichtung;
        }
     }
   return OP_BUY;
  }

//--- Wieviele Kerzen sind seit der letzten Sperre vergangen?
int KerzenSeither()
  {
   if(g_autoAbKerze == 0) return 9999;
   int tf = Markt.TF(Auto_Kerzen_TF);
   int i  = iBarShift(g_sym, tf, g_autoAbKerze, false);
   return (i < 0 ? 9999 : i);
  }

//--- V.49: Wieviele geschlossene Trades dieser Leiter hatten zuletzt IN FOLGE
//--- denselben Ausgang (gewinn = true: Gewinne, sonst Verluste)? Gezaehlt
//--- rueckwaerts in der Kontohistorie, bis die Serie reisst.
int SerieJetzt(bool gewinn)
  {
   int mg = SlotMagic(g_slotAkt);
   int n = 0;
   for(int i = OrdersHistoryTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY)) continue;
      if(OrderSymbol() != g_sym || OrderMagicNumber() != mg) continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
      double pl = OrderProfit() + OrderSwap() + OrderCommission();
      if((pl >= 0.0) != gewinn) break;
      n++;
      if(n >= 1000) break;
     }
   return n;
  }

//--- V.49: Pause in Kerzen fuer den naechsten Einstieg dieser Leiter.
//--- Eine eigene Zahl der Leiter (LeiterN_WarteKerzen) geht vor. Sonst
//--- nach Gewinn bzw. Verlust die eigene Zahl (-1 = Auto_WarteKerzen),
//--- und nach einer Serie mindestens Auto_SerieKerzen.
int WarteKerzenJetzt()
  {
   int n = EffWarteKerzen(g_slotAkt);
   if(LeiterWarteKerzenRoh(g_slotAkt) > 0 || g_letztTicket <= 0) return n;
   int eigen = (g_letztGewonnen ? Auto_WarteNachGewinn : Auto_WarteNachVerlust);
   if(eigen >= 0) n = eigen;
   if(Auto_SerieN > 0 && Auto_SerieKerzen > n)
     {
      bool pruefe = (Auto_SerieArt == SA_BEIDE
                     || (Auto_SerieArt == SA_GEWINNE  &&  g_letztGewonnen)
                     || (Auto_SerieArt == SA_VERLUSTE && !g_letztGewonnen));
      if(pruefe && SerieJetzt(g_letztGewonnen) >= Auto_SerieN) n = Auto_SerieKerzen;
     }
   return n;
  }

//--- V.46: Wieviele Kerzen dieser Leiter noch fehlen. Die Leiter darf eine
//--- eigene Zahl haben (LeiterN_WarteKerzen), sonst gilt die gemeinsame.
//--- V.49: nach Gewinn/Verlust/Serie eigene Pause (WarteKerzenJetzt).
int KerzenOffenSlot()
  {
   int n = WarteKerzenJetzt();
   if(n <= 0) return 0;
   int fehlt = n - KerzenSeither();
   return (fehlt > 0 ? fehlt : 0);
  }

//--- V.46: Ist der Abstand zum letzten Schluss gross genug? Je nach Modus
//--- zaehlen Kerzen, Pips oder beides. Reine Pruefung, sie aendert nichts.
bool AbstandOk(string &grund)
  {
   grund = "";
   int modus = EffAbstandModus(g_slotAkt);
   if(modus == (int)AB_KERZEN || modus == (int)AB_BEIDE)
     {
      int k = KerzenOffenSlot();
      if(k > 0)
        {
         grund = StringConcatenate("wartet auf Kerze (noch ", IntegerToString(k), ")");
         return false;
        }
     }
   if(modus == (int)AB_PIPS || modus == (int)AB_BEIDE)
     {
      double minP = EffMinPips(g_slotAkt);
      //--- V.49: Einheit Pips oder ATR. Bei ATR ist "pip" die ATR-Strecke.
      bool   inATR = (Auto_MinAbstandEinheit == FE_ATR);
      double pip  = (inATR ? FiltATR(Auto_MinAbstand_ATR_TF, Auto_MinAbstand_ATR_Periode) : Sym.PipSize());
      if(minP > 0.0 && g_letztKurs > 0.0 && pip > 0.0)
        {
         double weg = MathAbs(MarketInfo(g_sym, MODE_BID) - g_letztKurs) / pip;
         if(weg < minP)
           {
            grund = StringConcatenate("noch ", DoubleToString(minP - weg, (inATR ? 2 : 0)),
                    (inATR ? " ATR" : " Pips"), " bis zum Mindestabstand");
            return false;
           }
        }
     }
   return true;
  }

//--- Wieviele Kerzen noch fehlen. 0 = es kann losgehen.
int KerzenOffen()
  {
   int n = Auto_WarteKerzen;
   if(n <= 0) return 0;
   int fehlt = n - KerzenSeither();
   return (fehlt > 0 ? fehlt : 0);
  }

//--- Die Kerzensperre neu setzen. Nach jedem Schluss und beim
//--- Umschalten auf AUTOMATIK, damit nicht mitten in einer laufenden
//--- Kerze sofort die naechste Order steht.
void SetzeKerzenSperre()
  {
   g_autoAbKerze = iTime(g_sym, Markt.TF(Auto_Kerzen_TF), 0);
  }

//--- Der selbsttaetige Einstieg. Haengt an DREI Schaltern: Modus auf
//--- AUTOMATIK, Handel ueber den ON-Knopf an, keine Pause. Ab Werk
//--- steht HandelsModus auf MANUELL, es passiert also nichts von selbst.
void PruefeAutomatik()
  {
   if(HandelsModus != TM_AUTO) return;
   if(g_warteTyp >= 0)         return;   // Vormerkung hat Vorrang
   //--- V.46: Abstand zum letzten Schluss - Kerzen, Pips oder beides.
   string abG = "";
   if(!AbstandOk(abG))
     {
      g_hinweis      = StringConcatenate("Automatik wartet: ", abG);
      g_hinweisFarbe = Farbe_Wert;
      return;
     }

   //--- Richtungssperre dieses Slots. Steht er auf "nur Long" und die
   //--- Automatik wollte Short, passiert hier nichts - ein anderer
   //--- Slot darf das dann uebernehmen.
   if(!SlotDarf(g_slotAkt, NaechsteRichtung()))
     {
      g_hinweis = StringConcatenate("Slot ", IntegerToString(g_slotAkt + 1),
                  " handelt nur ", (SlotRichtung(g_slotAkt) == (int)SR_LONG
                                    ? "Long" : "Short"));
      g_hinweisFarbe = Farbe_Wert;
      return;
     }

   //--- Modi 10 und 11 wollen ein frisches Signal, keinen Dauerzustand.
   string sgrund;
   if(!AutoSignalOK(sgrund))
     {
      g_hinweis      = "Automatik wartet: " + sgrund;
      g_hinweisFarbe = Farbe_Wert;
      return;
     }

   //--- Bei Stop-Orders wird nicht sofort gekauft, sondern ein
   //--- Auftrag hinterlegt. PivotPflege() kuemmert sich um den Rest.
   if(PivotModus())
     {
      if(g_pvWunsch >= 0) return;      // liegt schon etwas
      switch(Pivot_Seite)
        {
         case PS_BEIDE:    g_pvWunsch = 2; break;
         case PS_RICHTUNG: g_pvWunsch = NaechsteRichtung(); break;
         case PS_LONG:     g_pvWunsch = OP_BUY;  break;
         case PS_SHORT:    g_pvWunsch = OP_SELL; break;
        }
      //--- Die Richtungssperre des Slots geht vor. Bei "beide" bleibt
      //--- nur die erlaubte Seite uebrig.
      if(g_pvWunsch == 2)
        {
         if(!SlotDarf(g_slotAkt, OP_BUY))  g_pvWunsch = OP_SELL;
         if(!SlotDarf(g_slotAkt, OP_SELL)) g_pvWunsch = OP_BUY;
        }
      else if(!SlotDarf(g_slotAkt, g_pvWunsch))
        {
         g_pvWunsch = -1;
         return;
        }
      Log.Schreib(StringConcatenate("Automatik: Pivot-Auftrag angefordert (",
                  (g_pvWunsch == 2 ? "beide Seiten"
                                   : (g_pvWunsch == OP_BUY ? "Long" : "Short")), ")"));
      return;
     }

   string grund;
   bool   nurSpread = false;
   if(DarfEinsteigen(grund, nurSpread))
     {
      int typA = NaechsteRichtung();
      //--- V.46: auf Wunsch dieselbe Order-Art wie die Knoepfe M / L / K.
      //--- Ab Werk bleibt es bei der Marktorder.
      if(Auto_OrderArt_Nutzen && g_orderArt == OA_LIMIT)
         LimitAufgeben(typA == OP_BUY);
      else if(Auto_OrderArt_Nutzen && g_orderArt == OA_KERZE)
         KerzeAnfordern(typA, "Automatik");
      else
         EinstiegAnfordern(typA, "Automatik");
      return;
     }
   //--- Nur der Spread im Weg? Dann vormerken statt verwerfen.
   if(Warte_Spread_An && nurSpread)
      EinstiegAnfordern(NaechsteRichtung(), "Automatik");
  }

//==================================================================
//  EINSTIEG UEBER STOP-ORDERS AM PIVOT
//==================================================================
// Der EA schickte bis V.19 ausschliesslich Marktorders. Hier kommt der
// zweite Weg dazu: ein schwebender Auftrag knapp ueber dem letzten
// Pivot-Hoch oder unter dem Tief, der erst beim Ausbruch ausloest.
//
// Die Gueltigkeit verwaltet der EA selbst statt ueber ein Verfallsdatum
// der Order - viele Konten lehnen das ab.
//==================================================================

bool PivotLaeuft() { return (g_pvBuy > 0 || g_pvSell > 0); }

//--- Arbeitet der EA gerade ueber schwebende Auftraege am Pivot?
bool PivotModus()
  {
   int e = EffEinstieg(g_slotAkt);
   return (e == (int)EA_AUSBRUCH || e == (int)EA_ABPRALLER || e == (int)EA_RUECKLAUF);
  }

//--- V.46: Ruecklauf - erst der Bruch, dann eine LIMIT-Order zurueck auf das Pivot.
bool PivotRuecklauf() { return (EffEinstieg(g_slotAkt) == (int)EA_RUECKLAUF); }

//--- Abpraller statt Ausbruch? Dann werden LIMIT-Auftraege gelegt, und
//--- zwar ueber Kreuz: die Kaufseite ans TIEF, die Verkaufsseite ans
//--- HOCH. Beim Ausbruch ist es andersherum.
bool PivotAbpraller() { return (EffEinstieg(g_slotAkt) == (int)EA_ABPRALLER); }

//--- Auftragspreis aus Pivot-Niveau und gewaehlter Lage.
//--- oben = true fuer die Long-Seite (Pivot-Hoch), false fuer Short.
//---
//--- Lage 2 legt den Auftrag NACH AUSSEN: ueber das Hoch, unter das
//--- Tief - der Ausbruch ist dann bestaetigt. Lage 3 legt ihn nach
//--- INNEN, also in die Spanne hinein; er loest frueher aus, dafuer
//--- auch bei einem Anlauf, der das Pivot gar nicht erreicht.
double PivotPreis(double niveau, bool oben)
  {
   if(niveau <= 0.0) return 0.0;
   double a = Pivot_Abstand * Sym.PipSize();
   switch(Pivot_Lage)
     {
      //--- HINTER heisst: in der Richtung, in die das Pivot zeigt -
      //--- beim Hoch nach oben, beim Tief nach unten. VOR heisst
      //--- entgegengesetzt, also in die Spanne hinein.
      case PL_GENAU:  return niveau;
      case PL_HINTER: return (oben ? niveau + a : niveau - a);
      case PL_VOR:    return (oben ? niveau - a : niveau + a);
     }
   return niveau;
  }

//--- V.46: Kurs des Umkehr- bzw. Ruecklauf-Auftrags. Der Abstand kommt
//--- aus Pivot_Umkehr_Pips, die Lage sagt, auf welcher Seite des Pivots.
double PivotUmkehrPreis(double niveau)
  {
   if(niveau <= 0.0) return 0.0;
   double a = Pivot_Umkehr_Pips * Sym.PipSize();
   switch(Pivot_Umkehr_Lage)
     {
      case UKL_AM:    return niveau;
      case UKL_UEBER: return niveau + a;
      case UKL_UNTER: return niveau - a;
     }
   return niveau;
  }

//--- Durchbrueche zaehlen.
//---
//--- Ein Durchbruch zaehlt beim WECHSEL von "darunter" nach "darueber"
//--- (beim Tief umgekehrt). Gemessen wird je nach Einstellung am
//--- Kerzenschluss oder am Docht. Geprueft wird einmal je Kerze - ein
//--- Zaehlen bei jedem Takt wuerde dieselbe Kerze mehrfach werten.
void PivotZaehleDurchbrueche(int tf, double hoch, double tief)
  {
   //--- Neues Niveau? Dann faengt die Zaehlung von vorn an.
   double eps = Sym.PipSize() * 0.5;
   if(MathAbs(hoch - g_dbNiveauH) > eps || MathAbs(tief - g_dbNiveauT) > eps)
     {
      g_dbNiveauH = hoch;
      g_dbNiveauT = tief;
      g_dbHoch = 0; g_dbTief = 0;
      g_dbKerze = 0;
      double k0 = iClose(g_sym, tf, 1);
      g_warOben  = (k0 > hoch);
      g_warUnten = (k0 < tief);
      return;
     }

   datetime jetzt = iTime(g_sym, tf, 0);
   if(jetzt == g_dbKerze) return;       // diese Kerze ist durch
   g_dbKerze = jetzt;

   //--- Die zuletzt ABGESCHLOSSENE Kerze wird bewertet.
   //---
   //--- Docht    - Hoch bzw. Tief reicht. Schnellste Reaktion, zaehlt
   //---            aber jede Spitze mit.
   //--- Schluss  - der Schlusskurs muss jenseits liegen.
   //--- Koerper  - Eroeffnung UND Schluss muessen jenseits liegen, der
   //---            ganze Kerzenkoerper also. Strengste Lesart.
   double oben, unten;
   double o = iOpen (g_sym, tf, 1);
   double c = iClose(g_sym, tf, 1);
   if(Pivot_DB_Messung == DB_DOCHT)
     {
      oben  = iHigh(g_sym, tf, 1);
      unten = iLow (g_sym, tf, 1);
     }
   else if(Pivot_DB_Messung == DB_KOERPER)
     {
      oben  = MathMin(o, c);    // beide jenseits -> der kleinere zaehlt
      unten = MathMax(o, c);
     }
   else
     {
      oben  = c;
      unten = c;
     }

   bool istOben  = (oben  > hoch);
   bool istUnten = (unten < tief);

   //--- Zusatzbedingungen. Eine Kerze, die nur mit der Nasenspitze
   //--- ueber dem Pivot schliesst, ist kein ueberzeugender Durchbruch.
   double pip = Sym.PipSize();
   if(istOben)
     {
      if(Pivot_DB_MinProzent > 0.0 &&
         AnteilJenseits(tf, hoch, true) < Pivot_DB_MinProzent) istOben = false;
      if(Pivot_DB_MinPips > 0.0 && (oben - hoch) < Pivot_DB_MinPips * pip)
         istOben = false;
     }
   if(istUnten)
     {
      if(Pivot_DB_MinProzent > 0.0 &&
         AnteilJenseits(tf, tief, false) < Pivot_DB_MinProzent) istUnten = false;
      if(Pivot_DB_MinPips > 0.0 && (tief - unten) < Pivot_DB_MinPips * pip)
         istUnten = false;
     }

   if(istOben && !g_warOben)   { g_dbHoch++; g_dbLetzteOben = true;  }
   if(istUnten && !g_warUnten) { g_dbTief++; g_dbLetzteOben = false; }
   g_warOben  = istOben;
   g_warUnten = istUnten;
  }

//--- Wieviel Prozent der Kerze liegt JENSEITS des Pivots?
//---
//--- Bezug ist der KOERPER (Eroeffnung bis Schluss); nur in der
//--- Docht-Messart die ganze Spanne von Tief bis Hoch. 100 bedeutet:
//--- die Kerze liegt vollstaendig jenseits - das ist genau die
//--- Messart 3, der Prozentwert verallgemeinert sie also.
double AnteilJenseits(int tf, double niveau, bool oben)
  {
   double o = iOpen (g_sym, tf, 1);
   double c = iClose(g_sym, tf, 1);
   double lo, hi;
   if(Pivot_DB_Messung == DB_DOCHT)
     { lo = iLow(g_sym, tf, 1); hi = iHigh(g_sym, tf, 1); }
   else
     { lo = MathMin(o, c);      hi = MathMax(o, c); }

   double spanne = hi - lo;
   double teil   = (oben ? hi - niveau : niveau - lo);
   if(teil <= 0.0) return 0.0;
   //--- Doji ohne Spanne: dann zaehlt sie ganz oder gar nicht.
   if(spanne <= 0.0) return 100.0;
   if(teil > spanne) teil = spanne;
   return teil / spanne * 100.0;
  }

//--- Darf die Seite schon belegt werden? Bei Pivot_Durchbrueche = 2
//--- muss ein Durchbruch bereits gewesen sein - der naechste loest die
//--- Stop-Order dann aus.
//--- Beim BERUEHREN liegt der Auftrag im Markt und der letzte
//--- Durchbruch loest ihn selbst aus. Er darf also schon liegen, wenn
//--- erst n-1 Durchbrueche gezaehlt sind.
bool DurchbruchReif(bool oben)
  {
   int n = Pivot_Durchbrueche;
   if(n <= 1) return true;
   return ((oben ? g_dbHoch : g_dbTief) >= n - 1);
  }

//--- Nach KERZENSCHLUSS gibt es keinen liegenden Auftrag. Hier muss
//--- der Durchbruch schon GEZAEHLT sein, denn er ist die Bestaetigung.
//---
//--- Der Zaehler laeuft in PivotZaehleDurchbrueche() einmal je Kerze
//--- und bewertet die gerade GESCHLOSSENE. Steht er hier auf dem Ziel,
//--- ist die aktuelle Kerze bereits die naechste - der Einstieg faellt
//--- also genau auf die Kerze nach dem Durchbruch.
bool SchlussReif(bool oben)
  {
   int n = Pivot_Durchbrueche;
   if(n < 1) n = 1;
   return ((oben ? g_dbHoch : g_dbTief) >= n);
  }

//--- Nach einem Einstieg faengt die Zaehlung von vorn an, sonst ginge
//--- nach dem naechsten Zyklus sofort wieder eine Order auf.
void DurchbruchZuruecksetzen()
  {
   g_dbHoch = 0;
   g_dbTief = 0;
  }

void PivotLinie(string name, double preis, color farbe)
  {
   string n = WW_PRE + name;
   if(!Pivot_Linien || preis <= 0.0) { ObjectDelete(0, n); return; }
   if(ObjectFind(0, n) < 0) ObjectCreate(0, n, OBJ_HLINE, 0, 0, 0);
   ObjectSetDouble (0, n, OBJPROP_PRICE,      preis);
   ObjectSetInteger(0, n, OBJPROP_COLOR,      farbe);
   ObjectSetInteger(0, n, OBJPROP_STYLE,      STYLE_DOT);
   ObjectSetInteger(0, n, OBJPROP_WIDTH,      1);
   ObjectSetInteger(0, n, OBJPROP_BACK,       true);
   ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, n, OBJPROP_HIDDEN,     true);
  }

void PivotLinienWeg()
  {
   ObjectDelete(0, WW_PRE + "PVH");
   ObjectDelete(0, WW_PRE + "PVT");
  }

//--- Beide Auftraege wegnehmen.
void PivotAufraeumen(string warum)
  {
   bool was = false;
   if(g_pvBuy  > 0) { if(Handel.LoescheStop(g_pvBuy))  was = true; g_pvBuy  = 0; }
   if(g_pvSell > 0) { if(Handel.LoescheStop(g_pvSell)) was = true; g_pvSell = 0; }
   g_pvWunsch = -1;
   g_pvKerze  = 0;
   PivotLinienWeg();
   if(was) Log.Schreib("Pivot-Auftraege geloescht: " + warum);
  }

//--- Hat einer ausgeloest? Dann faellt der andere weg.
//--- MT4 behaelt beim Ausloesen die Ticketnummer, aus OP_BUYSTOP wird
//--- also OP_BUY unter derselben Nummer. Die Stufe ist damit schon
//--- beim Aufgeben gemerkt und stimmt nach dem Ausloesen weiter.
bool PivotPruefeAusloesung()
  {
   int getroffen = 0;
   if(g_pvBuy > 0 && Handel.IstAusgeloest(g_pvBuy))  getroffen = g_pvBuy;
   if(g_pvSell > 0 && Handel.IstAusgeloest(g_pvSell)) getroffen = g_pvSell;
   if(getroffen == 0) return false;

   Log.Schreib(StringConcatenate("Pivot-Auftrag ausgeloest: T",
               IntegerToString(getroffen), " | Stufe ",
               IntegerToString(g_aktStufe)));
   g_letzteRichtung = (getroffen == g_pvBuy ? OP_BUY : OP_SELL);
   if(g_zyklusStart == 0)
     {
      g_zyklusStart = TimeCurrent();
      //--- Kapital aus dem Kontostand fuer diesen Durchgang einfrieren.
      if(Kapital_Quelle == KQ_KONTO && g_kapLeiter <= 0.0)
         g_kapLeiter = Leiter.KapitalLive();
     }

   //--- Der jeweils andere Auftrag ist damit hinfaellig.
   int anderer = (getroffen == g_pvBuy ? g_pvSell : g_pvBuy);
   if(anderer > 0)
     {
      Handel.LoescheStop(anderer);
      Log.Schreib("Gegenauftrag geloescht (erster Treffer gilt)");
     }
   g_pvBuy = 0; g_pvSell = 0; g_pvWunsch = -1; g_pvKerze = 0;
   DurchbruchZuruecksetzen();
   PivotLinienWeg();
   return true;
  }

//--- Bei jedem Takt: aufgeben, nachziehen, verfallen lassen.
void PivotPflege()
  {
   if(!PivotModus())
     {
      if(PivotLaeuft()) PivotAufraeumen("Einstiegsart steht auf Markt");
      return;
     }

   if(PivotPruefeAusloesung()) return;

   //--- Vom Broker entfernt oder von Hand geloescht?
   if(g_pvBuy  > 0 && !Handel.IstSchwebend(g_pvBuy))  g_pvBuy  = 0;
   if(g_pvSell > 0 && !Handel.IstSchwebend(g_pvSell)) g_pvSell = 0;

   //--- Laeuft bereits eine Leiter-Position, wird nicht nachgelegt.
   if(Handel.LeiterAnzahl() > 0)
     {
      if(PivotLaeuft()) PivotAufraeumen("es laeuft bereits eine Leiter-Position");
      return;
     }

   //--- Spricht etwas gegen einen Einstieg? Der Spread allein nicht -
   //--- bis zum Ausbruch kann er sich laengst beruhigt haben.
   string grund;
   bool   nurSpread = false;
   if(!DarfEinsteigen(grund, nurSpread) && !nurSpread)
     {
      if(PivotLaeuft()) PivotAufraeumen(grund);
      return;
     }

   int tf = Markt.TF(Pivot_TF);
   double h = 0.0, t = 0.0;
   if(!PivotWerteN(tf, Pivot_Kerzen, h, t)) return;
   g_pvHoch = h;
   g_pvTief = t;
   PivotLinie("PVH", h, Pivot_FarbeHoch);
   PivotLinie("PVT", t, Pivot_FarbeTief);
   PivotZaehleDurchbrueche(tf, h, t);

   if(g_pvWunsch < 0)
     {
      if(PivotLaeuft()) PivotAufraeumen("kein Auftrag mehr gewuenscht");
      return;
     }

   //--- Gueltigkeit abgelaufen?
   if(Pivot_GueltigKerzen > 0 && g_pvKerze != 0 && PivotLaeuft())
     {
      int alt = iBarShift(g_sym, tf, g_pvKerze, false);
      if(alt >= Pivot_GueltigKerzen)
        {
         PivotAufraeumen(StringConcatenate("Gueltigkeit von ",
                         IntegerToString(Pivot_GueltigKerzen), " Kerzen abgelaufen"));
         return;
        }
     }

   //--- Lot und Abstaende der laufenden Stufe.
   double betrag = Leiter.Betrag(g_aktStufe);
   double slDist = Markt.SL_Distanz(OP_BUY);
   if(slDist <= 0.0) return;
   string meld = "";
   double slTmp = slDist;
   double lots  = Markt.BerechneLot(betrag, slTmp, meld);
   if(lots <= 0.0) return;
   double tpDist = Markt.TP_Distanz(slTmp);
   //--- AUSBRUCH:  Kaufseite ans HOCH  (BUYSTOP),  Verkaufseite ans TIEF
   //--- ABPRALLER: Kaufseite ans TIEF  (BUYLIMIT), Verkaufseite ans HOCH
   bool abp = PivotAbpraller();
   int  typKauf  = (abp ? OP_BUYLIMIT  : OP_BUYSTOP);
   int  typVerk  = (abp ? OP_SELLLIMIT : OP_SELLSTOP);
   double pKauf  = (abp ? PivotPreis(t, false) : PivotPreis(h, true));
   double pVerk  = (abp ? PivotPreis(h, true)  : PivotPreis(t, false));

   bool willBuy  = (g_pvWunsch == OP_BUY  || g_pvWunsch == 2);
   bool willSell = (g_pvWunsch == OP_SELL || g_pvWunsch == 2);

   //--- Beim Abpraller zaehlt das Pivot, AN DEM der Auftrag liegt -
   //--- also beim Kauf das Tief, beim Verkauf das Hoch.
   bool seiteKauf = !abp;      // welches Pivot gehoert zur Kaufseite?
   bool seiteVerk = abp;

   //--- V.46: RUECKLAUF. Erst muss der Kurs das Pivot brechen, dann legt der
   //--- EA eine LIMIT-Order zurueck auf das Pivot: Bruch nach oben ergibt
   //--- BUYLIMIT am Hoch, Bruch nach unten SELLLIMIT am Tief.
   if(PivotRuecklauf())
     {
      double rp   = Pivot_Rueck_Pips * Sym.PipSize();
      int    gk   = (Pivot_Rueck_Kerzen > 0 ? Pivot_Rueck_Kerzen : Pivot_GueltigKerzen);
      bool   brH  = SchlussReif(true);
      bool   brT  = SchlussReif(false);
      bool   kauf = (willBuy  && brH);
      bool   verk = (willSell && brT);
      double pK   = h + rp;      // BUYLIMIT etwas ueber dem Hoch
      double pV   = t - rp;      // SELLLIMIT etwas unter dem Tief
      double ask  = MarketInfo(g_sym, MODE_ASK);
      double bid  = MarketInfo(g_sym, MODE_BID);
      //--- Eine Limit-Order muss auf der richtigen Seite des Kurses liegen.
      if(kauf && pK >= ask) kauf = false;
      if(verk && pV <= bid) verk = false;

      if(kauf && g_pvBuy <= 0)
        {
         g_pvBuy = Handel.EroeffneStop(OP_BUYLIMIT, lots, pK, slTmp, tpDist, g_aktStufe);
         if(g_pvBuy > 0)
           {
            Maschine.MerkeTicket(g_pvBuy, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvBuy);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate("RUECKLAUF BUYLIMIT T", IntegerToString(g_pvBuy),
                        " bei ", DoubleToString(pK, g_digits), " nach Bruch ueber ",
                        DoubleToString(h, g_digits), " | gueltig ", IntegerToString(gk), " Kerzen"));
           }
        }
      if(verk && g_pvSell <= 0)
        {
         g_pvSell = Handel.EroeffneStop(OP_SELLLIMIT, lots, pV, slTmp, tpDist, g_aktStufe);
         if(g_pvSell > 0)
           {
            Maschine.MerkeTicket(g_pvSell, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvSell);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate("RUECKLAUF SELLLIMIT T", IntegerToString(g_pvSell),
                        " bei ", DoubleToString(pV, g_digits), " nach Bruch unter ",
                        DoubleToString(t, g_digits), " | gueltig ", IntegerToString(gk), " Kerzen"));
           }
        }
      return;
     }

   //--- V.46: UMKEHR. Nach dem Bruch wird die GEGENRICHTUNG gehandelt.
   //--- Bruch ueber das Hoch ergibt Short, Bruch unter das Tief Long.
   int umk = EffUmkehr(g_slotAkt);
   if(!abp && umk != (int)UMK_AUS)
     {
      bool brHo = SchlussReif(true);
      bool brTi = SchlussReif(false);
      bool wShort = (willSell && brHo);
      bool wLong  = (willBuy  && brTi);
      double pipU = Sym.PipSize();
      double puff = Pivot_Umkehr_Pips * pipU;
      double bidU = MarketInfo(g_sym, MODE_BID);
      double askU = MarketInfo(g_sym, MODE_ASK);

      if(umk == (int)UMK_MARKT)
        {
         if(wShort && bidU >= h + puff)
           {
            DurchbruchZuruecksetzen();
            g_pvWunsch = -1;
            Log.Schreib(StringConcatenate("PIVOT-UMKEHR: Kurs ", DoubleToString(bidU, g_digits),
                        " liegt ", DoubleToString(Pivot_Umkehr_Pips, 0),
                        " Pips ueber dem Hoch ", DoubleToString(h, g_digits), " - SELL zum Markt"));
            EinstiegAnfordern(OP_SELL, "Pivot-Umkehr");
           }
         else if(wLong && askU <= t - puff)
           {
            DurchbruchZuruecksetzen();
            g_pvWunsch = -1;
            Log.Schreib(StringConcatenate("PIVOT-UMKEHR: Kurs ", DoubleToString(askU, g_digits),
                        " liegt ", DoubleToString(Pivot_Umkehr_Pips, 0),
                        " Pips unter dem Tief ", DoubleToString(t, g_digits), " - BUY zum Markt"));
            EinstiegAnfordern(OP_BUY, "Pivot-Umkehr");
           }
         return;
        }

      //--- Limit oder Stop in Gegenrichtung.
      int    typS = (umk == (int)UMK_LIMIT ? OP_SELLLIMIT : OP_SELLSTOP);
      int    typL = (umk == (int)UMK_LIMIT ? OP_BUYLIMIT  : OP_BUYSTOP);
      double pS   = PivotUmkehrPreis(h);
      double pL   = PivotUmkehrPreis(t);
      //--- Jede Auftragsart hat ihre Seite: LIMIT zum Verkaufen ueber dem
      //--- Kurs, STOP zum Verkaufen darunter. Passt es nicht, wird gewartet.
      if(wShort)
        {
         if(umk == (int)UMK_LIMIT && pS <= bidU) wShort = false;
         if(umk == (int)UMK_STOP  && pS >= bidU) wShort = false;
        }
      if(wLong)
        {
         if(umk == (int)UMK_LIMIT && pL >= askU) wLong = false;
         if(umk == (int)UMK_STOP  && pL <= askU) wLong = false;
        }

      if(wShort && g_pvSell <= 0)
        {
         g_pvSell = Handel.EroeffneStop(typS, lots, pS, slTmp, tpDist, g_aktStufe);
         if(g_pvSell > 0)
           {
            Maschine.MerkeTicket(g_pvSell, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvSell);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate("PIVOT-UMKEHR ",
                        (umk == (int)UMK_LIMIT ? "SELLLIMIT T" : "SELLSTOP T"),
                        IntegerToString(g_pvSell), " bei ", DoubleToString(pS, g_digits),
                        " nach Bruch ueber ", DoubleToString(h, g_digits)));
           }
        }
      if(wLong && g_pvBuy <= 0)
        {
         g_pvBuy = Handel.EroeffneStop(typL, lots, pL, slTmp, tpDist, g_aktStufe);
         if(g_pvBuy > 0)
           {
            Maschine.MerkeTicket(g_pvBuy, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvBuy);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate("PIVOT-UMKEHR ",
                        (umk == (int)UMK_LIMIT ? "BUYLIMIT T" : "BUYSTOP T"),
                        IntegerToString(g_pvBuy), " bei ", DoubleToString(pL, g_digits),
                        " nach Bruch unter ", DoubleToString(t, g_digits)));
           }
        }
      return;
     }

   //--- WEG 2: nach Kerzenschluss. Dann liegt gar kein Auftrag im
   //--- Markt - der EA wartet, bis eine Kerze jenseits geschlossen hat,
   //--- und kauft dann zur naechsten Kerze zum Marktpreis.
   if(EffAusloesung(g_slotAkt) == (int)PA_SCHLUSS)
     {
      if(PivotLaeuft()) PivotAufraeumen("Ausloesung steht auf Kerzenschluss");

      //--- Sind BEIDE Seiten bestaetigt, gilt die ZULETZT
      //--- durchbrochene. Ohne das gewaenne willkuerlich die
      //--- Verkaufsseite, nur weil sie hier unten steht.
      bool kaufReif = (willBuy  && SchlussReif(seiteKauf));
      bool verkReif = (willSell && SchlussReif(seiteVerk));
      int  typ = -1;
      if(kaufReif && verkReif)
         typ = ((g_dbLetzteOben == seiteKauf) ? OP_BUY : OP_SELL);
      else if(kaufReif) typ = OP_BUY;
      else if(verkReif) typ = OP_SELL;
      if(typ < 0) return;

      Log.Schreib(StringConcatenate("Pivot bestaetigt durch Kerzenschluss - ",
                  "Einstieg ", (typ == OP_BUY ? "BUY" : "SELL"),
                  " | Hoch ", DoubleToString(h, g_digits),
                  " | Tief ", DoubleToString(t, g_digits),
                  " | Durchbrueche ", IntegerToString(g_dbHoch), "/",
                  IntegerToString(g_dbTief)));
      DurchbruchZuruecksetzen();
      g_pvWunsch = -1;
      EinstiegAnfordern(typ, "Pivot-Kerzenschluss");
      return;
     }

   //--- WEG 1: beim Beruehren. Wartet die Seite noch auf einen
   //--- Durchbruch, wird sie noch nicht belegt - der ZAEHLENDE
   //--- Durchbruch waere sonst schon der, der die Order ausloest.
   if(willBuy  && !DurchbruchReif(seiteKauf)) willBuy  = false;
   if(willSell && !DurchbruchReif(seiteVerk)) willSell = false;

   if(willBuy)
     {
      if(g_pvBuy <= 0)
        {
         g_pvBuy = Handel.EroeffneStop(typKauf, lots, pKauf, slTmp, tpDist, g_aktStufe);
         if(g_pvBuy > 0)
           {
            Maschine.MerkeTicket(g_pvBuy, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvBuy);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate((abp ? "BUYLIMIT T" : "BUYSTOP T"),
                        IntegerToString(g_pvBuy),
                        " bei ", DoubleToString(pKauf, g_digits),
                        " (Pivot ", DoubleToString((abp ? t : h), g_digits),
                        ", Lage ", IntegerToString((int)Pivot_Lage), ")",
                        " | Stufe ", IntegerToString(g_aktStufe),
                        " | Lots ", DoubleToString(lots, 2)));
           }
        }
      else if(Pivot_Nachziehen)
      {
         Handel.ZieheStopNach(g_pvBuy, pKauf, slTmp, tpDist);
         SchutzMerke(g_pvBuy);
      }
     }
   else if(g_pvBuy > 0) { Handel.LoescheStop(g_pvBuy); g_pvBuy = 0; }

   if(willSell)
     {
      if(g_pvSell <= 0)
        {
         g_pvSell = Handel.EroeffneStop(typVerk, lots, pVerk, slTmp, tpDist, g_aktStufe);
         if(g_pvSell > 0)
           {
            Maschine.MerkeTicket(g_pvSell, g_aktStufe, betrag, lots);
            SchutzMerke(g_pvSell);
            if(g_pvKerze == 0) g_pvKerze = iTime(g_sym, tf, 0);
            Log.Schreib(StringConcatenate((abp ? "SELLLIMIT T" : "SELLSTOP T"),
                        IntegerToString(g_pvSell),
                        " bei ", DoubleToString(pVerk, g_digits),
                        " (Pivot ", DoubleToString((abp ? h : t), g_digits),
                        ", Lage ", IntegerToString((int)Pivot_Lage), ")",
                        " | Stufe ", IntegerToString(g_aktStufe),
                        " | Lots ", DoubleToString(lots, 2)));
           }
        }
      else if(Pivot_Nachziehen)
      {
         Handel.ZieheStopNach(g_pvSell, pVerk, slTmp, tpDist);
         SchutzMerke(g_pvSell);
      }
     }
   else if(g_pvSell > 0) { Handel.LoescheStop(g_pvSell); g_pvSell = 0; }
  }

//==================================================================
//  SPREAD DES TAGES - wie TrackSpreads im Manager V.241 (V.42)
//  Kleinster, groesster und Durchschnitt aller Messungen seit Tages-
//  beginn (Serverzeit). Liegt in GlobalVariables und ueberlebt so einen
//  Neustart; im Tester mit eigenem Vorsatz (WW_GVPre).
//==================================================================
int      g_sptMin     = 0;
int      g_sptMax     = 0;
double   g_sptSumme   = 0.0;
double   g_sptAnz     = 0.0;
datetime g_sptTag     = 0;
bool     g_sptGeladen = false;

//--- V.46: Hoehe des OsMA-Feldes, seine Lage und der Zieh-Zustand. Die
//--- Lage braucht OnChartEvent, um einen Klick INS Feld zu erkennen.
int      g_ospHoehe   = 0;     // 0 = OSP_Height aus den Eingaben
int      g_ospLeft    = 0;
int      g_ospTop     = 0;
int      g_ospW       = 0;
int      g_ospH       = 0;
bool     g_ospZieht   = false;
int      g_ospZiehY   = 0;
int      g_ospZiehH   = 0;
datetime g_vornSperre = 0;     // solange bleibt das Dashboard hinten

int OSP_HoeheJetzt()
  {
   int h = (g_ospHoehe > 0 ? g_ospHoehe : OSP_Height);
   if(h < 40) h = 40;
   return h;
  }

string SptKey(string feld) { return WW_GVPre() + "SPT_" + g_sym + "_" + feld; }

void SpreadTagPflegen()
  {
   if(!g_sptGeladen)
     {
      g_sptGeladen = true;
      if(GlobalVariableCheck(SptKey("TAG")))
        {
         g_sptTag   = (datetime)(long)GlobalVariableGet(SptKey("TAG"));
         g_sptMin   = (int)GlobalVariableGet(SptKey("MIN"));
         g_sptMax   = (int)GlobalVariableGet(SptKey("MAX"));
         g_sptSumme = GlobalVariableGet(SptKey("SUM"));
         g_sptAnz   = GlobalVariableGet(SptKey("ANZ"));
        }
     }
   datetime tag = StringToTime(TimeToString(TimeCurrent(), TIME_DATE));
   if(tag != g_sptTag)
     {
      g_sptTag   = tag;
      g_sptMin   = 0;
      g_sptMax   = 0;
      g_sptSumme = 0.0;
      g_sptAnz   = 0.0;
     }
   int sp = Sym.Spread();
   if(sp <= 0) return;
   if(g_sptAnz <= 0.0 || sp < g_sptMin) g_sptMin = sp;
   if(sp > g_sptMax) g_sptMax = sp;
   g_sptSumme += sp;
   g_sptAnz   += 1.0;
   GlobalVariableSet(SptKey("TAG"), (double)g_sptTag);
   GlobalVariableSet(SptKey("MIN"), (double)g_sptMin);
   GlobalVariableSet(SptKey("MAX"), (double)g_sptMax);
   GlobalVariableSet(SptKey("SUM"), g_sptSumme);
   GlobalVariableSet(SptKey("ANZ"), g_sptAnz);
  }

//--- min=1200-P / max=3100-P / avg=1850-P
string TxtSpreadTag()
  {
   if(g_sptAnz <= 0.0) return "-";
   string e = (Zeige_Einheit ? Einheit_Pips : "");
   return StringConcatenate("min=", IntegerToString(g_sptMin), e,
          " / max=", IntegerToString(g_sptMax), e,
          " / avg=", IntegerToString((int)MathRound(g_sptSumme / g_sptAnz)), e);
  }

//==================================================================
//  UHRZEIT GEGEN PC-UHR - 1:1 wie im Manager V.241 (ClockDiffText)
//==================================================================
string UhrVersatzText()
  {
   if(!ClockDiff_Show) return "";
   int dm = (int)MathRound((double)(TimeCurrent() - TimeLocal()) / 60.0);
   int am = (int)MathAbs(dm);
   if(ClockDiff_HideWhenZero && am == 0) return "";
   int minv = ClockDiff_MinMinutes;
   if(minv < 0) minv = 0;
   if(am < minv) return "";
   string d = (dm < 0 ? "-" : "+") + IntegerToString(am / 60) + ClockDiff_HourChar;
   if(am % 60 != 0) d = d + StringFormat("%02d", am % 60);
   return ClockDiff_Open + ClockDiff_Label + d + ClockDiff_Close;
  }

//==================================================================
//  PROFIT AUS DER BROKER-HISTORIE - wie im Manager V.241
//==================================================================
//--- Liest die Order-History: nur geschlossene BUY/SELL auf diesem Symbol
//--- mit den Magics der AKTIVEN Leitern. Summe aus Profit, Swap und
//--- Kommission, eingeteilt nach der Schlusszeit. Ueberlebt Neustart und
//--- RESET und zaehlt genau das, was der Broker gebucht hat.
//--- ACHTUNG: MT4 liefert nur, was im Reiter "Kontoverlauf" geladen ist -
//--- dort am besten "Gesamter Verlauf" einstellen.
double   g_histHeute   = 0.0;
double   g_histGestern = 0.0;
double   g_histWoche   = 0.0;
double   g_histMonat   = 0.0;
datetime g_histZeit    = 0;
int      g_histAnzAlt  = -1;

void HistorieRechnen()
  {
   int anzH = OrdersHistoryTotal();
   //--- Neu rechnen, sobald etwas geschlossen wurde, sonst hoechstens
   //--- einmal je Minute - bei langer Historie kostet die Schleife.
   if(anzH == g_histAnzAlt && TimeCurrent() - g_histZeit < 60) return;
   g_histAnzAlt = anzH;
   g_histZeit   = TimeCurrent();

   datetime jetzt   = TimeCurrent();
   datetime heute   = StringToTime(TimeToString(jetzt, TIME_DATE));
   datetime gestern = heute - 86400;
   int wt = TimeDayOfWeek(jetzt);
   if(wt == 0) wt = 7;
   datetime woche = heute - (wt - 1) * 86400;
   datetime monat = StringToTime(StringFormat("%04d.%02d.01", TimeYear(jetzt), TimeMonth(jetzt)));
   int m0 = Magic;
   int m1 = Magic + SlotsAktiv() - 1;

   g_histHeute = 0.0; g_histGestern = 0.0; g_histWoche = 0.0; g_histMonat = 0.0;
   for(int i = anzH - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY)) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;
      if(OrderSymbol() != g_sym) continue;
      int mg = OrderMagicNumber();
      if(mg < m0 || mg > m1) continue;
      datetime zu = OrderCloseTime();
      double   pl = OrderProfit() + OrderSwap() + OrderCommission();
      if(zu >= heute)        g_histHeute   += pl;
      else if(zu >= gestern) g_histGestern += pl;
      if(zu >= woche)        g_histWoche   += pl;
      if(zu >= monat)        g_histMonat   += pl;
     }
  }

//==================================================================
//  MODUL: DASHBOARD
//  Layout nach dem Vorbild -SL+TP-Manager-EA-V.241-:
//  links oben, schwarz, 470 x 685 Bildpunkte ab 20/20.
//  Jede Auswahl steht MIT IHRER NUMMER im Panel, damit ohne Blick
//  in die Einstellungen ablesbar ist, was gerade gilt.
//==================================================================
class CDashboard
  {
private:
   int m_stufenZeilen;   // wieviele Knopfreihen die Leiter braucht
   //--- Von Zeichne() gemessen. Die Vorgaben passen zum Stand bei
   //--- Auslieferung und gelten nur fuer den allerersten Durchlauf.
   int m_zStufen;        // Textzeilen oberhalb des Knopfblocks
   int m_zAktion;        // Zeile, in der die Aktionsknoepfe beginnen
   //--- Gilt fuer die gerade gezeichneten Zeilen. Trennlinien setzen
   //--- ihn vorher auf true, sie bleiben ja immer stehen.
   bool m_sichtbar;
   //--- V.34: gemessene Zeichenbreite und die bewegliche zweite Spalte.
   double m_zb;          // Pixel je Zeichen der Panelschrift, 0 = noch nicht gemessen
   int    m_spalte2;     // Beginn der zweiten Spalte ab X(), 0 = noch nicht bestimmt
   int    m_maxRechts;   // V.42: rechtes Ende der breitesten Zeile, fuer Dashboard_BreiteAuto
   int    m_kopfBreite;  // V.43: Breite der Kopfleiste, damit sie nicht in den Titel laeuft
   int    m_sepZ[64];    // V.52: Zeilen mit Ueberschrift-Kasten, fuer die Luft darueber/darunter
   int    m_sepAnz;
   int    m_maxEnde1;    // rechtes Ende des breitesten sichtbaren Wertes links
   int    m_tiefe;       // Schutz gegen endloses Neuzeichnen
   int    m_wertX;       // V.35: gemessener Abstand Beschriftung -> Wert, Spalte 1
   int    m_wert2;       // V.35: dasselbe in Spalte 2
   int    m_maxLab1;     // breiteste sichtbare Beschriftung links im laufenden Durchlauf
   int    m_maxLab2;     // breiteste sichtbare Beschriftung rechts
   //--- V.45: ALL LADDERS hat bis zu vier Spalten. Wie Spalte 2 wachsen
   //--- auch diese beiden nur waehrend des Laufs und schrumpfen erst beim
   //--- Neuaufbau in Baue().
   int    m_alS3;        // Beginn der dritten Spalte ab X()
   int    m_alS4;        // Beginn der vierten Spalte ab X()
   int    m_alW2;        // breitester Wert in Spalte 2 dieser Zeilen
   int    m_alW3;        // breitester Wert in Spalte 3 dieser Zeilen
   int    m_leiterPro;   // V.36: Leiter-Knoepfe je Reihe, einmal je Zeichnen gemessen

   int X()  { return Dashboard_X; }
   int LH() { return (Dashboard_Zeile > 0 ? Dashboard_Zeile : 15); }

   //--- Innenrand. Er bestimmt zugleich die Knopfbreite, damit die
   //--- Reihe wirklich mittig sitzt: bei 470 Breite, 5 Spalten und
   //--- 4 Luecke bleiben genau 88 px je Knopf und 7 px links wie rechts.
   int RandI()      { int r = Dashboard_Rand; if(r < 0) r = 0; if(r > 60) r = 60; return r; }
   int PanelLinks() { return Dashboard_X - RandI(); }
   int PanelOben()  { return Dashboard_Y - 4; }

   //--- Y einer Textzeile. Alles UNTERHALB des Knopfblocks rutscht um
   //--- Versatz() nach oben. Grund: der Block wird in Pixeln gesetzt,
   //--- die Textzeilen liegen aber auf einem 13-px-Raster. Ohne diese
   //--- Korrektur landete der ganze Ueberschuss unten - in V.11 waren
   //--- das oben 0 und unten bis zu 19 px.
   int Y(int zeile)
     {
      int y = Dashboard_Y + zeile * LH();
      if(zeile >= ZeileNachStufen()) y -= Versatz();
      //--- V.52: Im Kasten-Stil braucht der Kopf (Titel + Knopfreihen) mehr
      //--- als die zwei Rasterzeilen, und jeder Ueberschrift-Kasten bekommt
      //--- Luft darueber und darunter.
      if(Dashboard_Kaesten)
        {
         if(zeile >= 1) y += KopfZusatz();
         int l = Kasten_Luft; if(l < 0) l = 0;
         int nS = m_sepAnz; if(nS < 0) nS = 0; if(nS > 64) nS = 64;
         for(int i = 0; i < nS; i++)
           {
            if(m_sepZ[i] < zeile)       y += 2 * l;
            else if(m_sepZ[i] == zeile) y += l;
           }
        }
      return y;
     }
   //--- V.52: Hoehen im Kopf des Kasten-Stils.
   int TitelKastenH() { return TextHG(WW_TITEL, TitelGroesse()) + 4; }
   int KopfReihenH()
     {
      if(!Kopf_Zeigen) return 0;
      int r = Kopf_Reihen; if(r < 1) r = 1; if(r > 3) r = 3;
      int bh = Kopf_KnopfH; if(bh < 10) bh = 10;
      return r * (bh + 2);
     }
   int KopfAbst() { int a = Kasten_KopfAbstand; if(a < 0) a = 0; return a; }
   //--- Oberkante der Knopfreihe im Kasten-Stil.
   int KopfY() { int r = Kopf_RandOben; if(r < 0) r = 0; return PanelOben() + r + TitelKastenH() + KopfAbst(); }
   //--- Wieviel tiefer als im Raster die Zeile 1 beginnen muss.
   int KopfZusatz()
     {
      int noetig = KopfY() + KopfReihenH() + KopfAbst() - Dashboard_Y;
      int z = noetig - 2 * LH();
      return (z > 0 ? z : 0);
     }

   //--- Ein Textfeld anlegen oder auffrischen.
   void Lab(string name, int x, int y, string text, color farbe, int groesse = 0)
     {
      string n = WW_PRE + name;
      //--- Liegt unter dem Namen ein Objekt ANDERER Art, wird es ersetzt.
      //--- In V.32/V.33 hiessen die Panelzeile "-Order-Art:" (ORD + L) und
      //--- der Knopf L beide ORDL - sie stritten sich um EIN Objekt: die
      //--- Beschriftung fehlte, und der Knopf war nur ein Text.
      if(ObjectFind(0, n) >= 0 && ObjectGetInteger(0, n, OBJPROP_TYPE) != OBJ_LABEL)
         ObjectDelete(0, n);
      if(ObjectFind(0, n) < 0)
        {
         ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, n, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
         ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, n, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, n, OBJPROP_BACK,       false);
        }
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, n, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, n, OBJPROP_COLOR,     farbe);
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE,  (groesse > 0 ? groesse : Dashboard_Groesse));
      ObjectSetString (0, n, OBJPROP_FONT,      Dashboard_Schrift);
      ObjectSetString (0, n, OBJPROP_TEXT,      text);
      //--- Zugeklappt heisst NICHT geloescht: MT4 blendet ueber
      //--- OBJPROP_TIMEFRAMES aus. Das spart hunderte Objekte bei
      //--- jedem Auf- und Zuklappen.
      ObjectSetInteger(0, n, OBJPROP_TIMEFRAMES,
                       (m_sichtbar ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS));
     }

   //--- Einzeleinstellung oder gemeinsame Vorgabe? 0 bzw. clrNONE
   //--- heisst "nimm die Vorgabe". So muss nur ausgefuellt werden,
   //--- was wirklich anders sein soll.
   int   Wahl(int eigen, int vorgabe)     { return (eigen > 0 ? eigen : vorgabe); }
   color WahlF(color eigen, color vorgabe) { return (!FarbeLeer(eigen) ? eigen : vorgabe); }

   //--- Ein Knopf.
   void Btn(string name, int x, int y, int b, int h, string text,
            color hg, color schrift, color rahmen = clrNONE, int groesse = 0)
     {
      string n = WW_PRE + name;
      if(ObjectFind(0, n) >= 0 && ObjectGetInteger(0, n, OBJPROP_TYPE) != OBJ_BUTTON)
         ObjectDelete(0, n);
      if(ObjectFind(0, n) < 0)
        {
         ObjectCreate(0, n, OBJ_BUTTON, 0, 0, 0);
         ObjectSetInteger(0, n, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
         ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, n, OBJPROP_HIDDEN,     true);
        }
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE,   x);
      ObjectSetInteger(0, n, OBJPROP_YDISTANCE,   y);
      ObjectSetInteger(0, n, OBJPROP_XSIZE,       b);
      ObjectSetInteger(0, n, OBJPROP_YSIZE,       h);
      ObjectSetInteger(0, n, OBJPROP_BGCOLOR,     hg);
      ObjectSetInteger(0, n, OBJPROP_COLOR,       schrift);
      ObjectSetInteger(0, n, OBJPROP_BORDER_COLOR, WahlF(rahmen, Farbe_KnopfRahmen));
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE,    (groesse > 0 ? groesse : Dashboard_Groesse));
      ObjectSetInteger(0, n, OBJPROP_STATE,       false);
      ObjectSetString (0, n, OBJPROP_FONT,        Dashboard_Schrift);
      ObjectSetString (0, n, OBJPROP_TEXT,        text);
      ObjectSetInteger(0, n, OBJPROP_TIMEFRAMES,
                       (m_sichtbar ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS));
     }

   //--- Trennlinie aus Strichen, wie im Manager.
   //--- Trennlinie. Mit block >= 0 bekommt sie rechts einen Schalter,
   //--- der den Block darunter zuklappt.
   //---
   //--- Die Linie selbst ist ein OBJ_LABEL und in MT4 nicht anklickbar -
   //--- darum der eigene Knopf daneben statt einer klickbaren Linie.
   void Sep(string name, int zeile, string text = "", int block = -1)
     {
      bool merk = m_sichtbar;
      m_sichtbar = true;          // Trennlinien bleiben immer stehen

      //--- Rechtes Ende: vor dem Schalter mit 4 px Luft, ohne Schalter am
      //--- Innenrand. Links beginnt die Linie am Innenrand - beide Enden
      //--- stehen damit gleich weit vom Panelrand weg.
      //--- Bis V.33 wurde die Zahl der Striche mit 7 px je Zeichen gerechnet.
      //--- Die Schrift ist schmaler, darum endeten die Linien zu frueh. Jetzt
      //--- wird die Breite gemessen.
      int rechts = X() + PanelBreite() - 2 * RandI();
      if(block >= 0)
        {
         int bwS = Block_KnopfB;
         if(bwS < 10) bwS = 10;
         //--- V.35: zum Schalter derselbe Abstand wie links zum Panelrand.
         rechts -= bwS + RandI();
        }
      //--- Feinabgleich von Hand, in Pixeln.
      rechts += Dashboard_LinieEndeKorr;
      double zb = ZeichenBreite();
      int y = Y(zeile);

      if(text == "")
        {
         ObjectDelete(0, WW_PRE + name);
         ObjectDelete(0, WW_PRE + name + "T");
         ObjectDelete(0, WW_PRE + name + "R");
         ObjectDelete(0, WW_PRE + name + "K");
         StrichStrecke(name + "R", X(), rechts, y);
        }
      else if(Dashboard_Kaesten)
        {
         //--- V.52: Zeile merken - Y() gibt ihr Luft darueber und darunter.
         //--- Y(zeile) dieser Zeile enthaelt die Luft darueber schon, weil
         //--- sie vor dem Zeichnen eingetragen wird.
         bool neu = true;
         for(int sq = 0; sq < m_sepAnz; sq++) if(m_sepZ[sq] == zeile) neu = false;
         if(neu && m_sepAnz < 64) { m_sepZ[m_sepAnz] = zeile; m_sepAnz++; y = Y(zeile); }
         //--- V.51: Ueberschrift mittig im Kasten, links und rechts davon
         //--- die Striche - wie im ORB-Manager.
         int gK  = UeberschriftGroesse();
         int pol = Kasten_Polster; if(pol < 0) pol = 0;
         int tb  = (int)MathCeil(TextPxG(text, gK));
         int th  = TextHG(text, gK);
         int kb  = tb + 2 * pol + 2;
         int kh  = th + 1;
         int kx  = PanelMitte() - kb / 2;
         int yM  = y + TextHG("-", Dashboard_Groesse) / 2;   // Mitte der Strichzeile
         int ky  = yM - kh / 2;
         ObjectDelete(0, WW_PRE + name);                    // "---- " aus dem Linien-Stil
         Kasten(name + "K", name + "T", kx, ky, kb, kh);
         Lab(name + "T", kx + pol + 1, ky, text, Farbe_KastenText, gK);
         StrichStrecke(name + "L", X(), kx - 3, y);
         StrichStrecke(name + "R", kx + kb + 3, rechts, y);
        }
      else
        {
         ObjectDelete(0, WW_PRE + name + "K");
         for(int kL = 0; kL < 4; kL++) ObjectDelete(0, WW_PRE + name + "L" + IntegerToString(kL));
         //--- Drei Stuecke, damit die Ueberschrift ihre eigene Farbe hat:
         //--- "---- " in Farbe_Trenner, "SETTINGS" in Farbe_Ueberschrift,
         //--- dann die Striche bis zum Schalter wieder in Farbe_Trenner.
         Lab(name, X(), y, "---- ", Farbe_Trenner);
         int xT = X() + (int)MathRound(5.0 * zb);
         //--- V.41: eigene Schriftgroesse. Groesser als die Panelschrift
         //--- rueckt die Ueberschrift etwas hoeher, damit sie mittig auf
         //--- den Strichen sitzt.
         int gU = UeberschriftGroesse();
         int yT = y - (int)MathRound((gU - Dashboard_Groesse) * 0.67);
         Lab(name + "T", xT, yT, text, Farbe_Ueberschrift, gU);
         int xR = xT + (int)MathRound(TextPxG(text, gU) + zb);
         ObjectDelete(0, WW_PRE + name + "R");      // Einzel-Label bis V.37
         StrichStrecke(name + "R", xR, rechts, y);
        }

      if(block >= 0) Schalter(block, zeile);
      m_sichtbar = merk;
     }

   //--- Schalter eines Blocks rechts in einer Zeile. Steht normalerweise
   //--- an der Trennlinie; der von Block 0 sitzt in der Date/Time-Zeile.
   void Schalter(int block, int zeile)
     {
      if(block < 0 || block >= WW_BLOECKE) return;
      bool merk = m_sichtbar;
      m_sichtbar = true;
      int bw = Block_KnopfB; if(bw < 10) bw = 10;
      int bh = Block_KnopfH; if(bh < 8)  bh = 8;
      bool zu = g_zuBlock[block];
      //--- Knopf-Bereiche heben sich BLAU ab: dort liegen BUY, SELL und die
      //--- Stufen, nicht nur Text. Bis V.40 nur zugeklappt, seit V.41 immer.
      bool knopfBereich = (block == 6 || block == 9);
      color hg = C'45,45,45';
      color tf = clrWhite;
      if(knopfBereich)
        {
         hg = Farbe_BlockKnopfZu;
         //--- CONTROLS und der EA pausiert: rot, auf- wie zugeklappt.
         if(block == 9 && g_pause) hg = Farbe_Sell;
        }
      else if(zu)
        {
         hg = Farbe_Warnung;
         tf = clrBlack;
        }
      int sx = X() + PanelBreite() - 2 * RandI() - bw;
      //--- V.44: Bei mehreren Knopfreihen liegt die Kopfleiste ueber den
      //--- ersten Zeilen. Der Schalter des Kopfblocks rueckt davor.
      if(block == 0 && Kopf_Zeigen && Kopf_Reihen > 1 && m_kopfBreite > 0 && !Dashboard_Kaesten)
         sx -= m_kopfBreite + 6;
      Btn("Z" + IntegerToString(block), sx,
          Y(zeile) - 1, bw, bh, (zu ? "+" : "-"), hg, tf);
      m_sichtbar = merk;
     }

   //--- V.45: eine Zeile mit bis zu VIER Wertepaaren, nur fuer ALL LADDERS.
   //--- Spalte 1 und 2 sitzen wie ueberall, Spalte 3 und 4 werden gemessen
   //--- und mit derselben Luecke gesetzt wie Spalte 2.
   void LeiterZeile4(string n1, string lab1, string wert1, color f1,
                     string wert2, color f2, string wert3, color f3,
                     string wert4, color f4, int zeile)
     {
      int sp = AllLeitern_Spalten;
      if(sp < 2) sp = 2;
      if(sp > 4) sp = 4;
      int y  = Y(zeile);
      int wx = WertX1();
      int s2 = Spalte2();
      int w2 = WertX2();
      Lab(n1 + "L", X(),      y, lab1,  Farbe_Label);
      Lab(n1 + "V", X() + wx, y, wert1, f1);
      Lab(n1 + "2L", X() + s2,      y, Text_AL_Schwebend, Farbe_Label);
      Lab(n1 + "2V", X() + s2 + w2, y, wert2, f2);
      if(m_sichtbar || Spalte2Alle())
        {
         int e1 = wx + (int)MathCeil(TextPx(wert1));
         if(e1 > m_maxEnde1)  m_maxEnde1  = e1;
         if(e1 > m_maxRechts) m_maxRechts = e1;
         int b2 = (int)MathCeil(TextPx(wert2));
         if(b2 > m_alW2) m_alW2 = b2;
         int e2 = s2 + w2 + b2;
         if(e2 > m_maxRechts) m_maxRechts = e2;
        }

      //--- Dritte Spalte: der Durchgang.
      if(sp >= 3)
        {
         int s3 = (m_alS3 > 0 ? m_alS3 : s2 + w2 + 90);
         Lab(n1 + "3L", X() + s3,      y, Text_AL_Durchgang, Farbe_Label);
         Lab(n1 + "3V", X() + s3 + w2, y, wert3, f3);
         if(m_sichtbar || Spalte2Alle())
           {
            int b3 = (int)MathCeil(TextPx(wert3));
            if(b3 > m_alW3) m_alW3 = b3;
            int e3 = s3 + w2 + b3;
            if(e3 > m_maxRechts) m_maxRechts = e3;
           }
        }
      else
        {
         ObjectDelete(0, WW_PRE + n1 + "3L");
         ObjectDelete(0, WW_PRE + n1 + "3V");
        }

      //--- Vierte Spalte: Netto, also Durchgang plus Schwebend.
      if(sp >= 4)
        {
         int s3b = (m_alS3 > 0 ? m_alS3 : s2 + w2 + 90);
         int s4  = (m_alS4 > 0 ? m_alS4 : s3b + w2 + 90);
         Lab(n1 + "4L", X() + s4,      y, Text_AL_Netto, Farbe_Label);
         Lab(n1 + "4V", X() + s4 + w2, y, wert4, f4);
         if(m_sichtbar || Spalte2Alle())
           {
            int e4 = s4 + w2 + (int)MathCeil(TextPx(wert4));
            if(e4 > m_maxRechts) m_maxRechts = e4;
           }
        }
      else
        {
         ObjectDelete(0, WW_PRE + n1 + "4L");
         ObjectDelete(0, WW_PRE + n1 + "4V");
        }
     }

   //--- Zwei Beschriftung/Wert-Paare in einer Zeile.
   void Paar(string n1, string lab1, string wert1, color f1,
             string n2, string lab2, string wert2, color f2, int zeile)
     {
      int y  = Y(zeile);
      int wx = WertX1();
      Lab(n1 + "L", X(),      y, lab1,  Farbe_Label);
      Lab(n1 + "V", X() + wx, y, wert1, f1);
      //--- V.35: Beschriftungen messen. Ist eine laenger als der Abstand zum
      //--- Wert, rueckt der Wert nach, statt dass sie in ihn hineinlaeuft.
      if(m_sichtbar || Spalte2Alle())
        {
         int lw1 = (int)MathCeil(TextPx(lab1)) + 8;
         if(lw1 > m_maxLab1) m_maxLab1 = lw1;
         //--- V.42: rechtes Ende fuer die automatische Panelbreite.
         int r1 = wx + (int)MathCeil(TextPx(wert1));
         if(r1 > m_maxRechts) m_maxRechts = r1;
        }
      if(lab2 != "")
        {
         //--- Nur Zeilen MIT zweiter Spalte bestimmen, wo sie beginnt. Modus 1
         //--- misst auch zugeklappte Bloecke - dann steht die Spalte fest, egal
         //--- was offen ist. Modus 2 nur die sichtbaren (so war es bis V.38).
         if(m_sichtbar || Spalte2Alle())
           {
            int ende = wx + (int)MathCeil(TextPx(wert1));
            if(ende > m_maxEnde1) m_maxEnde1 = ende;
            int lw2 = (int)MathCeil(TextPx(lab2)) + 8;
            if(lw2 > m_maxLab2) m_maxLab2 = lw2;
           }
         int s2 = Spalte2();
         Lab(n2 + "L", X() + s2,           y, lab2,  Farbe_Label);
         Lab(n2 + "V", X() + s2 + WertX2(), y, wert2, f2);
         if(m_sichtbar || Spalte2Alle())
           {
            int r2 = s2 + WertX2() + (int)MathCeil(TextPx(wert2));
            if(r2 > m_maxRechts) m_maxRechts = r2;
           }
        }
     }

   //--- Breite eines Textes in Pixeln in der Panelschrift. Negative Groesse
   //--- heisst Zehntelpunkte - so haengt die Messung wie das Label selbst an
   //--- der Anzeigeskalierung von Windows.
   //--- V.51: Kasten (Rechteck) hinter einer Ueberschrift. Wird er neu
   //--- angelegt, wird der Text danach neu angelegt - MT4 zeichnet in der
   //--- Reihenfolge der Erzeugung, sonst laege der Kasten UEBER dem Text.
   void Kasten(string name, string textName, int x, int y, int b, int h)
     {
      string n = WW_PRE + name;
      if(ObjectFind(0, n) >= 0 && ObjectGetInteger(0, n, OBJPROP_TYPE) != OBJ_RECTANGLE_LABEL)
         ObjectDelete(0, n);
      if(ObjectFind(0, n) < 0)
        {
         ObjectCreate(0, n, OBJ_RECTANGLE_LABEL, 0, 0, 0);
         ObjectSetInteger(0, n, OBJPROP_CORNER,      CORNER_LEFT_UPPER);
         ObjectSetInteger(0, n, OBJPROP_SELECTABLE,  false);
         ObjectSetInteger(0, n, OBJPROP_HIDDEN,      true);
         ObjectSetInteger(0, n, OBJPROP_BACK,        false);
         ObjectSetInteger(0, n, OBJPROP_BORDER_TYPE, BORDER_FLAT);
         ObjectSetInteger(0, n, OBJPROP_WIDTH,       1);
         if(textName != "") ObjectDelete(0, WW_PRE + textName);
        }
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, n, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, n, OBJPROP_XSIZE,     b);
      ObjectSetInteger(0, n, OBJPROP_YSIZE,     h);
      ObjectSetInteger(0, n, OBJPROP_BGCOLOR,   Farbe_KastenBG);
      ObjectSetInteger(0, n, OBJPROP_COLOR,     Farbe_Kasten);
      ObjectSetInteger(0, n, OBJPROP_TIMEFRAMES,
                       (m_sichtbar ? OBJ_ALL_PERIODS : OBJ_NO_PERIODS));
     }
   //--- V.51: Hoehe eines Textes in Pixeln.
   int TextHG(string t, int groesse)
     {
      if(groesse < 5) groesse = 5;
      TextSetFont(Dashboard_Schrift, -groesse * 10);
      uint w = 0, h = 0;
      if(!TextGetSize((t == "" ? "X" : t), w, h) || h == 0) return (int)MathRound(groesse * 1.6);
      return (int)h;
     }
   //--- V.51: Mitte des Panels in X.
   int PanelMitte() { return PanelLinks() + PanelBreite() / 2; }
   //--- V.51: Titel zeichnen, auf- wie zugeklappt. SPEC 224: der Titel
   //--- erbte bis V.50 m_sichtbar vom zuletzt gezeichneten Block - war
   //--- CONTROLS zugeklappt, verschwand er im eingeklappten Panel.
   void TitelZeichnen()
     {
      bool merk = m_sichtbar;
      m_sichtbar = true;
      int g = TitelGroesse();
      if(!Dashboard_Kaesten)
        {
         ObjectDelete(0, WW_PRE + "TITLEK");
         for(int kT = 0; kT < 4; kT++)
           {
            ObjectDelete(0, WW_PRE + "TITLEL" + IntegerToString(kT));
            ObjectDelete(0, WW_PRE + "TITLER" + IntegerToString(kT));
           }
         int yA = (g_minimiert ? PanelOben() + (PanelHoehe() - TextHG(WW_TITEL, g)) / 2 : Y(0));
         Lab("TITLE", X(), yA, WW_TITEL, Farbe_Titel, g);
         m_sichtbar = merk;
         return;
        }
      int pol = Kasten_Polster; if(pol < 0) pol = 0;
      int tb = (int)MathCeil(TextPxG(WW_TITEL, g));
      int th = TextHG(WW_TITEL, g);
      int kb = tb + 2 * pol + 2;
      int kh = th + 2;
      //--- V.52: Der Titel hat seine eigene Reihe ganz oben, mittig, mit
      //--- Linien links und rechts. Die Kopfknoepfe stehen darunter.
      int kx = PanelMitte() - kb / 2;
      if(kx < PanelLinks() + 2) kx = PanelLinks() + 2;
      int rO = Kopf_RandOben; if(rO < 0) rO = 0;
      int ky = PanelOben() + rO;
      Kasten("TITLEK", "TITLE", kx, ky, kb, kh);
      Lab("TITLE", kx + pol + 1, ky + 1, WW_TITEL, Farbe_Titel, g);
      int yL = ky + kh / 2 - TextHG("-", Dashboard_Groesse) / 2;
      StrichStrecke("TITLEL", X(), kx - 4, yL);
      StrichStrecke("TITLER", kx + kb + 4, X() + PanelBreite() - 2 * RandI(), yL);
      m_sichtbar = merk;
     }

   double TextPx(string t) { return TextPxG(t, Dashboard_Groesse); }
   //--- Dieselbe Messung in einer anderen Schriftgroesse.
   double TextPxG(string t, int groesse)
     {
      if(t == "") return 0.0;
      if(groesse < 5) groesse = 5;
      TextSetFont(Dashboard_Schrift, -groesse * 10);
      uint w = 0, h = 0;
      if(!TextGetSize(t, w, h) || w == 0)
         return StringLen(t) * (Dashboard_ZeichenB > 0 ? Dashboard_ZeichenB : 7.0);
      return (double)w;
     }

   //--- Pixel je Zeichen, fuer die Zahl der Striche. Gemessen an 100 Strichen,
   //--- damit das Runden auf ganze Pixel nicht mitzaehlt.
   double ZeichenBreite()
     {
      if(Dashboard_ZeichenB > 0) return (double)Dashboard_ZeichenB;
      if(m_zb > 0.0) return m_zb;
      m_zb = TextPx(StrichKette(100)) / 100.0;
      if(m_zb < 3.0) m_zb = 7.0;
      return m_zb;
     }

   //--- V.38: MT4 zeigt je Chart-Objekt HOECHSTENS 63 Zeichen und schneidet
   //--- den Rest hart ab. Genau das liess die Trennlinien zu kurz und
   //--- ungleich lang enden: jede rechte Strichkette war nach 63 Zeichen
   //--- (rund 369 px) zu Ende, egal wie lang die Ueberschrift davor war.
   //--- Jetzt in Stuecken von hoechstens 60 Strichen, lueckenlos aneinander.
   void StrichStrecke(string basis, int xStart, int xEnde, int y)
     {
      double zb = ZeichenBreite();
      int gesamt = (int)MathFloor((xEnde - xStart) / zb);
      if(gesamt < 1) gesamt = 1;
      int stueck = 60;
      int teile  = (gesamt + stueck - 1) / stueck;
      for(int k = 0; k < 4; k++)
        {
         string nk = basis + IntegerToString(k);
         if(k >= teile) { ObjectDelete(0, WW_PRE + nk); continue; }
         int anz = (k < teile - 1 ? stueck : gesamt - k * stueck);
         Lab(nk, xStart + (int)MathRound(k * stueck * zb), y, StrichKette(anz), Farbe_Trenner);
        }
     }

   string StrichKette(int anz)
     {
      string s = "";
      for(int i = 0; i < anz; i++) s = s + "-";
      return s;
     }

   //--- Wo die zweite Spalte beginnt, ab X().
   int Spalte2()
     {
      if(!Spalte2Auto()) return Dashboard_Spalte2X;
      //--- Erster Durchlauf: noch nichts gemessen. Zeichne() rueckt gleich nach.
      if(m_spalte2 <= 0) return WertX1() + 60;
      return m_spalte2;
     }
   //--- Abstand Beschriftung -> Wert. Waechst mit der laengsten Beschriftung.
   int WertX1()
     {
      if(!Spalte2Auto()) return Dashboard_WertX;
      return (m_wertX > Dashboard_WertX ? m_wertX : Dashboard_WertX);
     }
   int WertX2()
     {
      int w = Wert2Abstand();
      if(!Spalte2Auto()) return w;
      return (m_wert2 > w ? m_wert2 : w);
     }
   //--- V.39: Modus der zweiten Spalte und Groesse des Titels.
   bool Spalte2Auto()  { return (Dashboard_Spalte2Modus != S2M_PIXEL); }
   bool Spalte2Alle()  { return (Dashboard_Spalte2Modus == S2M_FEST_ALLE); }
   int  TitelGroesse() { int g = (Dashboard_Kaesten && Kasten_TitelGroesse > 0 ? Kasten_TitelGroesse : Dashboard_TitelGroesse); if(g < 6) g = 6; if(g > 36) g = 36; return g; }
   //--- V.41: Schrift der Ueberschriften in den Trennlinien. 0 = Panelschrift.
   int  UeberschriftGroesse()
     {
      int g = (Dashboard_UeberschriftGroesse > 0 ? Dashboard_UeberschriftGroesse : Dashboard_Groesse);
      if(Dashboard_Kaesten && Kasten_SchriftGroesse > 0) g = Kasten_SchriftGroesse;   // V.52
      if(g < 5) g = 5; if(g > 36) g = 36;
      return g;
     }
   int Wert2Abstand()
     {
      if(!Spalte2Auto()) return Dashboard_Wert2X - Dashboard_Spalte2X;
      return (Dashboard_Wert2Abstand > 0 ? Dashboard_Wert2Abstand : 105);
     }

   //--- Geldbetrag mit Vorzeichen und passender Farbe.
   color GeldFarbe(double v)
     {
      if(v > 0.0) return Farbe_Plus;
      if(v < 0.0) return Farbe_Minus;
      return Farbe_Wert;
     }
   //--- Betrag mit Nachsatz, im Stil des Managers:  5.01-$
   string Geld(double v)
     {
      string t = DoubleToString(v, 2);
      if(!Zeige_Einheit) return t;
      string e = Einheit_Geld;
      if(e == "") e = "-" + AccountCurrency();
      return t + e;
     }
   //--- Dieselben Werte MIT Vorzeichen:  +5.01-$ / -12.30-$
   //--- Gedacht fuer alles, was ein Ergebnis, ein Ziel oder ein Risiko
   //--- ist - dort sagt das Vorzeichen etwas. Bestaende wie Balance
   //--- oder Initial Capital bekommen es nicht, da waere es sinnlos.
   string GeldV(double v)
     {
      string t = Geld(v);
      if(Zeige_Vorzeichen && v > 0.0) t = "+" + t;
      return t;
     }
   string ProzV(double v, int dez = 2)
     {
      string t = Proz(v, dez);
      if(Zeige_Vorzeichen && v > 0.0) t = "+" + t;
      return t;
     }

   //--- Prozentwert mit Nachsatz:  0.046-%
   string Proz(double v, int dez = 2)
     {
      string t = DoubleToString(v, dez);
      if(!Zeige_Einheit) return t;
      return t + Einheit_Prozent;
     }
   //--- Pip-Wert mit Nachsatz:  24.8-P
   string Pips(double v, int dez = 1)
     {
      string t = DoubleToString(v, dez);
      if(!Zeige_Einheit) return t;
      return t + Einheit_Pips;
     }
   //--- V.41: eine Kursstrecke in der Waehrung des Kurses, z.B. 25.00-$ bei
   //--- BTCUSD. Das ist der Weg im Chart - NICHT das Geld, das die Stufe
   //--- riskiert (das steht bei "-Risiko:").
   string KursGeld(double d)
     {
      string t = DoubleToString(d, g_digits);
      if(!Zeige_Einheit) return t;
      string cur = SymbolInfoString(g_sym, SYMBOL_CURRENCY_PROFIT);
      return t + ((cur == "USD" || cur == "") ? "-$" : "-" + cur);
     }
   //--- V.41: R:R ohne Prozent, z.B. 1:2 oder 1:2.5.
   string RKurz()
     {
      return "1:" + DoubleToString(g_rWert, (g_rWert == MathRound(g_rWert) ? 0 : 1));
     }
   //--- V.41: woraus der TP kommt, fuer die Zeile "-TP:".
   string TxtTPHerkunft()
     {
      switch(TP_Quelle)
        {
         case TPS_RR:  return "R:R-" + RKurz();
         case TPS_SL:  return DoubleToString(TP_Mult, 2) + "xSL";
         case TPS_ATR: return DoubleToString(TP_Mult, 2) + "xATR";
        }
      return "?";
     }

   //--- WAS gerade hinterlegt ist oder hinterlegt wuerde. Bis V.20 sah
   //--- man nur, DASS gewartet wird - nicht, mit welchen Kursen.
   string TxtAuftrag()
     {
      //--- 0. Limit-Auftrag ueber BUY/SELL.
      if(g_limitTk > 0 && OrderSelect(g_limitTk, SELECT_BY_TICKET) && OrderType() > OP_SELL)
         return StringConcatenate((OrderType() == OP_BUYLIMIT ? "BUY LIMIT" : "SELL LIMIT"),
                Text_ModTrenner, DoubleToString(OrderOpenPrice(), g_digits));

      //--- 1. Schwebende Pivot-Auftraege: die ECHTEN Werte der Order.
      if(g_pvBuy > 0 || g_pvSell > 0)
        {
         string t = "";
         if(g_pvBuy > 0 && OrderSelect(g_pvBuy, SELECT_BY_TICKET))
            t = StringConcatenate("B", DoubleToString(OrderOpenPrice(), g_digits));
         if(g_pvSell > 0 && OrderSelect(g_pvSell, SELECT_BY_TICKET))
           {
            if(t != "") t = t + "/";
            t = t + StringConcatenate("S", DoubleToString(OrderOpenPrice(), g_digits));
           }
         if(t != "") return t;
        }

      //--- 2. Eine Vormerkung, weil der Spread zu hoch war.
      if(g_warteTyp >= 0)
         return StringConcatenate((g_warteTyp == OP_BUY ? "BUY" : "SELL"),
                Text_ModTrenner, (g_warteArt == 1
                ? KerzenOpenTxt() + "-Open" + Text_ModTrenner + KerzenRestTxt()
                : "vorgemerkt"));

      //--- 3. Der Durchbruchszaehler laeuft noch.
      if(PivotModus() && g_pvWunsch >= 0)
        {
         int noetig = (Pivot_Ausloesung == PA_SCHLUSS
                       ? (int)Pivot_Durchbrueche : (int)Pivot_Durchbrueche - 1);
         if(noetig > 0 || Pivot_Ausloesung == PA_SCHLUSS)
            return StringConcatenate("Durchbruch ",
                   IntegerToString(MathMax(g_dbHoch, g_dbTief)), " von ",
                   IntegerToString(noetig),
                   (Pivot_Ausloesung == PA_SCHLUSS ? "-nach Schluss" : ""));
        }

      //--- 4. Automatik scharf: was beim naechsten Einstieg gaelte.
      if(HandelsModus == TM_AUTO)
        {
         int typ = NaechsteRichtung();
         double kurs = (typ == OP_BUY ? MarketInfo(g_sym, MODE_ASK)
                                      : MarketInfo(g_sym, MODE_BID));
         return StringConcatenate((typ == OP_BUY ? "BUY" : "SELL"),
                Text_ModTrenner, "geplant", Text_ModTrenner,
                DoubleToString(kurs, g_digits));
        }
      return "-";
     }

   //--- Stop und Ziel dazu, als KURSE. Die Zeilen -SL: und -TP: weiter
   //--- oben zeigen die STRECKE in Pips, hier stehen die Niveaus.
   string TxtAuftragSLTP()
     {
      int tk = (g_limitTk > 0 ? g_limitTk : (g_pvBuy > 0 ? g_pvBuy : g_pvSell));
      if(tk > 0 && OrderSelect(tk, SELECT_BY_TICKET))
         return StringConcatenate(DoubleToString(OrderStopLoss(), g_digits), "/",
                DoubleToString(OrderTakeProfit(), g_digits));

      if(g_warteTyp < 0 && HandelsModus != TM_AUTO) return "-";

      int typ = (g_warteTyp >= 0 ? g_warteTyp : NaechsteRichtung());
      double slD = Markt.SL_Distanz(typ);
      if(slD <= 0.0) return "-";
      double tpD = Markt.TP_Distanz(slD);
      double kurs = (typ == OP_BUY ? MarketInfo(g_sym, MODE_ASK)
                                   : MarketInfo(g_sym, MODE_BID));
      double sl = (typ == OP_BUY ? kurs - slD : kurs + slD);
      double tp = (typ == OP_BUY ? kurs + tpD : kurs - tpD);
      return StringConcatenate(DoubleToString(sl, g_digits), "/",
             DoubleToString(tp, g_digits));
     }
   color FarbeAuftrag()
     {
      if(g_pvBuy > 0 || g_pvSell > 0 || g_warteTyp >= 0) return Farbe_Warnung;
      return Farbe_Wert;
     }

   //--- Einstiegsart.
   string TxtEinstieg()
     {
      if(EffEinstieg(g_slotAkt) == (int)EA_MARKT) return ModTxt(1, "Markt");
      int nr = EffEinstieg(g_slotAkt);
      string was = (PivotAbpraller() ? "Abpraller" : "Ausbruch");
      if(Pivot_Ausloesung == PA_SCHLUSS) was = was + "/Schluss";
      switch(Pivot_Seite)
        {
         case PS_BEIDE:    return ModTxt(nr, was + " beide");
         case PS_RICHTUNG: return ModTxt(nr, was + " nach Richtung");
         case PS_LONG:     return ModTxt(nr, was + " nur Long");
         case PS_SHORT:    return ModTxt(nr, was + " nur Short");
        }
      return ModTxt(nr, was);
     }
   //--- Stand der schwebenden Auftraege.
   string TxtPivot()
     {
      if(!PivotModus()) return "-";
      if(g_pvHoch <= 0.0 && g_pvTief <= 0.0) return "-";
      string s = StringConcatenate("H", DoubleToString(g_pvHoch, g_digits),
                 "/T", DoubleToString(g_pvTief, g_digits));
      string auf = "";
      if(g_pvBuy  > 0) auf = auf + "B";
      if(g_pvSell > 0) auf = auf + "S";
      if(auf != "") s = StringConcatenate(s, Text_ModTrenner, auf, " liegt");
      return s;
     }
   color FarbePivot()
     {
      if(!PivotModus()) return Farbe_Trenner;
      return (g_pvBuy > 0 || g_pvSell > 0 ? Farbe_Warnung : Farbe_Wert);
     }

   //--- Der angezeigte Slot mit seiner Richtungssperre.
   string TxtSlot()
     {
      string r = "beide Seiten";
      switch(SlotRichtung(g_slotAkt))
        {
         case SR_LONG:  r = "nur Long";  break;
         case SR_SHORT: r = "nur Short"; break;
        }
      return StringConcatenate(IntegerToString(g_slotAkt + 1), " / ",
             IntegerToString(SlotsAktiv()), Text_ModTrenner, r);
     }

   //--- Fertige Durchgaenge ueber ALLE Leitern. Bis V.29 hiess die Zeile
   //--- "-Leitern:" und sah aus wie die Zahl der Leitern.
   int DurchgaengeAlle()
     {
      int s = 0;
      for(int i = 0; i < SlotsAktiv(); i++)
         s += (i == g_slotAkt ? g_durchgAbg : g_slot[i].durchgAbg);
      return s;
     }

   //--- Seit wann der laufende Durchgang laeuft. Nicht von heute: mit Datum.
   string TxtSeit()
     {
      if(g_zyklusStart <= 0) return "-";
      datetime j = TimeCurrent();
      if(TimeDay(g_zyklusStart) == TimeDay(j) && TimeMonth(g_zyklusStart) == TimeMonth(j)
         && TimeYear(g_zyklusStart) == TimeYear(j))
         return TimeToString(g_zyklusStart, TIME_MINUTES);
      return TimeToString(g_zyklusStart, TIME_DATE | TIME_MINUTES);
     }

   //--- Stufe der offenen Leiter-Position der GELADENEN Leiter.
   int StufeOffen()
     {
      for(int k = 0; k < g_offeneAnz; k++)
        {
         int tk = g_offeneTickets[k];
         if(Maschine.IstFreilaeufer(tk)) continue;
         int st = Maschine.TicketStufe(tk);
         if(st > 0) return st;
        }
      return g_aktStufe;
     }

   //--- Kurzstand einer Leiter fuer die Leiter-Knoepfe. Die geladene
   //--- steht in den globalen Variablen, alle anderen in ihrem Feld.
   void LeiterKurz(int i, bool &offen, int &stufe, double &defizit)
     {
      if(i == g_slotAkt)
        {
         offen   = (Handel.LeiterAnzahl() > 0);
         stufe   = (offen ? StufeOffen() : g_aktStufe);
         defizit = g_defizit;
         return;
        }
      offen   = (g_slot[i].offeneAnz > 0);
      stufe   = g_slot[i].aktStufe;
      defizit = g_slot[i].defizit;
      if(offen)
        {
         int st0 = Maschine.TicketStufe(g_slot[i].offeneTickets[0]);
         if(st0 > 0) stufe = st0;
        }
     }

   //--- Eine Zeile im Block ACTIVE LADDERS.
   //---   Long-St.3/10-0.03-L/-12.40-$    |-Start/Ziel:  10000.00/10150.00
   //---   frei-St.4/10-(-44.67-$)
   void LeiterZeile(int i, string &txt, color &frb, string &sz)
     {
      bool   geladen = (i == g_slotAkt);
      int    anzT = (geladen ? g_offeneAnz : g_slot[i].offeneAnz);
      int    akt  = (geladen ? g_aktStufe  : g_slot[i].aktStufe);
      double def  = (geladen ? g_defizit   : g_slot[i].defizit);
      double kapL = (geladen ? g_kapLeiter : g_slot[i].kapLeiter);
      double lots = 0.0, fl = 0.0;
      int    typ  = -1, st = 0;
      for(int k = 0; k < anzT && k < 64; k++)
        {
         int tk = (geladen ? g_offeneTickets[k] : g_slot[i].offeneTickets[k]);
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(OrderCloseTime() != 0) continue;
         lots += OrderLots();
         fl   += OrderProfit() + OrderSwap() + OrderCommission();
         if(typ < 0)
           {
            typ = OrderType();
            st  = Maschine.TicketStufe(tk);
           }
        }
      if(st <= 0) st = akt;
      string stTxt = StringConcatenate("St.", IntegerToString(st), "/", IntegerToString(g_stufenN));
      if(typ >= 0)
        {
         txt = StringConcatenate((typ == OP_BUY ? "Long" : "Short"), Text_ModTrenner, stTxt,
               Text_ModTrenner, DoubleToString(lots, 2), Text_ModTrenner, "L/", GeldV(fl));
         frb = GeldFarbe(fl);
        }
      else
        {
         txt = StringConcatenate("frei", Text_ModTrenner, stTxt,
               (def > 0.0 ? Text_ModTrenner + "(" + GeldV(-def) + ")" : ""));
         frb = (def > 0.0 ? Farbe_Minus : Farbe_Wert);
        }

      //--- Kapital der Leiter und wo sie nach einem vollen Durchgang steht.
      double kap = ((Kapital_Quelle == KQ_KONTO && kapL > 0.0) ? kapL : Leiter.KapitalLive());
      if(geladen) kap = Leiter.KapitalBasis();
      double ziel;
      if(LeiterQuelle == LAD_KAPITAL)
        {
         double G  = Leiter.GeomSumme(g_faktor, g_stufenN);
         double a1 = (Stufe01_Betrag > 0.0 ? Stufe01_Betrag : (G > 0.0 ? kap / G : 0.0));
         ziel = kap + a1 * g_rWert * Leiter.WinTrades();
        }
      else
        {
         kap  = Leiter.Summe();
         ziel = kap + Leiter.SessionGewinn();
        }
      sz = StringConcatenate(DoubleToString(kap, 2), "/", DoubleToString(ziel, 2));
     }

   //--- Kurzuebersicht ueber alle Leitern.
   //--- Aufbau je Slot: Nummer, Richtungssperre (L/S/-), Stufe.
   //--- Ein Stern heisst: in dieser Leiter steht ein Defizit offen.
   string TxtSlotAlle()
     {
      string s = "";
      int anz = SlotsAktiv();
      for(int i = 0; i < anz; i++)
        {
         if(s != "") s = s + " ";
         string r = "-";
         if(SlotRichtung(i) == (int)SR_LONG)  r = "L";
         if(SlotRichtung(i) == (int)SR_SHORT) r = "S";
         //--- Der geladene Slot steht in den globalen Variablen, alle
         //--- anderen in ihrem Feld.
         int    st = (i == g_slotAkt ? g_aktStufe : g_slot[i].aktStufe);
         double df = (i == g_slotAkt ? g_defizit  : g_slot[i].defizit);
         s = s + StringConcatenate(IntegerToString(i + 1), ":", r,
                 IntegerToString(st), (df > 0.0 ? "*" : ""));
        }
      return s;
     }

   //--- Richtung der Automatik.
   string TxtRichtung()
     {
      switch(EffRichtung(g_slotAkt))
        {
         case RI_LONG:      return ModTxt(1, "nur Long");
         case RI_SHORT:     return ModTxt(2, "nur Short");
         case RI_WECHSEL:   return ModTxt(3, "abwechselnd");
         case RI_NACH_VERL: return ModTxt(4, "Wechsel bei Verlust");
         case RI_NACH_N:    return ModTxt(5, StringConcatenate("Wechsel nach ",
                                   IntegerToString(Auto_WechselNach), " Verlusten"));
         case RI_MIT_KERZE: return ModTxt(6, "mit der Kerze");
         case RI_GEGEN_KERZE: return ModTxt(7, "gegen die Kerze");
         case RI_EMA:       return ModTxt(8, "nach der EMA");
         case RI_VWAP:      return ModTxt(9, "nach dem VWAP");
         case RI_CROSS:     return ModTxt(10, StringConcatenate("EMA/VWAP-Kreuzung max ",
                                   IntegerToString(Auto_CrossMaxKerzen)));
         case RI_PIVOT:     return ModTxt(11, StringConcatenate("Pivot-Ausbruch ",
                                   IntegerToString(Auto_PivotKerzen)));
        }
      return "?";
     }
   //--- Was als naechstes ansteht: eine Vormerkung, die Kerzensperre
   //--- oder der naechste Einstieg.
   string TxtNaechster()
     {
      if(g_warteTyp >= 0)
        {
         if(g_warteArt == 1)
            return StringConcatenate((g_warteTyp == OP_BUY ? "BUY" : "SELL"),
                   Text_ModTrenner, KerzenOpenTxt(), "-Open", Text_ModTrenner,
                   KerzenRestTxt());
         int sek = (int)(TimeCurrent() - g_warteSeit);
         return StringConcatenate((g_warteTyp == OP_BUY ? "BUY" : "SELL"),
                Text_ModTrenner, "wartet", Text_ModTrenner,
                IntegerToString(sek), "s");
        }
      if(HandelsModus != TM_AUTO) return "-";
      string seite = (NaechsteRichtung() == OP_BUY ? "BUY" : "SELL");
      int offen = KerzenOffen();
      if(offen > 0)
         return StringConcatenate(seite, Text_ModTrenner, "in", Text_ModTrenner,
                IntegerToString(offen), Text_ModTrenner, "Kerzen");
      return StringConcatenate(seite, Text_ModTrenner, "bereit");
     }
   color FarbeNaechster()
     {
      if(g_warteTyp >= 0)          return Farbe_Warnung;
      if(HandelsModus != TM_AUTO)  return Farbe_Wert;
      return (KerzenOffen() > 0 ? Farbe_Wert : Farbe_Plus);
     }

   //--- Klartexte der Auswahllisten, immer MIT Nummer.
   string TxtHandel()
     {
      if(HandelsModus == TM_MANUELL) return ModTxt(1, "MANUELL");
      return ModTxt(2, "AUTOMATIK");
     }
   string TxtAuto()
     {
      switch(AutoModus)
        {
         case AM_RESET_WIN: return ModTxt(1, "Gewinn->St.1");
         case AM_DURCHLAUF: return ModTxt(2, "Durchlauf 1..N");
         case AM_AUSGLEICH: return ModTxt(3, "Ausgleich");
         case AM_ANTI:      return ModTxt(4, "Anti-Martingale");
         case AM_FEST:      return ModTxt(5, "feste Stufe");
        }
      return "?";
     }
   string TxtTP()
     {
      switch(TPModus)
        {
         case TPM_ALLES_DECK: return ModTxt(1, "alles zu");
         case TPM_TEIL_DECK:  return ModTxt(2, "Teil, Rest laeuft");
         case TPM_TEIL_CAP:   return StringConcatenate("3 - Teil max ",
                                     DoubleToString(TeilMaxProzent, 0), "%, Rest laeuft");
         case TPM_NUR_TP:     return ModTxt(4, "nur fester TP");
         case TPM_GESAMTZIEL: return ModTxt(5, "Gesamtziel");
        }
      return "?";
     }
   //--- "1 (St.5)" bzw. "2 (St.5,St.7)" - so ist sichtbar, welche Stufe
   //--- noch im Markt haengt, obwohl die Leiter schon wieder bei 1 steht.
   //--- "12-P / 330" - aktueller Spread und die geltende Grenze.
   //--- V.43: Lots, die eine Stufe beim jetzigen SL-Abstand braucht.
   double StufenLots(int nr)
     {
      double proLot = Sym.GeldProLot(Markt.SL_Distanz(OP_BUY));
      if(proLot <= 0.0) return 0.0;
      return Leiter.Betrag(nr) / proLot;
     }
   //--- Erste Stufe, die ueber dem Broker-Maximum laege. 0 = alle passen.
   int LotGrenzeStufe()
     {
      double maxL = Sym.MaxLot();
      if(maxL <= 0.0) return 0;
      for(int i = 1; i <= g_stufenN; i++)
         if(StufenLots(i) > maxL + 0.0000001) return i;
      return 0;
     }
   //--- "Stufe 10-braucht 124-L, max=100-L" oder "alle unter 100-L"
   //--- V.47: Liegt Stufe 1 unter dem Mindest-Lot? Dann wird sie auf 0.01
   //--- aufgerundet (MinLotRegel 2) oder blockiert (Regel 1) - die Leiter
   //--- ist in beiden Faellen nicht mehr die gerechnete. Im Backtest mit
   //--- 10 % Kapital und 20 Stufen gab es deshalb gar keinen Trade.
   bool Stufe1UnterMinLot()
     {
      double minL = Sym.MinLot();
      double l1   = StufenLots(1);
      return (minL > 0.0 && l1 > 0.0 && l1 < minL - 0.0000001);
     }
   //--- Kapital, bei dem Stufe 1 gerade das Mindest-Lot erreicht.
   double KapitalFuerMinLot()
     {
      double l1 = StufenLots(1);
      if(l1 <= 0.0) return 0.0;
      return Leiter.KapitalLive() * Sym.MinLot() / l1;
     }
   string TxtLotGrenze()
     {
      double maxL = Sym.MaxLot();
      if(maxL <= 0.0) return "-";
      if(Stufe1UnterMinLot())
         return StringConcatenate("Stufe 1 ", DoubleToString(StufenLots(1), 3), "-L", Text_ModTrenner,
                "unter min=", DoubleToString(Sym.MinLot(), 2), "-L", Text_ModTrenner,
                "Kapital ab ", Geld(KapitalFuerMinLot()));
      int st = LotGrenzeStufe();
      if(st <= 0)
         return StringConcatenate("alle unter ", DoubleToString(maxL, 2), "-L");
      return StringConcatenate("Stufe ", IntegerToString(st), Text_ModTrenner,
             "braucht ", DoubleToString(StufenLots(st), 2), "-L", Text_ModTrenner,
             "max=", DoubleToString(maxL, 2), "-L");
     }
   //--- Kapital, das die Leitern zusammen wirklich umsetzen koennen.
   string TxtAktivKapital()
     {
      double je = Leiter.KapitalNachLotGrenze();
      double hat = Leiter.KapitalLive() * (double)SlotsAktiv();
      if(je <= 0.0) return "-";
      double ges = je * (double)SlotsAktiv();
      if(ges >= hat) return StringConcatenate(Geld(hat), Text_ModTrenner, "(voll nutzbar)");
      return StringConcatenate(Geld(ges), " / ", Geld(hat));
     }

   //--- V.45: Worauf wartet die Automatik gerade? Reine Anzeige - hier wird
   //--- nichts geschaltet und kein Slot gewechselt. Die Reihenfolge ist
   //--- dieselbe wie in PruefeAutomatik und DarfEinsteigen.
   string TxtAutoStatus()
     {
      if(HandelsModus != TM_AUTO) return ModTxt(1, "MANUELL - Automatik aus");
      if(!g_handelAn)             return "Handel ueber ON ausgeschaltet";
      if(g_pause)                 return StringConcatenate("Pause: ", g_pauseGrund);

      //--- Wieviele Leitern sind belegt? Ohne Slot-Wechsel gezaehlt.
      int maxL = Auto_MaxLeitern; if(maxL < 1) maxL = 1;
      if(maxL > SlotsAktiv()) maxL = SlotsAktiv();
      int belegt = 0;
      for(int s = 0; s < SlotsAktiv(); s++)
        {
         int mg = SlotMagic(s);
         for(int i = OrdersTotal() - 1; i >= 0; i--)
           {
            if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
            if(OrderSymbol() != g_sym) continue;
            if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
            if(OrderMagicNumber() != mg) continue;
            if(WW_IstFreilaeufer(OrderTicket())) continue;
            belegt++;
            break;
           }
        }
      if(belegt >= maxL)
         return StringConcatenate("Grenze: ", IntegerToString(belegt), " von ",
                IntegerToString(maxL), " Leitern offen (Auto_MaxLeitern)");

      string abT = "";
      if(!AbstandOk(abT)) return abT;

      string grund = "";
      if(!AutoSignalOK(grund)) return grund;
      bool nurSp = false;
      if(!DarfEinsteigen(grund, nurSp)) return grund;
      return StringConcatenate("bereit - naechster Einstieg ", RichtungTxt(NaechsteRichtung()));
     }
   color AutoStatusFarbe()
     {
      if(HandelsModus != TM_AUTO) return Farbe_Trenner;
      string t = TxtAutoStatus();
      if(StringFind(t, "bereit") == 0) return Farbe_Plus;
      return Farbe_Warnung;
     }

   string TxtSpread()
     {
      string t = IntegerToString(Sym.Spread());
      if(Zeige_Einheit) t = t + Einheit_Pips;
      double g = Sym.SpreadGrenze();
      if(g <= 0.0) return t + " / frei";
      string gT = DoubleToString(g, 0);
      if(Zeige_Einheit) gT = gT + Einheit_Pips;
      return t + " / " + gT;
     }
   color SpreadFarbe()
     {
      double g = Sym.SpreadGrenze();
      if(g > 0.0 && (double)Sym.Spread() > g) return Farbe_Minus;
      return Farbe_Wert;
     }
   string TxtFreilaeufer()
     {
      int anz = 0;
      string stufen = "";
      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(!Maschine.IstFreilaeufer(tk)) continue;
         anz++;
         if(stufen != "") stufen = stufen + ",";
         stufen = stufen + "St." + IntegerToString(Maschine.TicketStufe(tk));
        }
      if(anz <= 0) return "0";
      return StringConcatenate(IntegerToString(anz), " (", stufen, ")");
     }
   //--- Wie es nach einer Handwahl weitergeht.
   string TxtFrageStufe()
     {
      switch(Frage_Stufe)
        {
         case FS_NIE:       return ModTxt(1, "nie");
         case FS_ABWEICHEN: return ModTxt(2, "bei Abweichung");
         case FS_IMMER:     return ModTxt(3, "immer");
        }
      return "?";
     }
   string TxtFolge()
     {
      switch(StufenFolge)
        {
         case SF_DEFIZIT:    return ModTxt(1, "Defizit");
         case SF_HAND:       return ModTxt(2, "Hand");
         case SF_LOGISCH:    return ModTxt(3, "Rechnung");
         case SF_EINMAL:     return ModTxt(4, "Hand einmal");
         case SF_DECKEL:     return StringConcatenate("5 - Deckel +",
                                    IntegerToString(Max_Stufensprung));
         case SF_NUR_HOEHER: return "6 - nur hoeher";
        }
      return "?";
     }
   string TxtPuffer()
     {
      switch(PufferArt)
        {
         case PUF_BETRAG:  return ModTxt(1, Geld(PufferWert));
         case PUF_PROZENT: return ModTxt(2, Proz(PufferWert, 1));
         case PUF_ZIEL:    return ModTxt(3, "Ziel=" + GeldV(Leiter.Zielgewinn()));
        }
      return "?";
     }
   //--- Woraus der TP kommt.
   string TxtTPQuelle()
     {
      if(!TP_An) return ModTxt(0, "aus");
      switch(TP_Quelle)
        {
         case TPS_RR:  return ModTxt(1, "aus=R:R");
         case TPS_SL:  return ModTxt(2, ZahlKurz(TP_Mult, 2) + "xSL");
         case TPS_ATR: return ModTxt(3, ZahlKurz(TP_Mult, 2) + "xATR");
        }
      return "?";
     }
   string TxtZyklus()
     {
      switch(ZyklusEnde)
        {
         case CE_NEUE_RUNDE:  return ModTxt(1, "neue Runde");
         case CE_PAUSE:       return ModTxt(2, "Pause");
         case CE_STOP_RUNDEN: return ModTxt(3, "Stopp nach " + IntegerToString(MaxDurchgaenge));
         case CE_STOP_GESAMT: return ModTxt(4, "Stopp bei " + DoubleToString(StopGesamtWert, 0));
         case CE_STOP_TAG:    return ModTxt(5, "Tag bei " + DoubleToString(StopTagWert, 0));
        }
      return "?";
     }
   string TxtMinLot()
     {
      switch(MinLotRegel)
        {
         case ML_BLOCK:   return ModTxt(1, "blockieren");
         case ML_WARN:    return ModTxt(2, "warnen");
         case ML_AUF:     return ModTxt(3, "aufrunden");
         case ML_AB:      return ModTxt(4, "abrunden");
         case ML_SL_WEIT: return "5 - SL weiten";
        }
      return "?";
     }
   string TxtLeiterQuelle()
     {
      switch(LeiterQuelle)
        {
         case LAD_KAPITAL: return ModTxt(1, "aus Kapital");
         case LAD_START:   return ModTxt(2, "aus Startbetrag");
         case LAD_MANUELL: return ModTxt(3, "manuell");
        }
      return "?";
     }
   string TxtTF(int minuten)
     {
      switch(minuten)
        {
         case 1:    return "M1";
         case 5:    return "M5";
         case 15:   return "M15";
         case 30:   return "M30";
         case 60:   return "H1";
         case 240:  return "H4";
         case 1440: return "D1";
        }
      return IntegerToString(minuten) + "m";
     }

public:
   CDashboard() { m_stufenZeilen = 0; m_zStufen = 41; m_zAktion = 60; m_sichtbar = true; m_sepAnz = 0; m_kopfBreite = 0; }

   //--- Erste Zeile, in der eine Trennlinie stehen darf, ohne dass
   //--- ihr Schalter unter die Kopfknoepfe geraet.
   //---
   //--- Die Kopfleiste ist HOEHER als eine Textzeile: bei 15 px Knopf
   //--- und 5 px Rand reicht sie bis 36, waehrend Zeile 1 schon bei 33
   //--- beginnt. Der Schalter der ersten Trennlinie lag deshalb unter
   //--- dem Einklapp-Knopf. Statt einer festen Zahl wird hier
   //--- gerechnet - dann stimmt es auch, wenn die Kopfknoepfe groesser
   //--- eingestellt werden.
   int ZeileNachKopf()
     {
      int z = 1;
      if(!Kopf_Zeigen) return z;
      int unterkante = PanelOben() + Kopf_RandOben + KopfHoehe() + 3;
      while(z < 8 && Y(z) - 1 < unterkante) z++;
      return z;
     }
   //--- Hoechster Kopfknopf, denn jeder darf eigene Masse haben.
   int KopfHoehe()
     {
      int h = Kopf_KnopfH; if(h < 10) h = 10;
      int e[18];
      e[0]=KB_ON_H;  e[1]=KB_EMA_H; e[2]=KB_VW_H;
      e[3]=KB_SIG_H; e[4]=KB_LV_H;  e[5]=KB_RR_H;
      e[6]=KB_X_H;   e[7]=KB_S_H;   e[8]=KB_MIN_H;
      e[9]=KB_AUTO_H; e[10]=KB_BEL_H; e[11]=KB_BEA_H; e[12]=KB_TPL_H; e[13]=KB_TPA_H;
      e[14]=KB_SLF_H; e[15]=KB_TPF_H; e[16]=KB_SLA_H; e[17]=KB_TPFA_H;
      for(int i = 0; i < 18; i++) if(e[i] > h) h = e[i];
      //--- V.44: mehrere Reihen brauchen entsprechend mehr Platz.
      int rh = Kopf_Reihen; if(rh < 1) rh = 1; if(rh > 3) rh = 3;
      if(rh > 1) h = rh * (h + 2) - 2;
      return h;
     }

   //--- Eine Zeile weiter - aber nur, wenn der Block ueberhaupt
   //--- sichtbar ist. Bei zugeklapptem Block bleibt z stehen, alle
   //--- seine Zeilen landen unsichtbar uebereinander und die naechste
   //--- Trennlinie rueckt direkt unter die vorige.
   void Vor(int &z) { if(m_sichtbar) z++; }

   //--- Dieselben Klartexte fuer die Startfenster. Die Rechenarbeit
   //--- steckt in den privaten Fassungen weiter oben.
   string TxtHandelP()   { return TxtHandel(); }
   string TxtAutoP()     { return TxtAuto(); }
   string TxtTPP()       { return TxtTP(); }
   string TxtZyklusP()   { return TxtZyklus(); }
   string TxtFolgeP()    { return TxtFolge(); }
   string TxtSLP()       { return Markt.SL_QuellText(); }
   string TxtTPQuelleP() { return TxtTPQuelle(); }
   string TxtRichtungP() { return TxtRichtung(); }
   string TxtEinstiegP() { return TxtEinstieg(); }

   //--- Wieviele Knopfreihen braucht die Leiter?
   int StufenZeilen()
     {
      int sp = KnopfSpalten();
      return (g_stufenN + sp - 1) / sp;
     }

   //--- Panel einmal aufbauen.
   void Baue()
     {
      if(!Dashboard_An) return;

      //--- Hintergrund
      string bg = WW_PRE + "BG";
      if(ObjectFind(0, bg) < 0) ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, bg, OBJPROP_CORNER,      CORNER_LEFT_UPPER);
      ObjectSetInteger(0, bg, OBJPROP_XDISTANCE,   PanelLinks());
      ObjectSetInteger(0, bg, OBJPROP_YDISTANCE,   Dashboard_Y - 4);
      ObjectSetInteger(0, bg, OBJPROP_XSIZE,       PanelBreite());
      ObjectSetInteger(0, bg, OBJPROP_YSIZE,       PanelHoehe());
      ObjectSetInteger(0, bg, OBJPROP_BGCOLOR,     Dashboard_BG);
      ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bg, OBJPROP_COLOR,       Dashboard_Rahmen);
      ObjectSetInteger(0, bg, OBJPROP_WIDTH,       1);
      ObjectSetInteger(0, bg, OBJPROP_BACK,        false);
      ObjectSetInteger(0, bg, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, bg, OBJPROP_HIDDEN,      true);

      m_stufenZeilen = StufenZeilen();
      //--- Neuaufbau: Schrift neu messen, zweite Spalte darf wieder schrumpfen.
      m_zb      = 0.0;
      m_spalte2 = 0;
      m_alS3    = 0;
      m_alS4    = 0;
      g_breiteAuto = 0;   // V.42: darf beim Neuaufbau wieder schrumpfen
      m_tiefe   = 0;
      m_wertX   = 0;
      m_wert2   = 0;

      if(g_minimiert)
        {
         RaeumeInhalt();
         BaueKopf();
         TitelZeichnen();   // V.51: nach BaueKopf, damit die Kopfbreite bekannt ist
         //--- V.45: Auch EINGEKLAPPT muss die Breite fuer Titel und Knoepfe
         //--- reichen. Bis V.44 rechnete nur Zeichne() die Breite, und die
         //--- steigt eingeklappt sofort wieder aus - die Knopfleiste schob
         //--- sich dann ueber den Titel.
         if(Dashboard_BreiteAuto && Kopf_Zeigen && m_kopfBreite > 0)
           {
            int sollM = (int)MathCeil(TextPxG(WW_TITEL, TitelGroesse()))
                        + 14 + m_kopfBreite + 2 * RandI();
            if(Dashboard_Kaesten) sollM = m_kopfBreite + 2 * RandI() + 8;   // V.52: untereinander
            if(sollM > PanelBreite())
              {
               g_breiteAuto = sollM;
               ObjectSetInteger(0, WW_PRE + "BG", OBJPROP_XSIZE, PanelBreite());
               BaueKopf();
               TitelZeichnen();
              }
           }
         return;
        }

      //--- Zeichne() misst die Zeilen und legt am Ende selbst die
      //--- Knoepfe an. Ein Aufruf davor wuerde mit den Zeilennummern
      //--- des vorigen Durchlaufs arbeiten.
      Zeichne();
      BaueKopf();
     }

   //--- KOPFLEISTE oben rechts, nach dem Vorbild des Managers:
   //--- links die Indikator-Schalter, rechts die Steuerung, ganz
   //--- aussen das Einklappen.
   void BaueKopf()
     {
      if(!Kopf_Zeigen) return;

      //--- V.32: Die Kopfleiste steht IMMER, wie die Trennlinien auch.
      //--- Bis V.31 erbte sie m_sichtbar vom zuletzt gezeichneten Block.
      //--- War Block 9 zugeklappt, stand m_sichtbar am Ende von Zeichne()
      //--- auf false und Btn() legte ON, EMA, VW, SIG, L, RR, X, S und
      //--- [-] mit OBJ_NO_PERIODS an - die ganze Leiste war unsichtbar,
      //--- auch der Knopf zum Wiederaufklappen. Derselbe Schutz wie in Sep().
      bool merkK = m_sichtbar;
      m_sichtbar = true;

      //--- Reihenfolge von links nach rechts:
      //--- ON | A | EMA | VW | SIG | L | RR | X | S | [-]
      //--- Der Knopf A kam in V.39 dazu. Er steht in den Feldern auf Platz 9,
      //--- gezeichnet wird er ueber folgeK aber direkt hinter ON.
      string namen[18]; bool  zeig[18]; bool  anAus[18]; string txt[18];
      namen[0] = "K_ON";  zeig[0] = Kopf_Zeige_ON;  anAus[0] = g_handelAn;   txt[0] = "ON";
      namen[1] = "K_EMA"; zeig[1] = Kopf_Zeige_EMA; anAus[1] = g_emaAn;
      txt[1] = (g_emaAn ? "EMA" + IntegerToString(g_emaPreset) : "EMA");
      namen[2] = "K_VW";  zeig[2] = Kopf_Zeige_VW;  anAus[2] = g_vwapAn;     txt[2] = "VW";
      namen[3] = "K_SIG"; zeig[3] = Kopf_Zeige_SIG; anAus[3] = g_SigOn;      txt[3] = "SIG";
      namen[4] = "K_LV";  zeig[4] = Kopf_Zeige_LV;  anAus[4] = g_LvlOn;      txt[4] = "L";
      namen[5] = "K_RR";  zeig[5] = Kopf_Zeige_RR;  anAus[5] = g_RRLOn;      txt[5] = "RR";
      namen[6] = "K_X";   zeig[6] = Kopf_Zeige_X;   anAus[6] = false;        txt[6] = "X";
      namen[7] = "K_S";   zeig[7] = Kopf_Zeige_S;   anAus[7] = g_skalaFix;   txt[7] = "S";
      namen[8] = "K_MIN"; zeig[8] = Kopf_Zeige_MIN; anAus[8] = g_minimiert;
      txt[8] = (g_minimiert ? Kopf_Text_Max : Kopf_Text_Min);
      namen[9] = "K_AUTO"; zeig[9] = Kopf_Zeige_AUTO; anAus[9] = (HandelsModus == TM_AUTO); txt[9] = "A";
      //--- V.43: Break-Even und Teilschluss von Hand. Sie leuchten, solange
      //--- ueberhaupt etwas offen ist, das sie anfassen koennten.
      bool offenL = (Handel.LeiterAnzahl() > 0);
      bool offenA = (OffenAlleLeitern() > 0);
      string tp50 = DoubleToString(Teil_Knopf_Prozent, 0);
      namen[10] = "K_BEL"; zeig[10] = Kopf_Zeige_BEL; anAus[10] = offenL; txt[10] = "L2BE";
      namen[11] = "K_BEA"; zeig[11] = Kopf_Zeige_BEA; anAus[11] = offenA; txt[11] = "A2BE";
      namen[12] = "K_TPL"; zeig[12] = Kopf_Zeige_TPL; anAus[12] = offenL; txt[12] = "L-TP" + tp50;
      namen[13] = "K_TPA"; zeig[13] = Kopf_Zeige_TPA; anAus[13] = offenA; txt[13] = "A-TP" + tp50;
      //--- V.44: SL und TP der ANGEZEIGTEN Leiter freigeben oder fixieren.
      //--- Die Beschriftung nennt die Leiter, sobald mehr als eine laeuft.
      string lnr = (SlotsAktiv() > 1 ? IntegerToString(g_slotAnzeige + 1) : "");
      namen[14] = "K_SLF"; zeig[14] = Kopf_Zeige_SLF;
      anAus[14] = !g_slFrei[g_slotAnzeige]; txt[14] = "L" + lnr + "-SL";
      namen[15] = "K_TPF"; zeig[15] = Kopf_Zeige_TPF;
      anAus[15] = !g_tpFrei[g_slotAnzeige]; txt[15] = "L" + lnr + "-TP";
      //--- V.46: dasselbe fuer ALLE Leitern. Gelb, sobald eine frei ist.
      bool slAlleFix = true, tpAlleFix = true;
      for(int sf = 0; sf < SlotsAktiv(); sf++)
        {
         if(g_slFrei[sf]) slAlleFix = false;
         if(g_tpFrei[sf]) tpAlleFix = false;
        }
      namen[16] = "K_SLA";  zeig[16] = Kopf_Zeige_SLA;  anAus[16] = slAlleFix; txt[16] = "A-SL";
      namen[17] = "K_TPFA"; zeig[17] = Kopf_Zeige_TPFA; anAus[17] = tpAlleFix; txt[17] = "A-TP";

      //--- Einzelmasse und -farben je Knopf. 0 bzw. clrNONE = Vorgabe.
      int   eb[18];
      int   eh[18];
      color ean[18];
      color eaus[18];
      color etx[18];
      color erah[18];
      eb[0]=KB_ON_B;  eh[0]=KB_ON_H;  ean[0]=KB_ON_An;  eaus[0]=KB_ON_Aus;  etx[0]=KB_ON_Txt;  erah[0]=KB_ON_Rah;
      eb[1]=KB_EMA_B; eh[1]=KB_EMA_H; ean[1]=KB_EMA_An; eaus[1]=KB_EMA_Aus; etx[1]=KB_EMA_Txt; erah[1]=KB_EMA_Rah;
      eb[2]=KB_VW_B;  eh[2]=KB_VW_H;  ean[2]=KB_VW_An;  eaus[2]=KB_VW_Aus;  etx[2]=KB_VW_Txt;  erah[2]=KB_VW_Rah;
      eb[3]=KB_SIG_B; eh[3]=KB_SIG_H; ean[3]=KB_SIG_An; eaus[3]=KB_SIG_Aus; etx[3]=KB_SIG_Txt; erah[3]=KB_SIG_Rah;
      eb[4]=KB_LV_B;  eh[4]=KB_LV_H;  ean[4]=KB_LV_An;  eaus[4]=KB_LV_Aus;  etx[4]=KB_LV_Txt;  erah[4]=KB_LV_Rah;
      eb[5]=KB_RR_B;  eh[5]=KB_RR_H;  ean[5]=KB_RR_An;  eaus[5]=KB_RR_Aus;  etx[5]=KB_RR_Txt;  erah[5]=KB_RR_Rah;
      eb[6]=KB_X_B;   eh[6]=KB_X_H;   ean[6]=KB_X_An;   eaus[6]=KB_X_Aus;   etx[6]=KB_X_Txt;   erah[6]=KB_X_Rah;
      eb[7]=KB_S_B;   eh[7]=KB_S_H;   ean[7]=KB_S_An;   eaus[7]=KB_S_Aus;   etx[7]=KB_S_Txt;   erah[7]=KB_S_Rah;
      eb[8]=KB_MIN_B; eh[8]=KB_MIN_H; ean[8]=KB_MIN_An; eaus[8]=KB_MIN_Aus; etx[8]=KB_MIN_Txt; erah[8]=KB_MIN_Rah;
      eb[9]=KB_AUTO_B; eh[9]=KB_AUTO_H; ean[9]=KB_AUTO_An; eaus[9]=KB_AUTO_Aus; etx[9]=KB_AUTO_Txt; erah[9]=KB_AUTO_Rah;
      eb[10]=KB_BEL_B; eh[10]=KB_BEL_H; ean[10]=KB_BEL_An; eaus[10]=KB_BEL_Aus; etx[10]=KB_BEL_Txt; erah[10]=KB_BEL_Rah;
      eb[11]=KB_BEA_B; eh[11]=KB_BEA_H; ean[11]=KB_BEA_An; eaus[11]=KB_BEA_Aus; etx[11]=KB_BEA_Txt; erah[11]=KB_BEA_Rah;
      eb[12]=KB_TPL_B; eh[12]=KB_TPL_H; ean[12]=KB_TPL_An; eaus[12]=KB_TPL_Aus; etx[12]=KB_TPL_Txt; erah[12]=KB_TPL_Rah;
      eb[13]=KB_TPA_B; eh[13]=KB_TPA_H; ean[13]=KB_TPA_An; eaus[13]=KB_TPA_Aus; etx[13]=KB_TPA_Txt; erah[13]=KB_TPA_Rah;
      eb[14]=KB_SLF_B; eh[14]=KB_SLF_H; ean[14]=KB_SLF_An; eaus[14]=KB_SLF_Aus; etx[14]=KB_SLF_Txt; erah[14]=KB_SLF_Rah;
      eb[15]=KB_TPF_B; eh[15]=KB_TPF_H; ean[15]=KB_TPF_An; eaus[15]=KB_TPF_Aus; etx[15]=KB_TPF_Txt; erah[15]=KB_TPF_Rah;
      eb[16]=KB_SLA_B;  eh[16]=KB_SLA_H;  ean[16]=KB_SLA_An;  eaus[16]=KB_SLA_Aus;  etx[16]=KB_SLA_Txt;  erah[16]=KB_SLA_Rah;
      eb[17]=KB_TPFA_B; eh[17]=KB_TPFA_H; ean[17]=KB_TPFA_An; eaus[17]=KB_TPFA_Aus; etx[17]=KB_TPFA_Txt; erah[17]=KB_TPFA_Rah;

      int bw = Kopf_KnopfB; if(bw < 16) bw = 16;
      int bh = Kopf_KnopfH; if(bh < 10) bh = 10;

      //--- Gesamtbreite aus den EINZELNEN Breiten, damit die Leiste
      //--- auch bei abweichenden Massen rechts sauber abschliesst.
      int anz = 0, gesamt = 0;
      for(int k = 0; k < 18; k++)
        {
         if(!zeig[k]) continue;
         anz++;
         gesamt += Wahl(eb[k], bw) + 2;
        }

      //--- Rechte Kante der Kopfleiste genau dort, wo auch der
      //--- CLOSE-Knopf endet.
      int rechts = X() + PanelBreite() - 2 * RandI();
      int x = rechts - gesamt;
      int rand = Kopf_RandOben; if(rand < 0) rand = 0;
      int y = PanelOben() + rand;
      if(Dashboard_Kaesten) y = KopfY();   // V.52: eigene Reihe unter dem Titel

      //--- V.44: ON | A | EMA | VW | SIG | L | RR | L2BE | A2BE | L-TP | A-TP
      //---        | L-SL | L-TP-frei | X | S | [-]
      //--- Mit Kopf_Reihen 2 oder 3 werden sie auf mehrere Reihen verteilt,
      //--- rechtsbuendig wie im Manager V.241.
      int folgeK[18] = {0, 9, 1, 2, 3, 4, 5, 10, 11, 12, 13, 14, 15, 16, 17, 6, 7, 8};
      int sicht[18];
      ArrayInitialize(sicht, 0);
      int anzS = 0;
      for(int q = 0; q < 18; q++)
        {
         int i = folgeK[q];
         if(!zeig[i]) { ObjectDelete(0, WW_PRE + namen[i]); continue; }
         sicht[anzS] = i; anzS++;
        }
      int reihen = Kopf_Reihen; if(reihen < 1) reihen = 1; if(reihen > 3) reihen = 3;
      int proReihe = (anzS + reihen - 1) / reihen; if(proReihe < 1) proReihe = 1;
      int maxBreite = 0;
      int idx = 0;
      int yR  = y;
      for(int r = 0; r < reihen && idx < anzS; r++)
        {
         int bis = idx + proReihe; if(bis > anzS) bis = anzS;
         int breiteR = 0;
         for(int c = idx; c < bis; c++) breiteR += Wahl(eb[sicht[c]], bw) + 2;
         if(breiteR > maxBreite) maxBreite = breiteR;
         int xR = rechts - breiteR;
         if(Dashboard_Kaesten) xR = PanelMitte() - breiteR / 2;   // V.52: mittig
         int hoeheR = bh;
         for(int c2 = idx; c2 < bis; c2++)
           {
            int i2 = sicht[c2];
            color hg = (anAus[i2] ? WahlF(ean[i2], Farbe_KopfKnopfAn)
                                  : WahlF(eaus[i2], Farbe_KopfKnopfAus));
            if(namen[i2] == "K_X" && FarbeLeer(eaus[i2]) && FarbeLeer(ean[i2])) hg = C'120,40,40';
            //--- V.44: freigegebene Linie leuchtet gelb, fixiert gruen.
            if((namen[i2] == "K_SLF" || namen[i2] == "K_TPF" ||
                namen[i2] == "K_SLA" || namen[i2] == "K_TPFA") && !anAus[i2]
               && FarbeLeer(eaus[i2])) hg = Farbe_Warnung;
            int ib = Wahl(eb[i2], bw);
            int ih = Wahl(eh[i2], bh);
            if(ih > hoeheR) hoeheR = ih;
            Btn(namen[i2], xR, yR, ib, ih, txt[i2],
                hg, WahlF(etx[i2], clrWhite), erah[i2]);
            xR += ib + 2;
           }
         yR += hoeheR + 2;
         idx = bis;
        }
      //--- V.43: fuer Dashboard_BreiteAuto - so breit ist die laengste Reihe.
      m_kopfBreite = maxBreite;
      m_sichtbar = merkK;
     }

   //--- Alles ausser Titel, Kopfleiste, Hintergrund und den
   //--- Chartlinien entfernen. Fuer das Einklappen.
   void RaeumeInhalt()
     {
      for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
        {
         string nm = ObjectName(0, i);
         if(StringFind(nm, WW_PRE) != 0) continue;
         string rest = StringSubstr(nm, StringLen(WW_PRE));
         if(rest == "BG" || StringFind(rest, "TITLE") == 0) continue;   // V.52: auch TITLEK/TITLEL/TITLER
         if(StringFind(rest, "K_")   == 0)     continue;
         if(StringFind(rest, "EMA_") == 0)     continue;
         if(StringFind(rest, "VWP_") == 0)     continue;
         if(rest == "PVH" || rest == "PVT")    continue;
         ObjectDelete(0, nm);
        }
     }

   //--- Stufen- und Aktionsknoepfe anlegen.
   void BaueKnoepfe()
     {
      int bw = KnopfBreite();
      int bh = KnopfH();
      int lu = KnopfLuecke();
      int sp = KnopfSpalten();
      //--- Der Block beginnt mit dem eingestellten Abstand UNTER der
      //--- Trennlinie; derselbe Abstand bleibt darunter stehen.
      int y0 = Y(ZeileStufenStart()) + BlockAbstand();
      int x0 = ReiheStartX(sp * bw + (sp - 1) * lu);
      int fs = Dashboard_StufenGroesse;
      if(fs < 5) fs = 5;

      //--- Zugeklappt werden die Knoepfe ausgeblendet, nicht geloescht -
      //--- beim Aufklappen stehen sie sofort wieder da.
      bool merkS = m_sichtbar;
      m_sichtbar = !g_zuBlock[6];

      //--- LEITER-KNOEPFE: eine Reihe ueber den Stufen, ein Knopf je Leiter.
      //--- L2-S4 = Leiter 2, Stufe 4 (die laufende bzw. die naechste).
      //--- Gruen = Position offen, rot = Defizit offen, grau = frei.
      //--- Die angezeigte Leiter traegt einen weissen Rahmen.
      int anzL = SlotsAktiv();
      if(anzL > 1 && Leiter_Knoepfe_Zeigen)
        {
         //--- V.36: mit Richtung, L3-S1-SHORT, in der Schrift der Knoepfe unten.
         //--- Passt nicht alles in eine Reihe, geht es in die naechste -
         //--- gekuerzt wird nichts.
         int proL   = LeiterProReihe();
         int reihenL= LeiterReihen();
         int lfs    = LeiterSchrift();
         int noetL  = LeiterKnopfNoetig();
         int lb = (PanelBreite() - 2 * RandI() - (proL - 1) * lu) / proL;
         if(lb > bw)    lb = bw;
         if(lb < noetL) lb = noetL;
         for(int l = 0; l < WW_MAX_SLOTS; l++)
           {
            string nL = "LKN" + IntegerToString(l + 1);
            if(l >= anzL) { ObjectDelete(0, WW_PRE + nL); continue; }
            int rL   = l / proL;
            int spL  = l % proL;
            int rest = anzL - rL * proL;
            int inR  = (rest < proL ? rest : proL);
            int xl   = ReiheStartX(inR * lb + (inR - 1) * lu) + spL * (lb + lu);
            int yl   = y0 + rL * (bh + lu);
            bool   offen = false;
            int    stL   = 0;
            double defL  = 0.0;
            LeiterKurz(l, offen, stL, defL);
            int typL = (offen ? LeiterOffenTyp(l) : -1);
            color hgL = C'60,60,60';
            if(offen)           hgL = C'0,120,60';
            else if(defL > 0.0) hgL = C'150,40,40';
            color raL = (l == g_slotAnzeige ? clrWhite : clrNONE);
            Btn(nL, xl, yl, lb, bh,
                StringConcatenate("-L", IntegerToString(l + 1), "-S", IntegerToString(stL),
                                  (typL >= 0 ? "-" + RichtungTxt(typL) : ""), "-"),
                hgL, clrWhite, raL, lfs);
           }
         y0 += reihenL * (bh + lu);
        }
      else
        {
         for(int l2 = 0; l2 < WW_MAX_SLOTS; l2++)
            ObjectDelete(0, WW_PRE + "LKN" + IntegerToString(l2 + 1));
        }

      //--- STUFENKNOEPFE mit Einsatz UND Gewinn: 1:8.82/17.64.
      int dez = (Stufen_Knopf_Zahlen == KZ_GANZ ? 0 : 2);
      for(int i = 1; i <= WW_MAX_STUFEN; i++)
        {
         string n = "ST" + IntegerToString(i);
         if(i > g_stufenN) { ObjectDelete(0, WW_PRE + n); continue; }

         int reihe = (i - 1) / sp;
         int spalte= (i - 1) % sp;
         int x = x0 + spalte * (bw + lu);
         int y = y0 + reihe * (bh + lu);

         color hg = (i == g_aktStufe ? Farbe_StufeAn : Farbe_StufeAus);
         //--- V.46: im Automatikmodus bleiben die Knoepfe gesperrt, die AKTIVE
         //--- Stufe leuchtet aber weiter - sonst sieht man nicht, wo die
         //--- Leiter gerade steht.
         if(HandelsModus == TM_AUTO)
            hg = (i == g_aktStufe ? WahlF(Farbe_StufeAnAuto, Farbe_StufeAn) : Farbe_Gesperrt);

         double b = Leiter.Betrag(i);
         Btn(n, x, y, bw, bh,
             StringConcatenate(IntegerToString(i), ":", DoubleToString(b, dez),
                               "/", DoubleToString(b * g_rWert, dez)),
             hg, Farbe_Wert, clrNONE, fs);
        }

      m_sichtbar = merkS;
      BaueAktionen(bw, bh, lu, x0);
     }

   //--- Breite, die eine Knopfbeschriftung braucht: rund 7 Pixel je Zeichen
   //--- plus Luft an beiden Seiten.
   int KnopfTextBreite(string t) { return StringLen(t) * 7 + 14; }

   //--- Die beiden unteren Knopfreihen. Jeder Knopf darf eigene Masse
   //--- tragen, deshalb laeuft x aufsummierend statt ueber i * Breite.
   void BaueAktionen(int bw, int bh, int lu, int x0)
     {
      bool frei   = (HandelsModus == TM_MANUELL && !g_pause);
      bool weicht = (g_aktStufe != g_logischeStufe);
      //--- Unterer Bereich zugeklappt: die Knoepfe ausblenden.
      bool merkA = m_sichtbar;
      m_sichtbar = !g_zuBlock[9];

      string nm[9];
      string tx[9];
      color  hg[9];
      color  tf[9];
      int    eb[9];
      int    eh[9];
      color  er[9];

      nm[0] = "BUY";   tx[0] = "BUY";
      hg[0] = WahlF(KA_BUY_F, (frei ? Farbe_Buy : Farbe_Gesperrt));
      tf[0] = WahlF(KA_BUY_T, clrWhite);   eb[0] = KA_BUY_B;   eh[0] = KA_BUY_H;   er[0] = KA_BUY_R;

      nm[1] = "SELL";  tx[1] = "SELL";
      hg[1] = WahlF(KA_SELL_F, (frei ? Farbe_Sell : Farbe_Gesperrt));
      tf[1] = WahlF(KA_SELL_T, clrWhite);  eb[1] = KA_SELL_B;  eh[1] = KA_SELL_H;  er[1] = KA_SELL_R;

      nm[2] = "MODE";  tx[2] = (HandelsModus == TM_MANUELL ? "MAN" : "AUTO");
      hg[2] = WahlF(KA_MODE_F, C'60,60,60');
      tf[2] = WahlF(KA_MODE_T, clrWhite);  eb[2] = KA_MODE_B;  eh[2] = KA_MODE_H;  er[2] = KA_MODE_R;

      nm[3] = "PAUSE"; tx[3] = (g_pause ? "WEITER" : "PAUSE");
      hg[3] = WahlF(KA_PAUSE_F, (g_pause ? Farbe_Warnung : C'60,60,60'));
      tf[3] = WahlF(KA_PAUSE_T, (g_pause ? clrBlack : clrWhite));
      eb[3] = KA_PAUSE_B; eh[3] = KA_PAUSE_H; er[3] = KA_PAUSE_R;

      nm[4] = "CLOSE"; tx[4] = "CLOSE";
      hg[4] = WahlF(KA_CLOSE_F, C'120,40,40');
      tf[4] = WahlF(KA_CLOSE_T, clrWhite); eb[4] = KA_CLOSE_B; eh[4] = KA_CLOSE_H; er[4] = KA_CLOSE_R;

      nm[5] = "RESET"; tx[5] = "RESET";
      hg[5] = WahlF(KA_RESET_F, C'60,60,60');
      tf[5] = WahlF(KA_RESET_T, clrWhite); eb[5] = KA_RESET_B; eh[5] = KA_RESET_H; er[5] = KA_RESET_R;

      //--- Setzt die Stufe zurueck auf das, was die Leiter rechnet.
      //--- Faellt auf, wenn beide auseinanderlaufen: dann leuchtet er.
      nm[6] = "TOLOG"; tx[6] = StringConcatenate("-> ", IntegerToString(g_logischeStufe));
      hg[6] = WahlF(KA_TOLOG_F, (weicht ? Farbe_Warnung : C'60,60,60'));
      tf[6] = WahlF(KA_TOLOG_T, (weicht ? clrBlack : clrWhite));
      eb[6] = KA_TOLOG_B; eh[6] = KA_TOLOG_H; er[6] = KA_TOLOG_R;

      //--- Umschalter der angezeigten Leiter. Steht nur da, wenn es
      //--- ueberhaupt mehr als eine gibt.
      //--- RESET ALL: alle Leitern und die Statistik. RESET daneben setzt
      //--- seit V.30 nur noch die angezeigte Leiter zurueck.
      nm[7] = "RSTALL"; tx[7] = "RESET ALL";
      hg[7] = WahlF(KA_RSTALL_F, C'90,40,40');
      tf[7] = WahlF(KA_RSTALL_T, clrWhite);
      eb[7] = (KA_RSTALL_B > 0 ? KA_RSTALL_B : (int)MathMax(bw, KnopfTextBreite(tx[7])));
      eh[7] = KA_RSTALL_H; er[7] = KA_RSTALL_R;

      nm[8] = "SLOT";
      tx[8] = StringConcatenate("Leiter ", IntegerToString(g_slotAnzeige + 1),
              "/", IntegerToString(SlotsAktiv()));
      hg[8] = (SlotsAktiv() > 1 ? C'60,60,60' : Farbe_Gesperrt);
      tf[8] = clrWhite;
      eb[8] = (int)MathMax(bw, KnopfTextBreite(tx[8])); eh[8] = 0; er[8] = clrNONE;

      //--- ORDER-ART: eine schmale Reihe ueber BUY und SELL. Der
      //--- leuchtende Knopf sagt, WOMIT der naechste Druck eroeffnet.
      //--- MT4 kann in einer MessageBox nur drei Knoepfe, darum steht die
      //--- Wahl hier und nicht als vierte Antwort in der Rueckfrage.
      int i;
      int ya = Y(ZeileAktionen()) + BlockAbstand();
      if(Order_Knoepfe_Zeigen)
        {
         int anzO = (Order_Knopf_K_Zeigen ? 3 : 2);
         int ob   = (Order_Knopf_Text == OKT_KURZ
                     ? (Order_Knopf_B > 16 ? Order_Knopf_B : 16) : bw);
         int xo   = ReiheStartX(anzO * ob + (anzO - 1) * lu);
         string onm[3] = {"ORDM", "ORDL", "ORDK"};
         string otx[3];
         otx[0] = (Order_Knopf_Text == OKT_KURZ ? "M" : "MARKET");
         otx[1] = (Order_Knopf_Text == OKT_KURZ ? "L" : "LIMIT");
         otx[2] = (Order_Knopf_Text == OKT_KURZ ? "K" : "KERZE");
         for(int o = 0; o < 3; o++)
           {
            if(o >= anzO) { ObjectDelete(0, WW_PRE + onm[o]); continue; }
            bool anO = (g_orderArt == o + 1);
            Btn(onm[o], xo, ya, ob, bh, otx[o],
                (anO ? Farbe_KopfKnopfAn : Farbe_KopfKnopfAus), clrWhite,
                (anO ? clrWhite : clrNONE));
            xo += ob + lu;
           }
         ya += KnopfAbstand();
        }
      else
        {
         ObjectDelete(0, WW_PRE + "ORDM");
         ObjectDelete(0, WW_PRE + "ORDL");
         ObjectDelete(0, WW_PRE + "ORDK");
        }

      //--- Erste Reihe: BUY bis CLOSE, mittig wie die Stufenknoepfe.
      int breit = 0;
      for(i = 0; i < 5; i++) breit += Wahl(eb[i], bw);
      breit += 4 * lu;
      int x  = ReiheStartX(breit);
      for(i = 0; i < 5; i++)
        {
         int ib = Wahl(eb[i], bw);
         Btn(nm[i], x, ya, ib, Wahl(eh[i], bh), tx[i], hg[i], tf[i], er[i]);
         x += ib + lu;
        }

      //--- Zweite Reihe: RESET und der Knopf auf die logische Stufe.
      //--- Sie beginnt links buendig mit der Reihe darueber.
      int y2 = ya + KnopfAbstand();
      x = x0;
      //--- Reihenfolge: RESET | RESET ALL | -> N | Leiter 1/5
      int reihe2[4] = {5, 7, 6, 8};
      bool mitUmsch = (SlotsAktiv() > 1 && Leiter_Umschalter_Zeigen);
      int anz2 = (mitUmsch ? 4 : 3);
      if(!mitUmsch) ObjectDelete(0, WW_PRE + "SLOT");
      for(int r2 = 0; r2 < anz2; r2++)
        {
         i = reihe2[r2];
         int ib = Wahl(eb[i], bw);
         Btn(nm[i], x, y2, ib, Wahl(eh[i], bh), tx[i], hg[i], tf[i], er[i]);
         x += ib + lu;
        }
      m_sichtbar = merkA;
     }

   //--- Knopfmasse. Bis V.7 hingen die Knopfreihen am Textzeilen-Raster
   //--- (2 Zeilen a 14 px = 28 px Pitch). Bei 18 px Knopfhoehe blieben
   //--- senkrecht 10 px Luft, waagerecht aber nur 4 - das sah schief aus.
   //--- Jetzt bestimmt EINE Luecke beide Richtungen.
   int KnopfH()
     {
      int h = Dashboard_KnopfH;
      if(h < 10) h = 10;
      return h;
     }
   int KnopfLuecke()
     {
      int l = Dashboard_KnopfLuecke;
      if(l < 0)  l = 0;
      if(l > 40) l = 40;
      return l;
     }
   //--- Abstand von Reihe zu Reihe = Knopfhoehe plus Luecke.
   int KnopfAbstand() { return KnopfH() + KnopfLuecke(); }
   //--- Wieviele Knoepfe nebeneinander?
   int KnopfSpalten()
     {
      int k = Dashboard_KnopfSpalten;
      if(k < 1)  k = 1;
      if(k > 10) k = 10;
      return k;
     }
   //--- Breite eines Stufenknopfes, so dass die ganze Reihe genau
   //--- zwischen die beiden Innenraender passt.
   int KnopfBreite()
     {
      int sp = KnopfSpalten();
      int b  = (PanelBreite() - 2 * RandI() - (sp - 1) * KnopfLuecke()) / sp;
      if(b < 20) b = 20;
      return b;
     }
   //--- Eine Knopfreihe mittig setzen. Uebergeben wird ihre Gesamtbreite.
   int ReiheStartX(int reihenBreite)
     {
      int rest = PanelBreite() - reihenBreite;
      if(rest < 0) rest = 0;
      return PanelLinks() + rest / 2;
     }
   //--- Luft ueber UND unter dem Knopfblock.
   int BlockAbstand()
     {
      int a = Dashboard_BlockAbstand;
      if(a < 0)  a = 0;
      if(a > 40) a = 40;
      return a;
     }
   //--- Echte Hoehe des Blocks. Hinter der letzten Reihe kommt KEINE
   //--- Luecke mehr - genau das hatte V.11 mitgerechnet.
   //--- V.36: Schrift der Leiter-Knoepfe - ab Werk wie die Knoepfe unten.
   int LeiterSchrift()
     {
      int g = (Dashboard_LeiterGroesse > 0 ? Dashboard_LeiterGroesse : Dashboard_Groesse);
      if(g < 5) g = 5;
      return g;
     }
   //--- Die LAENGSTE moegliche Beschriftung, z.B. L10-S10-SHORT. Gemessen
   //--- wird sie statt der gerade angezeigten - so bleibt die Aufteilung
   //--- stehen, auch wenn Positionen auf- und zugehen.
   string LeiterMuster()
     {
      return StringConcatenate("-L", IntegerToString(SlotsAktiv()), "-S", IntegerToString(g_stufenN), "-",
                               (Text_Richtung == TR_BUYSELL ? "SELL" : "SHORT"), "-");
     }
   int LeiterKnopfNoetig() { return (int)MathCeil(TextPxG(LeiterMuster(), LeiterSchrift())) + 12; }
   //--- Wieviele Leiter-Knoepfe in eine Reihe passen.
   int LeiterProReiheMessen()
     {
      int anzL = SlotsAktiv();
      if(anzL < 1) return 1;
      int lu    = KnopfLuecke();
      int platz = PanelBreite() - 2 * RandI();
      int pro   = (platz + lu) / (LeiterKnopfNoetig() + lu);
      if(pro < 1)    pro = 1;
      if(pro > anzL) pro = anzL;
      return pro;
     }
   int LeiterProReihe() { return (m_leiterPro > 0 ? m_leiterPro : LeiterProReiheMessen()); }
   //--- Wieviele Reihen die Leiter-Knoepfe brauchen. 0 = keine.
   int LeiterReihen()
     {
      int anzL = SlotsAktiv();
      if(anzL <= 1 || !Leiter_Knoepfe_Zeigen) return 0;
      int pro = LeiterProReihe();
      return (anzL + pro - 1) / pro;
     }
   int BlockHoehe()
     {
      //--- Zugeklappt braucht der Block gar keine Hoehe. BlockZeilen()
      //--- liefert dann eine Zeile fuer die Luft, mehr nicht.
      if(g_zuBlock[6]) return 0;
      //--- Bei mehreren Leitern kommt die Reihe der Leiter-Knoepfe dazu.
      int r = StufenZeilen() + LeiterReihen();
      if(r < 1) r = 1;
      return r * KnopfH() + (r - 1) * KnopfLuecke();
     }
   //--- Wieviele Textzeilen der Block belegt, aufgerundet.
   int BlockZeilen()
     {
      //--- V.51 (SPEC 225): zugeklappt KEINE Zeile. Bis V.50 blieb durch die
      //--- Aufrundung von 2 x BlockAbstand eine leere Zeile unter STAGES.
      if(g_zuBlock[6]) return 0;
      int noetig = BlockHoehe() + 2 * BlockAbstand();
      int lh = LH();
      return (noetig + lh - 1) / lh;
     }
   //--- Der Ueberschuss der Aufrundung. Er wird unten weggenommen.
   int Versatz() { if(g_zuBlock[6]) return 0; return BlockZeilen() * LH() - (BlockHoehe() + 2 * BlockAbstand()); }
   //--- Unterkante des letzten Knopfes. Basis der automatischen Hoehe.
   int UnterKante()
     {
      //--- Unterer Bereich zugeklappt: das Panel endet mit seiner Trennlinie.
      if(g_zuBlock[9]) return Y(ZeileAktionen()) - 2;
      //--- Seit V.32 kann eine dritte Reihe daruebersitzen: M / L / K.
      int extra = (Order_Knoepfe_Zeigen ? KnopfAbstand() : 0);
      return Y(ZeileAktionen()) + BlockAbstand() + extra + KnopfAbstand() + KnopfH();
     }
   int PanelHoehe()
     {
      //--- Eingeklappt bleibt nur die Titelzeile mit der Kopfleiste.
      //--- Eingeklappt: Knopfhoehe plus oben und unten derselbe Rand.
      if(g_minimiert && Dashboard_Kaesten) return KopfY() + KopfReihenH() + Kopf_RandOben - PanelOben();   // V.52
      if(g_minimiert) return Kopf_KnopfH + 2 * Kopf_RandOben;
      if(!Dashboard_AutoHoehe) return Dashboard_Hoehe;
      int h = UnterKante() - (Dashboard_Y - 4) + 12;
      if(h < 100) h = 100;
      return h;
     }

   //--- Zeilennummern der beweglichen Bloecke.
   //--- WO der Knopfblock und die Aktionsreihe sitzen.
   //---
   //--- Bis V.12 standen hier feste Zahlen: 33 Zeilen ueber dem Block,
   //--- 12 darunter. Das ging genau so lange gut, wie die Zahl der
   //--- Textzeilen unveraendert blieb. In V.12 kamen oben vier Zeilen
   //--- dazu (R:R echt, Win Trades, DAILY GOALS mit zwei Zeilen) und
   //--- unten drei (Events, EA-Start, Sitzung) - die Zahlen aber nicht.
   //--- Ergebnis: DAILY GOALS lag auf den Stufenknoepfen und die
   //--- Statuszeile auf BUY.
   //---
   //--- Jetzt ZAEHLT Zeichne() beim Durchlauf mit und traegt die
   //--- Werte hier ein. Damit kann keine neue Zeile mehr etwas
   //--- ueberschreiben, egal wieviele dazukommen.
   int ZeileStufenStart() { return m_zStufen; }
   int ZeileNachStufen()  { return ZeileStufenStart() + BlockZeilen(); }
   int ZeileAktionen()    { return m_zAktion; }

   //--- Alle Werte auffrischen.
   void Zeichne()
     {
      if(!Dashboard_An) return;
      if(g_minimiert)  { BaueKopf(); TitelZeichnen(); return; }

      int z = 0;
      m_sichtbar = true;
      m_sepAnz   = 0;   // V.52: Kasten-Zeilen neu sammeln
      m_maxEnde1 = 0;
      m_alW2     = 0;
      m_alW3     = 0;
      m_maxRechts = 0;
      m_maxLab1  = 0;
      m_maxLab2  = 0;
      //--- Einmal je Zeichnen messen - BlockHoehe() haengt daran, und die
      //--- wird bei jeder Zeile unter dem Knopfblock gebraucht.
      m_leiterPro = LeiterProReiheMessen();
      double atrP  = Markt.ATR_Pips();
      double slD   = Markt.SL_Distanz(OP_BUY);
      double tpD   = Markt.TP_Distanz(slD);
      double pip   = Sym.PipSize();
      double floating = Handel.FloatingPL_Leiter();

      //--- KOPF: Ueberschrift, direkt darunter die Trennlinie wie in V.11
      //--- und V.26. Der Schalter von Block 0 sitzt eine Zeile tiefer rechts
      //--- in der Date/Time-Zeile - auf der Trennlinie stiess er an den
      //--- Einklapp-Knopf, und V.27 bis V.29 brauchten eine Leerzeile.
      TitelZeichnen();
      z = 1;
      //--- V.51: Im Kasten-Stil keine Linie unter dem Titel - der Kasten
      //--- reicht in diese Zeile hinein. Die Zeile bleibt als Luft stehen.
      if(!Dashboard_Kaesten) Sep("SEP0", z, "", -1);
      else for(int k0 = 0; k0 < 4; k0++) ObjectDelete(0, WW_PRE + "SEP0R" + IntegerToString(k0));
      z++;
      Schalter(0, z);
      m_sichtbar = !g_zuBlock[0];

      //--- Die Date/Time-Zeile klappt MIT Block 0 zu, behaelt aber ihre
      //--- Zeile: sonst laege der Schalter von Block 0 auf dem von Block 1.
      //--- V.32 hatte sie dauerhaft sichtbar gemacht, um den Freiraum zu
      //--- fuellen - der Nutzer will Datum und Uhrzeit aber mit zuklappen
      //--- koennen, darum ist das in V.33 wieder wie in V.31. Die eine
      //--- leere Zeile ist der Preis fuer den Schalter.
      Paar("DATE", "-Date:", TimeToString(TimeCurrent(), TIME_DATE), Farbe_Wert,
           "TIME", "|-Time:", TimeToString(TimeCurrent(), TIME_MINUTES) + UhrVersatzText(),
           Farbe_Wert, z); z++;
      Paar("BRK", "-Broker:", AccountCompany(), Farbe_Wert,
           "CUR", "|-Currency:", AccountCurrency(), Farbe_Wert, z); Vor(z);
      Paar("BAL", "-Balance:", Geld(AccountBalance()), Farbe_Wert,
           "LEV", "|-Leverage:", "1:" + IntegerToString(AccountLeverage()), Farbe_Wert, z); Vor(z);
      Paar("EQU", "-Equity:", Geld(AccountEquity()), Farbe_Wert,
           "FRE", "|-Free:", Geld(AccountFreeMargin()), Farbe_Wert, z); Vor(z);
      //--- Symbol und Magic gehoeren in den Kopf, nicht zwischen die Modi.
      //--- Die Magic der ANGEZEIGTEN Leiter, dazu Nummer und der ganze
      //--- Bereich - sonst sieht man nicht, was "alles schliessen" trifft.
      string magTxt = IntegerToString(g_magicAkt);
      if(SlotsAktiv() > 1)
         magTxt = StringConcatenate(magTxt, "-(L-",
                  IntegerToString(g_slotAnzeige + 1), "=",
                  IntegerToString(SlotMagic(0)), "-",
                  IntegerToString(SlotMagic(SlotsAktiv() - 1)), ")");
      Paar("SYM", "-Symbol:", g_sym, Farbe_Wert,
           "MAG", "|-Magic:", magTxt, Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP1", z, "SETTINGS", 1); z++;
      m_sichtbar = !g_zuBlock[1];

      //--- Einstellungen, jede mit ihrer Nummer
      Paar("MOD", "-Handel:", StringConcatenate(TxtHandel(),
                              (g_handelAn ? "" : Text_ModTrenner + "[AUS]")),
           (!g_handelAn ? Farbe_Minus
                        : (HandelsModus == TM_MANUELL ? Farbe_Plus : Farbe_Warnung)),
           "SPR", "|-Spread:", TxtSpread(), SpreadFarbe(), z); Vor(z);
      //--- V.42: Spread des Tages als eigene Zeile. Ohne zweite Spalte - sie
      //--- schiebt die zweite Spalte der anderen Zeilen nicht nach rechts.
      if(Dashboard_SpreadTag_Zeigen)
        {
         Paar("SPT", "-Spread-Tag:", TxtSpreadTag(), Farbe_Wert, "", "", "", Farbe_Wert, z); Vor(z);
        }
      else
        {
         ObjectDelete(0, WW_PRE + "SPTL");
         ObjectDelete(0, WW_PRE + "SPTV");
        }
      Paar("AUT", "-Auto:", TxtAuto(), Farbe_Wert,
           "SER", "|-Serie:", IntegerToString(g_verlusteSerie),
           (g_verlusteSerie > 0 ? Farbe_Minus : Farbe_Wert), z); Vor(z);
      Paar("TPM", "-Waechter:", TxtTP(), Farbe_Wert,
           "PUF", "|-Puffer:", TxtPuffer(), Farbe_Wert, z); Vor(z);
      Paar("ZYK", "-Zyk-Ende:", TxtZyklus(), Farbe_Wert,
           "MLR", "|-Min-Lot:", TxtMinLot(), Farbe_Wert, z); Vor(z);
      //--- Richtung der Automatik und was als naechstes ansteht. Im
      //--- Handmodus steht rechts ein Strich - dort entscheidest du.
      Paar("ARI", "-Richtung:", TxtRichtung(),
           (HandelsModus == TM_AUTO ? Farbe_Wert : Farbe_Trenner),
           "ANX", "|-naechster:", TxtNaechster(), FarbeNaechster(), z); Vor(z);
      //--- Einstiegsart und der Stand der schwebenden Auftraege.
      Paar("EAR", "-Einstieg:", TxtEinstieg(), Farbe_Wert,
           "PVT", "|-Pivot:", TxtPivot(), FarbePivot(), z); Vor(z);
      //--- V.45: Worauf die Automatik gerade wartet. Im Handmodus steht hier
      //--- nur, dass sie aus ist.
      Paar("ASTA", "-Auto-Status:", TxtAutoStatus(), AutoStatusFarbe(),
           "", "", "", Farbe_Wert, z); Vor(z);
      //--- WOMIT die Knoepfe BUY und SELL eroeffnen. Steht mit ihrer
      //--- Nummer da, wie jede andere Auswahl auch.
      Paar("OART", "-Order-Art:", StringConcatenate(OrderArtTxt(),
           (g_orderArt == OA_KERZE
            ? StringConcatenate(Text_ModTrenner, KerzenOpenTxt(), Text_ModTrenner, KerzenRestTxt())
            : "")),
           (g_orderArt == OA_MARKT ? Farbe_Wert : Farbe_Warnung),
           "", "", "", Farbe_Wert, z); Vor(z);
      //--- Was hinterlegt ist oder hinterlegt wuerde, mit KURSEN.
      Paar("AUF", "-Auftrag:", TxtAuftrag(), FarbeAuftrag(),
           "AST", "|-SL/TP:", TxtAuftragSLTP(), Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP2", z, "RISK", 2); z++;
      m_sichtbar = !g_zuBlock[2];

      //--- ATR und Stops
      string atrTxt = (ATR_An
         ? StringConcatenate(Pips(atrP), Text_ModTrenner, "(",
                             TxtTF(Markt.TF(ATR_Zeit)), ",",
                             IntegerToString(ATR_Periode), ")")
         : "aus");
      Paar("ATR", "-ATR:", atrTxt, (atrP > 0.0 ? Farbe_Wert : Farbe_Minus),
           "CHT", "|-Chart:", TxtTF(Period()), Farbe_Wert, z); Vor(z);
      //--- V.41: SL als Quelle=Pips=(Weg im Kurs), TP als Pips=(Weg im
      //--- Kurs)=(woraus er kommt). R:R mit "=" vor dem Prozentwert.
      Paar("SLD", "-SL:", StringConcatenate(Markt.SL_QuellText(), "=",
                          Pips(slD / pip), "=(", KursGeld(slD), ")"), Farbe_Wert,
           "TPD", "|-TP:", (TP_An
                  ? StringConcatenate(Pips(tpD / pip), "=(", KursGeld(tpD), ")=(", TxtTPHerkunft(), ")")
                  : "aus"), Farbe_Wert, z); Vor(z);
      Paar("RRV", "-R:R:", StringConcatenate(RKurz(), "=(", Proz(g_rWert * 100.0, 0), ")"), Farbe_Wert,
           "FAK", "|-Stufen-Faktor:", ZahlKurz(g_faktor, Dashboard_FaktorDez), Farbe_Wert, z); Vor(z);
      //--- Was der TP WIRKLICH holt, gemessen an der SL-Strecke. Bei
      //--- TP-Quelle 1 ist das immer das R:R der Leiter; bei 2 und 3
      //--- kann es auseinanderlaufen. Gelb, sobald es abweicht.
      double rrEcht = (slD > 0.0 ? tpD / slD : 0.0);
      bool   rrWeit = (rrEcht > 0.0 && MathAbs(rrEcht - g_rWert) > 0.01);
      Paar("RRE", "-R:R echt:", (rrEcht > 0.0
                  ? StringConcatenate("1:", ZahlKurz(rrEcht, 2)) : "-"),
           (rrWeit ? Farbe_Warnung : Farbe_Wert),
           "TPQ", "|-TP-Quelle:", TxtTPQuelle(), Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP3", z, "LADDER", 3); z++;
      m_sichtbar = !g_zuBlock[3];

      //--- LEITER. Das Kapital traegt seine Quelle mit und wird rot, wenn
      //--- die Leitern zusammen mehr riskieren als das Konto.
      string warnKap = KapitalWarnung();
      bool   kapOK   = (Leiter.KapitalReicht() && warnKap == "");
      Paar("LQ", "-Quelle:", TxtLeiterQuelle(), Farbe_Wert,
           "KAP", "|-Init.Cap.:", StringConcatenate(Geld(Leiter.KapitalBasis()), Text_ModTrenner, "(",
                  (Kapital_Quelle == KQ_KONTO ? "Konto" : "fest"), ")"),
           (kapOK ? Farbe_Wert : Farbe_Minus), z); Vor(z);
      //--- Mindestkapital: die Zahl, die im Manager hinter Initial
      //--- Capital steht. Faellt Stufe 1 darunter, wird beides rot.
      Paar("MIN", "-Min.Kapital:", Geld(Leiter.MindestKapital()),
           (Leiter.KapitalReicht() ? Farbe_Wert : Farbe_Minus),
           "ST1", "|-Stufe 1:", Geld(Leiter.Betrag(1)),
           (Leiter.KapitalReicht() ? Farbe_Wert : Farbe_Minus), z); Vor(z);
      Paar("STN", "-Total Trades:", IntegerToString(g_stufenN), Farbe_Wert,
           "SUM", "|-Summe:", Geld(Leiter.Summe()), Farbe_Wert, z); Vor(z);
      //--- V.43: Passt die oberste Stufe noch unter das Broker-Maximum an
      //--- Lot? Und wieviel Kapital laesst sich ueberhaupt umsetzen?
      Paar("LGR", "-Lot-Grenze:", TxtLotGrenze(), ((LotGrenzeStufe() > 0 || Stufe1UnterMinLot()) ? Farbe_Minus : Farbe_Wert),
           "AKP", "|-Aktiv-Kapital:", TxtAktivKapital(),
           (LotGrenzeStufe() > 0 ? Farbe_Warnung : Farbe_Wert), z); Vor(z);
      //--- WIN TRADES und die daraus folgende Mindest-Trefferquote,
      //--- genau wie im Blatt: 1 Treffer auf 10 Stufen = 10 % W/R.
      Paar("WTR", "-Win Trades:", IntegerToString((int)Leiter.WinTrades()), Farbe_Wert,
           "MWR", "|-Min. W/R:", Proz(Leiter.MinWinratePct()), Farbe_Wert, z); Vor(z);
      Paar("DGA", "-Durchgang:", StringConcatenate(IntegerToString(g_durchgang),
                              Text_ModTrenner, "(", IntegerToString(g_zyklusTrades),
                              "-Stufen durch)"),
           Farbe_Wert,
           "DGF", "|-fertig:", IntegerToString(g_durchgAbg), Farbe_Wert, z); Vor(z);
      //--- Welche Leiter hier gezeigt wird, ihre Richtungssperre und seit
      //--- wann ihr Durchgang laeuft. Bei mehreren Leitern gelb.
      Paar("LEI", "-Leiter:", TxtSlot(), (SlotsAktiv() > 1 ? Farbe_Warnung : Farbe_Wert),
           "SEI", "|-seit:", TxtSeit(), Farbe_Wert, z); Vor(z);
      bool weichtAb = (g_aktStufe != g_logischeStufe);
      Paar("AKS", "-Stufe:", StringConcatenate(IntegerToString(g_aktStufe), " / ",
                             IntegerToString(g_stufenN)),
           (weichtAb ? Farbe_Warnung : Farbe_Plus),
           "RIS", "|-Risiko:", GeldV(-Leiter.Betrag(g_aktStufe)), Farbe_Warnung, z); Vor(z);
      //--- Was die Leiter selbst vorschlagen wuerde. Laeuft es
      //--- auseinander, weil von Hand geklickt wurde, steht es hier.
      Paar("LOG", "-logisch:", StringConcatenate(IntegerToString(g_logischeStufe),
                              (weichtAb ? Text_ModTrenner + "ABWEICHUNG" : "")),
           (weichtAb ? Farbe_Minus : Farbe_Wert),
           "LOR", "|-dessen Ris.:", GeldV(-Leiter.Betrag(g_logischeStufe)),
           (weichtAb ? Farbe_Minus : Farbe_Wert), z); Vor(z);
      //--- Zuletzt geschlossene Stufe mit Ergebnis, und welche Stufe VOR
      //--- der letzten Handaenderung aktiv war. Nach einem Fehlklick sieht
      //--- man so, wohin man zurueck muss.
      bool hatZu = (g_letztTicket > 0 && g_letztStufeZu > 0);
      Paar("ZUL", "-zuletzt:", (hatZu
                  ? StringConcatenate("L", IntegerToString(g_slotAkt + 1), Text_ModTrenner,
                    "S", IntegerToString(g_letztStufeZu), Text_ModTrenner,
                    (g_letztGewonnen ? "GEWONNEN" : "VERLOREN"), Text_ModTrenner,
                    "(", GeldV(g_letztIst), ")")
                  : "-"),
           (hatZu ? (g_letztGewonnen ? Farbe_Plus : Farbe_Minus) : Farbe_Wert),
           "VOR", "|-vorher:", (g_vorherStufe > 0
                  ? StringConcatenate(IntegerToString(g_vorherStufe), Text_ModTrenner, VorherWieText())
                  : "-"),
           (g_vorherStufe > 0 ? Farbe_Warnung : Farbe_Wert), z); Vor(z);
      Paar("FLG", "-Folge:", TxtFolge(), Farbe_Wert,
           "FRS", "|-Rueckfrage:", TxtFrageStufe(), Farbe_Wert, z); Vor(z);
      Paar("DEF", "-Defizit:", GeldV(-g_defizit),
           (g_defizit > 0.0 ? Farbe_Minus : Farbe_Wert),
           "ZIE", "|-Ziel:", GeldV(Maschine.ZielBetrag()), Farbe_Warnung, z); Vor(z);
      //--- Stufe, Lots und Geld zusammen: S4-0.03-L/-50.00-$
      int offenL = Handel.LeiterAnzahl();
      Paar("FLO", "-Schwebend:", StringConcatenate(
                  (offenL > 0 ? "S" + IntegerToString(StufeOffen()) + Text_ModTrenner : ""),
                  DoubleToString(Handel.OffeneLots(), 2), Text_ModTrenner, "L/", GeldV(floating)),
           GeldFarbe(floating),
           "ZPL", "|-Zyklus:", GeldV(g_zyklusPL), GeldFarbe(g_zyklusPL), z); Vor(z);
      //--- Der zuletzt BEENDETE Durchgang und alle zusammen. Bis V.29 stand
      //--- nach einem Treffer bei "-Zyklus:" nur noch die Null.
      Paar("ZYL", "-Zyklus letzt:", GeldV(g_zyklusLetzt), GeldFarbe(g_zyklusLetzt),
           "ZYS", "|-Zyklen ges.:", GeldV(g_zyklenSumme), GeldFarbe(g_zyklenSumme), z); Vor(z);
      //--- Kapital dieser Leiter: womit sie rechnet, wo sie nach einem
      //--- vollen Durchgang steht und wo sie gerade steht.
      double kapS = Leiter.KapitalBasis();
      double kapZ = Leiter.CapitalFinal();
      double kapJ = kapS + g_zyklusPL + floating;
      double pctJ = (kapS > 0.0 ? (kapJ - kapS) / kapS * 100.0 : 0.0);
      Paar("SKP", "-Startkapital:", Geld(kapS), Farbe_Wert,
           "ZKP", "|-Ziel:", StringConcatenate(Geld(kapZ), Text_ProzTrenner, "(",
                  ProzV(Leiter.AccountGainPct()), ")"), Farbe_Plus, z); Vor(z);
      Paar("JKP", "-Stand jetzt:", StringConcatenate(Geld(kapJ), Text_ProzTrenner, "(",
                  ProzV(pctJ), ")"), GeldFarbe(kapJ - kapS),
           "BZK", "|-bis Ziel:", GeldV(kapZ - kapJ), Farbe_Warnung, z); Vor(z);
      double freiPL = Handel.FloatingPL_Frei();
      Paar("FRL", Text_Restoffen, TxtFreilaeufer(),
           (g_freilaeufer > 0 ? Farbe_Warnung : Farbe_Wert),
           "FRP", "|-frei-P/L:", (g_freilaeufer > 0 ? GeldV(freiPL) : "-"),
           GeldFarbe(freiPL), z); Vor(z);
      Paar("DRF", "-Drift:", Proz(g_leiterDrift, 3),
           (g_leiterDrift > Leiter_MaxDriftPct ? Farbe_Minus : Farbe_Wert),
           "OFF", "|-offen:", StringConcatenate(IntegerToString(Handel.LeiterAnzahl()),
                              "+", IntegerToString(g_freilaeufer),
                              Text_ModTrenner, "frei"),
           Farbe_Wert, z); Vor(z);

      //--- ACTIVE LADDERS: eine Zeile je Leiter. Nur bei mehr als einer.
      if(SlotsAktiv() > 1)
        {
         m_sichtbar = true;
         Sep("SEPL", z, "ACTIVE LADDERS", 10); z++;
         m_sichtbar = !g_zuBlock[10];
         for(int al = 0; al < SlotsAktiv(); al++)
           {
            string alTxt = "";
            color  alFrb = Farbe_Wert;
            string szTxt = "";
            LeiterZeile(al, alTxt, alFrb, szTxt);
            Paar("AL" + IntegerToString(al), StringConcatenate("-Leiter ", IntegerToString(al + 1), ":"),
                 alTxt, alFrb,
                 "AZ" + IntegerToString(al), "|-Start/Ziel:", szTxt, Farbe_Wert, z); Vor(z);
           }
        }

      //--- Die Kennzahlen aus dem Manager-Sheet. Sie sagen, was ein
      //--- erfolgreicher Durchgang bringt - unabhaengig davon, auf
      //--- welcher Stufe der Treffer faellt.
      m_sichtbar = true;
      Sep("SEPZ", z, "SESSION TARGET", 4); z++;
      m_sichtbar = !g_zuBlock[4];
      Paar("CFI", "-Capital Final:", Geld(Leiter.CapitalFinal()), Farbe_Wert,
           "SLV", "|-Stop Loss:", StringConcatenate(Geld(Leiter.StopLossNiveau()),
                  Text_ProzTrenner, "(", Proz(Schutz_KapitalStop_Pct, 0), ")"), Farbe_Minus, z); Vor(z);
      //--- Win Profit traegt den Prozentwert gleich mit.
      Paar("WPR", "-Win Profit:",
           StringConcatenate(GeldV(Leiter.SessionGewinn()), Text_ProzTrenner,
                             "(", ProzV(Leiter.AccountGainPct()), ")"), Farbe_Plus,
           "MLL", "|-Max Loss:", IntegerToString(g_stufenN), Farbe_Minus, z); Vor(z);

      //--- DAILY GOALS aus dem Blatt, dazu der echte Stand aus der
      //--- Broker-Historie wie im Manager.
      m_sichtbar = true;
      Sep("SEPT", z, "DAILY GOALS", 5); z++;
      m_sichtbar = !g_zuBlock[5];
      HistorieRechnen();
      string zielTxt = (Tagesziel_Art == UNIT_PROZENT
                        ? ProzV(Tagesziel_Wert) : GeldV(Tagesziel_Wert));
      int nL = SlotsAktiv();
      //--- Prozentziele gelten je Leiter-Kapital, das Tagesziel ueber alle
      //--- Leitern ist dann das n-fache. Ein fester Betrag gilt einmal.
      int sess     = Leiter.TagesSessions();
      int sessAlle = (Tagesziel_Art == UNIT_PROZENT ? sess * nL : sess);
      Paar("TZW", "-Profit Target:", zielTxt, Farbe_Wert,
           "TZS", "|-Sessions:", (sessAlle > 0
                  ? StringConcatenate(IntegerToString(g_tagDurchgaenge), " von ", IntegerToString(sessAlle))
                  : "-"),
           (sessAlle > 0 && g_tagDurchgaenge >= sessAlle ? Farbe_Plus : Farbe_Warnung), z); Vor(z);
      Paar("TZG", "-Account Gain:", ProzV(Leiter.TagesGainPct()), Farbe_Plus,
           "TZC", "|-Capital Final:", Geld(Leiter.TagesCapitalFinal()),
           Farbe_Wert, z); Vor(z);
      double zielGeld = (Tagesziel_Art == UNIT_PROZENT
                         ? Leiter.TagesZielBetrag() * nL : Leiter.TagesZielBetrag());
      //--- Die Prozentzahl misst ab Werk die ZIELERREICHUNG, nicht den
      //--- Kontostand: 21 bei einem Tagesziel von 20 sind 105 %. Bis V.31
      //--- stand dort nur "(105-%)" - das las sich wie Kontogewinn.
      string heuteTxt = GeldV(g_histHeute);
      double hBasis = 0.0;
      string hWas   = "";
      if(Heute_Prozent_Bezug == HB_ZIEL)         { hBasis = zielGeld;            hWas = "-Ziel"; }
      else if(Heute_Prozent_Bezug == HB_KAPITAL) { hBasis = Leiter.KapitalBasis() * nL; hWas = "-Kap"; }
      else                                       { hBasis = AccountBalance();    hWas = "-Konto"; }
      if(hBasis > 0.0)
         heuteTxt = StringConcatenate(heuteTxt, Text_ProzTrenner, "(",
                    Proz(g_histHeute / hBasis * 100.0, (Heute_Prozent_Bezug == HB_ZIEL ? 0 : 2)),
                    hWas, ")");
      Paar("HPH", "-Heute:", heuteTxt, GeldFarbe(g_histHeute),
           "HPG", "|-Gestern:", GeldV(g_histGestern), GeldFarbe(g_histGestern), z); Vor(z);
      Paar("HPW", "-Woche:", GeldV(g_histWoche), GeldFarbe(g_histWoche),
           "HPM", "|-Monat:", GeldV(g_histMonat), GeldFarbe(g_histMonat), z); Vor(z);
      m_sichtbar = true;
      Sep("SEP4", z, "STAGES", 6); z++;
      m_sichtbar = !g_zuBlock[6];

      //--- HIER beginnt der Knopfblock. Die Zeilennummer wird
      //--- gemerkt, statt sie fest einzutragen.
      m_zStufen = z;
      z = ZeileNachStufen();
      m_sichtbar = true;
      Sep("SEP5", z, "LAST TRADE", 7); z++;
      m_sichtbar = !g_zuBlock[7];

      //--- Letzter Trade: Plan gegen Ergebnis
      bool hatErgebnis = (g_letztTicket > 0);
      string letzteTxt = "-";
      color  letzteFrb = Farbe_Wert;
      if(hatErgebnis && g_letztStufeZu > 0)
        {
         letzteTxt = StringConcatenate(IntegerToString(g_letztStufeZu), Text_ModTrenner,
                     (g_letztTyp >= 0 ? RichtungTxt(g_letztTyp) + Text_ModTrenner : ""),
                     (g_letztGewonnen ? "GEWONNEN" : "VERLOREN"));
         letzteFrb = (g_letztGewonnen ? Farbe_Plus : Farbe_Minus);
        }
      Paar("LST", "-Letzte-St.:", letzteTxt, letzteFrb,
           "LLT", "|-Lot:", DoubleToString(g_letztLots, 2), Farbe_Wert, z); Vor(z);
      //--- PLAN gegen ERGEBNIS: Verlust -> die Stufe DARF g_letztSoll
      //--- kosten; Gewinn -> sie SOLL g_letztSoll * R bringen.
      double soll = (g_letztGewonnen ? g_letztSoll * g_rWert : -g_letztSoll);
      Paar("LSO", Text_Plan, (hatErgebnis ? GeldV(soll) : "-"), Farbe_Wert,
           "LIS", Text_Ergebnis, (hatErgebnis ? GeldV(g_letztIst) : "-"),
           GeldFarbe(g_letztIst), z); Vor(z);
      double abw = g_letztIst - soll;
      Paar("ABW", Text_Abweichung, (hatErgebnis ? GeldV(abw) : "-"),
           GeldFarbe(abw), "", "", "", Farbe_Wert, z); Vor(z);
      //--- ALL LADDERS: alle Leitern zusammen. Nur bei mehr als einer.
      //--- Je Leiter der letzte geschlossene Trade und was gerade schwebt,
      //--- darunter die Summen. Gerechnet aus dem, was jede Leiter ohnehin
      //--- speichert - die angezeigte liegt geladen in den g_-Variablen.
      if(SlotsAktiv() > 1)
        {
         m_sichtbar = true;
         Sep("SEPA", z, "ALL LADDERS", 11); z++;
         m_sichtbar = !g_zuBlock[11];
         double aSumIst = 0.0, aSumFl = 0.0, aSumZpl = 0.0, aSumDef = 0.0, aSumZyk = 0.0;
         for(int la = 0; la < SlotsAktiv(); la++)
           {
            bool   aGel = (la == g_slotAkt);
            int    aStZ = (aGel ? g_letztStufeZu  : g_slot[la].letztStufeZu);
            bool   aGew = (aGel ? g_letztGewonnen : g_slot[la].letztGewonnen);
            double aIst = (aGel ? g_letztIst      : g_slot[la].letztIst);
            int    aTk  = (aGel ? g_letztTicket   : g_slot[la].letztTicket);
            int    aTyp = (aGel ? g_letztTyp      : g_slot[la].letztTyp);
            aSumZpl += (aGel ? g_zyklusPL    : g_slot[la].zyklusPL);
            aSumDef += (aGel ? g_defizit     : g_slot[la].defizit);
            aSumZyk += (aGel ? g_zyklenSumme : g_slot[la].zyklenSumme);
            int    aN  = 0;
            double aLo = 0.0, aFl = 0.0;
            LeiterOffenTxt(la, aN, aLo, aFl);
            aSumFl += aFl;
            string aTxt = "-";
            color  aFrb = Farbe_Wert;
            if(aTk > 0 && aStZ > 0)
              {
               aSumIst += aIst;
               aTxt = StringConcatenate("S", IntegerToString(aStZ), Text_ModTrenner,
                      (aTyp >= 0 ? RichtungTxt(aTyp) + Text_ModTrenner : ""),
                      (aGew ? "GEWONNEN" : "VERLOREN"), " ", GeldV(aIst));
               aFrb = GeldFarbe(aIst);
              }
            //--- V.45: bis zu vier Spalten. Durchgang = was diese Leiter im
            //--- laufenden Durchgang schon realisiert hat, Netto = Durchgang
            //--- plus Schwebend, also das Ergebnis bei "jetzt zu".
            double aDur = (aGel ? g_zyklusPL : g_slot[la].zyklusPL);
            double aNet = aDur + aFl;
            LeiterZeile4("LZS" + IntegerToString(la),
                 StringConcatenate("-Leiter-", IntegerToString(la + 1), ":"),
                 aTxt, aFrb,
                 (aN > 0 ? GeldV(aFl) : "-"), GeldFarbe(aFl),
                 GeldV(aDur), GeldFarbe(aDur),
                 GeldV(aNet), GeldFarbe(aNet), z); Vor(z);
           }
         //--- Letzte-zus.: die letzten geschlossenen Trades aller Leitern.
         //--- Schwebend-zus.: alles, was gerade offen im Markt liegt.
         //--- Durchgang-zus.: das schon REALISIERTE Geld der laufenden Durchgaenge.
         //--- Defizit-zus.: was alle Leitern zusammen noch aufholen muessen.
         //--- Zyklen-zus.: was alle BEENDETEN Durchgaenge zusammen gebracht haben.
         Paar("LZA", "-Letzte-zus.:", GeldV(aSumIst), GeldFarbe(aSumIst),
              "LZB", "|-Schwebend-zus.:", GeldV(aSumFl), GeldFarbe(aSumFl), z); Vor(z);
         Paar("LZC", "-Durchgang-zus.:", GeldV(aSumZpl), GeldFarbe(aSumZpl),
              "LZD", "|-Defizit-zus.:", GeldV(-aSumDef),
              (aSumDef > 0.0 ? Farbe_Minus : Farbe_Wert), z); Vor(z);
         Paar("LZE", "-Zyklen-zus.:", GeldV(aSumZyk), GeldFarbe(aSumZyk),
              "", "", "", Farbe_Wert, z); Vor(z);
         //--- V.44: Was bliebe, wenn man JETZT handelte? Netto = alles
         //--- Schwebende minus dem Defizit aller Leitern. Daneben dasselbe
         //--- fuer einen Druck auf A-TP (nur der Anteil wird gebucht) und
         //--- fuer A2BE (jede Position am Einstieg plus Puffer).
         double aNetto = aSumFl - aSumDef;
         double aTeil  = aSumFl * Teil_Knopf_Prozent / 100.0 - aSumDef;
         double aBe    = BeErgebnisAlle() - aSumDef;
         Paar("LZN", "-Netto-zus.:", GeldV(aNetto), GeldFarbe(aNetto),
              "LZT", StringConcatenate("|-bei TP", DoubleToString(Teil_Knopf_Prozent, 0), ":"),
              GeldV(aTeil), GeldFarbe(aTeil), z); Vor(z);
         Paar("LZBE", "-bei BE-zus.:", GeldV(aBe), GeldFarbe(aBe),
              "", "", "", Farbe_Wert, z); Vor(z);
        }

      m_sichtbar = true;
      Sep("SEP6", z, "STATISTICS", 8); z++;
      m_sichtbar = !g_zuBlock[8];

      //--- Statistik
      Paar("TRD", "-Trades:", IntegerToString(g_anzTrades), Farbe_Wert,
           "WL", "|-L/W:", StringConcatenate(IntegerToString(g_anzLoss), " / ",
                           IntegerToString(g_anzWins)), Farbe_Wert, z); Vor(z);
      double evG = 0.0, evV = 0.0;
      if(g_anzTrades > 0)
        {
         evG = g_anzWins * 100.0 / (double)g_anzTrades;
         evV = g_anzLoss * 100.0 / (double)g_anzTrades;
        }
      //--- V.46: erst die Verluste, dann die Gewinne - wie bei "-L/W:".
      Paar("EVL", "-Events Lost:", (g_anzTrades > 0
                  ? StringConcatenate(IntegerToString(g_anzLoss), Text_ProzTrenner, "(", Proz(evV, 0), ")")
                  : "-"), Farbe_Minus,
           "EVW", "|-Events Won:", (g_anzTrades > 0
                  ? StringConcatenate(IntegerToString(g_anzWins), Text_ProzTrenner, "(", Proz(evG, 0), ")")
                  : "-"), Farbe_Plus, z); Vor(z);
      //--- V.46: dazu, wieviele von 100 Trades das waeren.
      Paar("WR", "-Winrate:", StringConcatenate(Proz(Stats.Winrate()), Text_ProzTrenner,
                  "(", IntegerToString((int)MathRound(Stats.Winrate())), "-von-100)"), Farbe_Wert,
           "PF", "|-P-Factor:", StringConcatenate(DoubleToString(Stats.ProfitFactor(), 2),
                  (Zeige_Einheit ? Einheit_Faktor : "")),
           (Stats.ProfitFactor() >= 1.0 ? Farbe_Plus : Farbe_Minus), z); Vor(z);
      Paar("DD", "-Max.-DD:", StringConcatenate(GeldV(-g_maxDD), Text_ProzTrenner,
                             "(", ProzV(-g_maxDDPct, 2), ")"),
           (g_maxDD > 0.0 ? Farbe_Minus : Farbe_Wert),
           "SHP", "|-Sharpe:", DoubleToString(Stats.Sharpe(), 2), Farbe_Wert, z); Vor(z);
      //--- Der Rueckgang GERADE JETZT.
      double ddJ = Stats.AktDrawdown();
      Paar("DDA", "-Akt.-DD:", StringConcatenate(GeldV(-ddJ), Text_ProzTrenner,
                              "(", ProzV(-Stats.AktDrawdownPct(), 2), ")"),
           (ddJ > 0.0 ? Farbe_Minus : Farbe_Wert),
           "PEK", "|-Hoechststand:", Geld(g_peakEquity), Farbe_Wert, z); Vor(z);
      //--- "Heute" steht seit V.30 bei DAILY GOALS, aus der Broker-Historie.
      Paar("GES", "-Gesamt:", StringConcatenate(GeldV(g_gesamtPL), Text_ProzTrenner,
                             "(", ProzV(Stats.ProzentBasis(g_gesamtPL), 2), ")"), GeldFarbe(g_gesamtPL),
           "", "", "", Farbe_Wert, z); Vor(z);
      //--- Zeiten und Zaehler. On-Time ist die Laufzeit DIESER Sitzung.
      long lauf = (long)(TimeCurrent() - g_sitzStart);
      if(lauf < 0) lauf = 0;
      string laufTxt = StringConcatenate(IntegerToString((int)(lauf / 3600)), "H ",
                       IntegerToString((int)((lauf % 3600) / 60)), "M");
      //--- V.45: Datum-Uhrzeit mit Bindestrich, dahinter der Versatz zur
      //--- PC-Uhr wie oben bei "-Time:".
      Paar("EAS", "-EA-Start:", (g_eaStart > 0
                  ? StringConcatenate(TimeToString(g_eaStart, TIME_DATE), Text_ModTrenner,
                    TimeToString(g_eaStart, TIME_MINUTES), UhrVersatzText()) : "-"), Farbe_Wert,
           "ONT", "|-On-Time:", laufTxt, Farbe_Wert, z); Vor(z);
      Paar("SIP", "-Sitzung:", StringConcatenate(GeldV(g_sitzPL), Text_ProzTrenner,
                              "(", ProzV(Stats.ProzentBasis(g_sitzPL), 2), ")"), GeldFarbe(g_sitzPL),
           "SIL", "|-Zyklen:", StringConcatenate("Heute ", IntegerToString(g_tagDurchgaenge),
                  " / ges. ", IntegerToString(DurchgaengeAlle())), Farbe_Wert, z); Vor(z);

      //--- UNTERER BEREICH: Statuszeile und Aktionsknoepfe, zuklappbar.
      m_sichtbar = true;
      Sep("SEP7", z, "CONTROLS", 9); z++;
      m_sichtbar = !g_zuBlock[9];

      //--- V.42: wartet ein Einstieg auf das Kerzen-Open, zaehlt die Restzeit
      //--- in der Statuszeile herunter. Bis V.41 stand dort die Zeit vom Klick.
      if(g_warteTyp >= 0 && g_warteArt == 1 && StringFind(g_hinweis, " wartet auf das naechste ") > 0)
         g_hinweis = KerzeWarteHinweis(g_warteTyp);

      string st;
      color  stf;
      if(!Leiter.KapitalReicht())
        {
         st = StringConcatenate("ACHTUNG: Stufe 1 = ", Geld(Leiter.Betrag(1)),
              ", mind. ", Geld(Leiter.MindestKapital()), " Kapital");
         stf = Farbe_Minus;
        }
      else if(warnKap != "")
        {
         int umbr = StringFind(warnKap, "\n");
         st  = (umbr > 0 ? StringSubstr(warnKap, 0, umbr) : warnKap);
         stf = Farbe_Minus;
        }
      else if(g_pause)
        {
         st  = "PAUSE: " + g_pauseGrund;
         stf = Farbe_Warnung;
        }
      else
        {
         st  = (g_hinweis == "" ? "bereit" : g_hinweis);
         stf = g_hinweisFarbe;
        }
      //--- V.38: auch hier gilt die 63-Zeichen-Grenze. "Leiter 3, Stufe 2-(SHORT-
      //--- BTCUSD-geschlossen -3.00-$)->weiter mit Stufe 3" wurde abgeschnitten -
      //--- der Rest steht jetzt in einem zweiten Feld direkt dahinter.
      string hTxt = "> " + st;
      if(StringLen(hTxt) > 60)
        {
         string h1 = StringSubstr(hTxt, 0, 60);
         Lab("HINT",  X(), Y(z), h1, stf);
         Lab("HINT2", X() + (int)MathRound(TextPx(h1)), Y(z), StringSubstr(hTxt, 60, 60), stf);
        }
      else
        {
         Lab("HINT", X(), Y(z), hTxt, stf);
         ObjectDelete(0, WW_PRE + "HINT2");
        }
      Vor(z);

      //--- Ab hier die Aktionsknoepfe. Auch diese Zeile wird gemessen.
      m_zAktion = z;

      //--- Knoepfe auffrischen. Erst JETZT, denn erst jetzt stehen beide
      //--- Zeilennummern fest.
      BaueKnoepfe();

      //--- V.34: Passt die zweite Spalte zur breitesten ersten? WAECHST sie,
      //--- wird sofort noch einmal gezeichnet, damit keine Zeile ueberlappt.
      //--- SCHRUMPFEN darf sie nur beim Neuaufbau in Baue() - sonst huepfte
      //--- sie mit jedem Cent im Schwebenden hin und her.
      //--- Bis zu zwei Nachlaeufe: rueckt ein Wert nach, verschiebt sich auch
      //--- das Ende der laengsten Zeile - die zweite Spalte folgt im zweiten.
      if(Spalte2Auto() && m_tiefe < 2)
        {
         int luecke = Dashboard_SpaltenLuecke; if(luecke < 0) luecke = 0;
         bool neuL = false;
         if(m_maxLab1 > m_wertX) { m_wertX = m_maxLab1; neuL = true; }
         if(m_maxLab2 > m_wert2) { m_wert2 = m_maxLab2; neuL = true; }
         int sollS2 = m_maxEnde1 + luecke;
         if(sollS2 > m_spalte2)  { m_spalte2 = sollS2;  neuL = true; }
         //--- V.45: dasselbe fuer die Spalten 3 und 4 in ALL LADDERS.
         if(m_alW2 > 0)
           {
            int sollS3 = Spalte2() + WertX2() + m_alW2 + luecke;
            if(sollS3 > m_alS3) { m_alS3 = sollS3; neuL = true; }
           }
         if(m_alS3 > 0 && m_alW3 > 0)
           {
            int sollS4 = m_alS3 + WertX2() + m_alW3 + luecke;
            if(sollS4 > m_alS4) { m_alS4 = sollS4; neuL = true; }
           }
         if(neuL)
           {
            m_tiefe++;
            Zeichne();
            m_tiefe--;
            return;
           }
        }

      //--- V.42: Laeuft eine Zeile ueber den Rahmen, wird das Panel breiter.
      //--- Wie die zweite Spalte waechst es nur waehrend des Laufs; schmaler
      //--- wird es erst beim Neuaufbau in Baue(). Die Kopfleiste haengt am
      //--- rechten Rand und wird darum mit neu gesetzt.
      if(Dashboard_BreiteAuto && m_tiefe < 3)
        {
         int sollB = m_maxRechts + 2 * RandI() + 6;
         //--- V.43: die Kopfleiste zaehlt mit - Titel links, Knoepfe rechts.
         if(Kopf_Zeigen && m_kopfBreite > 0)
           {
            int sollK = (int)MathCeil(TextPxG(WW_TITEL, TitelGroesse()))
                        + 14 + m_kopfBreite + 2 * RandI();
            if(Dashboard_Kaesten) sollK = m_kopfBreite + 2 * RandI() + 8;   // V.52: untereinander
            if(sollK > sollB) sollB = sollK;
           }
         if(sollB > PanelBreite())
           {
            g_breiteAuto = sollB;
            BaueKopf();
            m_tiefe++;
            Zeichne();
            m_tiefe--;
            return;
           }
        }

      //--- Und Hoehe und Breite des Panels nachfuehren.
      string bgn = WW_PRE + "BG";
      if(ObjectFind(0, bgn) >= 0)
        {
         ObjectSetInteger(0, bgn, OBJPROP_YSIZE, PanelHoehe());
         ObjectSetInteger(0, bgn, OBJPROP_XSIZE, PanelBreite());
        }
     }

   //--- Panel WIRKLICH nach vorn holen. MT4 zeichnet Objekte in der
   //--- Reihenfolge, in der sie entstanden sind - nur Loeschen und neu
   //--- Anlegen bringt das Panel wieder ueber Linien, die NACH ihm kamen.
   //--- Die Chartlinien des EA bleiben dabei stehen.
   void NachVorn()
     {
      if(!Dashboard_An || !Dashboard_ImmerVorn) return;
      for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
        {
         string nm = ObjectName(0, i);
         if(StringFind(nm, WW_PRE) != 0) continue;
         string rest = StringSubstr(nm, StringLen(WW_PRE));
         if(StringFind(rest, "EMA_") == 0 || StringFind(rest, "VWP_") == 0) continue;
         if(rest == "PVH" || rest == "PVT") continue;
         ObjectDelete(0, nm);
        }
      Baue();
      g_letzteObjAnz = FremdeObjekte();
     }

   //--- Panel wieder nach vorn holen, wenn Indikatoren daruebermalen.
   void HalteVorn()
     {
      if(!Dashboard_An || !Dashboard_ImmerVorn) return;
      //--- V.46: Nach einem Klick ins OsMA-Feld bleibt das Dashboard hinten.
      if(g_vornSperre > 0 && TimeCurrent() < g_vornSperre) return;
      if(TimeCurrent() - g_letzteVorn < Dashboard_VornSek) return;
      g_letzteVorn = TimeCurrent();

      //--- Nur FREMDE Objekte zaehlen. Die eigenen Linien und Pfeile holen
      //--- das Panel ueber g_MACreated selbst nach vorn.
      int anz = FremdeObjekte();
      if(anz == g_letzteObjAnz) return;
      g_letzteObjAnz = anz;
      NachVorn();
     }

   //--- V.46: sofort nach vorn, ohne auf die Sekunden zu warten.
   void VornJetzt()
     {
      if(!Dashboard_An) return;
      g_letzteVorn = TimeCurrent();
      g_vornSperre = 0;
      NachVorn();
     }

   //--- Alle eigenen Objekte entfernen.
   void Raeume()
     {
      for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
        {
         string n = ObjectName(0, i);
         if(StringFind(n, WW_PRE) == 0) ObjectDelete(0, n);
        }
     }
  };
CDashboard Panel;

//==================================================================
//  BETRAEGE IN RUECKFRAGEN UND MELDUNGEN
//  Dieselbe Schreibweise wie im Dashboard: +10.00-$ / -10.00-$.
//  Die Fassungen im Dashboard sind privat, darum hier noch einmal
//  als freie Funktionen fuer die MessageBox-Texte.
//==================================================================

//--- Betrag mit Nachsatz, ohne Vorzeichen:  10.00-$
string GeldTxtOhne(double v)
  {
   string t = DoubleToString(v, 2);
   if(!Zeige_Einheit) return t;
   string e = Einheit_Geld;
   if(e == "") e = "-" + AccountCurrency();
   return t + e;
  }

//--- Betrag MIT Vorzeichen:  +10.00-$ / -10.00-$
string GeldTxt(double v)
  {
   string t = GeldTxtOhne(v);
   if(Zeige_Vorzeichen && v > 0.0) t = "+" + t;
   return t;
  }

//--- BUY/SELL als Wort. Ueber Text_Richtung umschaltbar.
string RichtungTxt(int typ)
  {
   if(typ != OP_BUY && typ != OP_SELL) return "-";
   if(Text_Richtung == TR_BUYSELL) return (typ == OP_BUY ? "BUY" : "SELL");
   return (typ == OP_BUY ? "LONG" : "SHORT");
  }

//==================================================================
//  RUECKFRAGEN: GEMEINSAME TEXTE
//==================================================================
string VorherWieText()
  {
   switch(g_vorherWie)
     {
      case 1: return "Stufenknopf";
      case 2: return "Knopf -> N";
      case 3: return "RESET";
     }
   return "-";
  }

//--- Kopf aller Stufen-Rueckfragen: welche Leiter, welche Stufe laeuft,
//--- was zuletzt gespielt wurde, was offen ist.
string InfoLeiter()
  {
   string s = StringConcatenate("Asset:             ", g_sym, "\n");
   if(SlotsAktiv() > 1)
      s = s + StringConcatenate("Leiter:            ", IntegerToString(g_slotAkt + 1), " von ",
          IntegerToString(SlotsAktiv()),
          (g_zyklusStart > 0 ? "  (laeuft seit " + TimeToString(g_zyklusStart, TIME_MINUTES) + ")"
                             : "  (kein Durchgang offen)"), "\n");
   bool vonHand = (g_aktStufe != g_logischeStufe);
   //--- Alle Betraege in derselben Schreibweise wie im Dashboard:
   //--- mit Vorzeichen und Einheit, also -10.00-$ statt -10.00.
   s = s + StringConcatenate("Aktiv jetzt:       Stufe ", IntegerToString(g_aktStufe),
       "  (", (vonHand ? "von Hand gewaehlt, " : ""), "Risiko ",
       GeldTxt(-Leiter.Betrag(g_aktStufe)), ")\n");
   if(g_letztStufeZu > 0)
      s = s + StringConcatenate("Zuletzt gespielt:  Stufe ", IntegerToString(g_letztStufeZu), "  ",
          (g_letztTyp >= 0 ? RichtungTxt(g_letztTyp) + "  " : ""),
          (g_letztGewonnen ? "GEWONNEN  " : "VERLOREN  "), GeldTxt(g_letztIst), "\n");
   else
      s = s + "Zuletzt gespielt:  noch keine\n";
   //--- Was der Durchgang bisher gebracht hat und was noch fehlt, bis die
   //--- Leiter wieder im Plus ist.
   s = s + StringConcatenate("Durchgang bisher:  ", GeldTxt(g_zyklusPL),
       "  (Durchgang ", IntegerToString(g_durchgang), ", ",
       IntegerToString(g_zyklusTrades), " Stufen durch)\n");
   if(g_defizit > 0.0)
      s = s + StringConcatenate("Noch aufzuholen:   ", GeldTxt(g_defizit),
          "  bis die Leiter wieder im Plus ist\n",
          "Ziel mit Puffer:   ", GeldTxt(Maschine.ZielBetrag()), "\n");
   else
      s = s + StringConcatenate("Noch aufzuholen:   ", GeldTxt(0.0),
          "  (die Leiter ist nicht im Minus)\n");
   if(g_vorherStufe > 0)
      s = s + StringConcatenate("Vorher:            Stufe ", IntegerToString(g_vorherStufe),
          "  (", VorherWieText(), ")\n");
   return s;
  }

//--- Was in EINER Leiter offen ist, als Klartext fuer die Rueckfragen:
//---   SHORT 0.03 Lot, Stufe 2, -4.10-$     bzw.   frei
//--- Zaehlt nebenbei Positionen, Lots und Schwebendes mit. Liest nur die
//--- Tickets DIESER Leiter, fremde Positionen kommen gar nicht vor.
string LeiterOffenTxt(int i, int &anzOut, double &lotsOut, double &flOut)
  {
   bool   geladen = (i == g_slotAkt);
   int    anzT    = (geladen ? g_offeneAnz : g_slot[i].offeneAnz);
   double lots = 0.0, fl = 0.0;
   int    typ  = -1, st = 0, n = 0;
   for(int k = 0; k < anzT && k < 64; k++)
     {
      int tk = (geladen ? g_offeneTickets[k] : g_slot[i].offeneTickets[k]);
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      n++;
      lots += OrderLots();
      fl   += OrderProfit() + OrderSwap() + OrderCommission();
      if(typ < 0)
        {
         typ = OrderType();
         st  = Maschine.TicketStufe(tk);
        }
     }
   anzOut  = n;
   lotsOut = lots;
   flOut   = fl;
   if(n <= 0) return "frei";
   if(st <= 0) st = (geladen ? g_aktStufe : g_slot[i].aktStufe);
   return StringConcatenate(RichtungTxt(typ), " ", DoubleToString(lots, 2),
          " Lot, Stufe ", IntegerToString(st), ", ", GeldTxt(fl));
  }

//--- Richtung der offenen Position EINER Leiter: OP_BUY, OP_SELL oder -1.
int LeiterOffenTyp(int i)
  {
   bool geladen = (i == g_slotAkt);
   int  anzT    = (geladen ? g_offeneAnz : g_slot[i].offeneAnz);
   for(int k = 0; k < anzT && k < 64; k++)
     {
      int tk = (geladen ? g_offeneTickets[k] : g_slot[i].offeneTickets[k]);
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      if(OrderType() == OP_BUY || OrderType() == OP_SELL) return OrderType();
     }
   return -1;
  }

//--- Dieselbe Uebersicht ueber ALLE Leitern, je eine Zeile.
string AlleLeiternTxt(int &anzOut, double &lotsOut, double &flOut)
  {
   string s = "";
   anzOut = 0; lotsOut = 0.0; flOut = 0.0;
   for(int i = 0; i < SlotsAktiv(); i++)
     {
      int    n = 0;
      double lo = 0.0, fl = 0.0;
      string t = LeiterOffenTxt(i, n, lo, fl);
      anzOut  += n;
      lotsOut += lo;
      flOut   += fl;
      s = s + StringConcatenate("Leiter ", IntegerToString(i + 1), ":  ", t, "\n");
     }
   return s;
  }

//--- Der Nachsatz, der beide Schliess-Fragen abschliesst. Er sagt
//--- ausdruecklich, dass NUR eigene Positionen angefasst werden - der
//--- EA filtert jede Schliessung ueber Magic Number UND Symbol.
string NurEigeneTxt(string magic)
  {
   return StringConcatenate("Es werden NUR Positionen mit Magic ", magic, " auf ",
          g_sym, "\ngeschlossen. Handtrades und andere EAs bleiben unberuehrt.");
  }

//--- Magic-Bereich aller Leitern als Text: 31000 bis 31002
string MagicBereichTxt()
  {
   if(SlotsAktiv() <= 1) return IntegerToString(SlotMagic(0));
   return StringConcatenate(IntegerToString(SlotMagic(0)), " bis ",
          IntegerToString(SlotMagic(SlotsAktiv() - 1)));
  }

//--- Riskieren alle Leitern zusammen mehr, als auf dem Konto ist? Oder
//--- bleibt je Leiter weniger als das Mindestkapital? Dann ein Text mit
//--- der Zahl der Leitern, die wirklich gedeckt sind. Leer = alles gut.
string KapitalWarnung()
  {
   if(LeiterQuelle != LAD_KAPITAL) return "";
   int    n   = SlotsAktiv();
   double bal = AccountBalance();
   double je  = Leiter.KapitalLive();
   double ges = je * (double)n;
   if(bal <= 0.0 || je <= 0.0) return "";

   if(ges > bal * 1.0001)
     {
      int maxL = (int)MathFloor(bal / je + 0.0000001);
      if(maxL < 1) maxL = 1;
      if(n > 1 && !Slots_KapitalTeilen)
         return StringConcatenate("ACHTUNG: Alle ", IntegerToString(n), " Leitern rechnen mit ",
                (Kapital_Quelle == KQ_KONTO ? "demselben Kontostand " : "dem vollen Kapital "),
                DoubleToString(je, 2), ".\nZusammen stehen ", DoubleToString(ges, 2),
                " im Risiko, auf dem Konto sind ", DoubleToString(bal, 2), ".\n",
                "Mit diesen Einsaetzen sind hoechstens ", IntegerToString(maxL), " Leiter(n) gedeckt.\n",
                "Bitte Slots_Anzahl auf ", IntegerToString(maxL),
                " reduzieren oder Slots_KapitalTeilen = true.");
      return StringConcatenate("ACHTUNG: Das Kapital ", DoubleToString(ges, 2),
             " ist groesser als der Kontostand ", DoubleToString(bal, 2), ".");
     }
   double minK = Leiter.MindestKapital();
   if(n > 1 && Slots_KapitalTeilen && minK > 0.0 && je < minK)
     {
      int maxM = (int)MathFloor(ges / minK + 0.0000001);
      if(maxM < 1) maxM = 1;
      return StringConcatenate("ACHTUNG: Je Leiter bleiben ", DoubleToString(je, 2),
             " - das Mindestkapital ist ", DoubleToString(minK, 2), ".\n",
             "Hoechstens ", IntegerToString(maxM), " Leiter(n) moeglich, bitte Slots_Anzahl auf ",
             IntegerToString(maxM), " reduzieren.");
     }
   return "";
  }

//--- Die GELADENE Leiter auf Anfang stellen. Nur ihr Stand - die
//--- kontoweiten Werte (Gesamt, Heute, Statistik) bleiben.
void LeiterAufAnfang()
  {
   g_aktStufe = 1;        g_letzteStufe = 0;
   g_durchgang = 1;       g_durchgAbg = 0;
   g_defizit = 0.0;       g_zyklusPL = 0.0;
   g_verlusteSerie = 0;   g_zyklusHatteVerlust = false;
   g_zyklusTrades = 0;    g_logischeStufe = 1;
   g_letztSoll = 0.0;     g_letztIst = 0.0;     g_letztLots = 0.0;
   g_letztTicket = 0;     g_letztGewonnen = false;
   g_letztTyp    = -1;
   g_letztStufeZu = 0;    g_zyklusStart = 0;
   g_warteTyp = -1;       g_warteSeit = 0;
   g_warteArt = 0;        g_warteKerze = 0;
   g_letzteRichtung = OP_BUY;
   g_autoAbKerze = 0;
   g_letzterVerlust = 0.0;
   g_zyklusLetzt = 0.0;   g_zyklenSumme = 0.0;
   g_vorherStufe = 0;     g_vorherWie = 0;
   g_kapLeiter = 0.0;
  }

//==================================================================
//  STARTFENSTER
//==================================================================
// Nach dem Vorbild des Managers V.241. MessageBox haelt das Terminal
// an, bis geklickt wurde - Alert nicht. Im Tester ist beides gesperrt,
// dort geht die Meldung ins Journal; sonst haengt ein Durchlauf am
// ersten Fenster.
//
// WICHTIG, aus dem Manager gelernt: die Texte stehen IM CODE, nicht in
// einem extern string. MT4 legt jeden Eingabewert in seinem
// Parameterblock ab, und bei einigen tausend Zeichen scheitert das -
// der EA haengt sich zwar an den Chart, initialisiert aber nicht durch
// und zeichnet gar nichts. Genau daran hing die Manager-Fassung V.160.
//==================================================================

//--- init() laeuft nicht nur beim Draufziehen, sondern auch nach jedem
//--- Wechsel der Zeiteinheit oder des Symbols. UninitializeReason()
//--- liefert dort REASON_CHARTCHANGE und trennt beides sauber.
bool IstChartWechsel() { return (UninitializeReason() == REASON_CHARTCHANGE); }

bool PopupGesperrt()
  {
   if(Popup_SperreMin <= 0) return false;
   string k = StringConcatenate("WW_POPUP_", IntegerToString(Magic));
   if(GlobalVariableCheck(k))
     {
      datetime letzt = (datetime)(long)GlobalVariableGet(k);
      if(TimeCurrent() - letzt < Popup_SperreMin * 60) return true;
     }
   GlobalVariableSet(k, (double)TimeCurrent());
   return false;
  }

void ZeigePopup(string titel, string text, int stil)
  {
   if(StringLen(text) < 1) return;
   string msg = text;
   if(StringLen(Popup_Umbruch) > 0) StringReplace(msg, Popup_Umbruch, "\n");
   if(IsTesting() || IsOptimization()) { Print(titel, ": ", msg); return; }
   if(stil == (int)POPUP_MODAL) MessageBox(msg, titel, MB_OK | MB_ICONINFORMATION);
   else Alert(titel, ": ", msg);
  }

//--- Eine Zeile "Beschriftung  Wert" auf feste Breite bringen.
string PZeile(string lab, string wert)
  {
   string s = lab;
   while(StringLen(s) < 20) s = s + " ";
   return s + wert + "|";
  }

//--- FENSTER 2: die tatsaechlich geltenden Werte. Der Manager zeigt
//--- hier festen Text - hier wird gerechnet, damit die Frage "was habe
//--- ich eigentlich eingestellt" beantwortet ist.
string HilfeEinstellungen()
  {
   string s = "";
   s = s + "LEITER|";
   s = s + PZeile("Initial Capital", DoubleToString(Leiter.KapitalBasis(), 2));
   s = s + PZeile("Total Trades", IntegerToString(g_stufenN));
   s = s + PZeile("Payout", Leiter.RText(ChanceRisiko));
   s = s + PZeile("Stufen-Faktor", ZahlKurz(g_faktor, Dashboard_FaktorDez));
   s = s + PZeile("Stufe 1", DoubleToString(Leiter.Betrag(1), 2));
   s = s + PZeile("Mindestkapital", DoubleToString(Leiter.MindestKapital(), 2));
   s = s + PZeile("Summe der Stufen", DoubleToString(Leiter.Summe(), 2));
   s = s + "|SESSION TARGET|";
   s = s + PZeile("Win Trades", IntegerToString((int)Leiter.WinTrades()));
   s = s + PZeile("Win Profit", StringConcatenate(DoubleToString(Leiter.SessionGewinn(), 2),
                  "  (", DoubleToString(Leiter.AccountGainPct(), 2), "%)"));
   s = s + PZeile("Capital Final", DoubleToString(Leiter.CapitalFinal(), 2));
   s = s + PZeile("Min. W/R", DoubleToString(Leiter.MinWinratePct(), 2) + "%");
   s = s + PZeile("Stop Loss", StringConcatenate(DoubleToString(Leiter.StopLossNiveau(), 2),
                  "  (", DoubleToString(Schutz_KapitalStop_Pct, 0), "%)"));
   s = s + "|DAILY GOALS (geschaetzt)|";
   s = s + PZeile("Profit Target", (Tagesziel_Art == UNIT_PROZENT
                  ? DoubleToString(Tagesziel_Wert, 2) + "%"
                  : DoubleToString(Tagesziel_Wert, 2)));
   s = s + PZeile("Sessions Required", IntegerToString(Leiter.TagesSessions()));
   s = s + PZeile("Account Gain", DoubleToString(Leiter.TagesGainPct(), 2) + "%");
   s = s + PZeile("Capital Final", DoubleToString(Leiter.TagesCapitalFinal(), 2));
   s = s + "|MODI|";
   s = s + PZeile("Handel", Panel.TxtHandelP());
   s = s + PZeile("Auto", Panel.TxtAutoP());
   s = s + PZeile("Filter (V.48-V.50)", FilterListe());
   s = s + PZeile("Waechter", Panel.TxtTPP());
   s = s + PZeile("Waechter-Aufschlag", StringConcatenate(DoubleToString(Waechter_AufschlagPct, 0),
                  "% ueber dem Ziel, dann Ziel sichern"));
   s = s + PZeile("Waechter o. Defizit", (Waechter_OhneDefizit ? "an" : "aus"));
   s = s + PZeile("Zyklus-Ende", Panel.TxtZyklusP());
   s = s + PZeile("Stufen-Folge", Panel.TxtFolgeP());
   s = s + PZeile("Stop-Loss", Panel.TxtSLP());
   s = s + PZeile("SL folgt ATR", (SL_ATR_Folge == SAF_FOLGT
                  ? (SL_ATR_Aufweiten ? "2-folgt, enger und weiter" : "2-folgt, nur enger")
                  : "1-bleibt wie beim Einstieg"));
   s = s + PZeile("ATR-Glaettung", (ATR_Glaettung == AG_SMA ? "2-SMA"
                  : (ATR_Glaettung == AG_EMA ? "3-EMA" : "1-Wilder")));
   s = s + PZeile("Take-Profit", Panel.TxtTPQuelleP());
   s = s + PZeile("Richtung", Panel.TxtRichtungP());
   s = s + PZeile("Kerzenabstand", IntegerToString(Auto_WarteKerzen));
   s = s + PZeile("Slots", StringConcatenate(IntegerToString(SlotsAktiv()),
                  (Slots_KapitalTeilen ? "  (Kapital geteilt)"
                                       : "  (jeder Slot volle Leiter)")));
   s = s + PZeile("Risiko gesamt", DoubleToString(Leiter.KapitalGesamt(), 2));
   s = s + PZeile("Magic Number", StringConcatenate(IntegerToString(Magic),
                  SlotsAktiv() > 1 ? " bis " + IntegerToString(SlotMagic(SlotsAktiv()-1)) : ""));
   s = s + PZeile("Einstieg", Panel.TxtEinstiegP());
   s = s + PZeile("Kapital-Quelle", (Kapital_Quelle == KQ_KONTO
                  ? StringConcatenate("Kontostand ", DoubleToString(Kapital_KontoPct, 0), "%")
                  : "fester Betrag"));
   s = s + PZeile("Plus-Stopp", (PlusStop_Regel == PSR_GLEICH ? "1-gleiche Stufe, Rest offen"
                  : (PlusStop_Regel == PSR_STUFE1 ? "2-Stufe 1, Rest abschreiben"
                                                  : "3-Stufe 1 ab Gewinn > letzter Verlust")));
   s = s + PZeile("SL von Hand", (SL_Hand == SLH_GESPERRT ? "1-gesperrt"
                  : (SL_Hand == SLH_ENGER ? "2-nur enger" : "3-frei")));
   s = s + PZeile("Sicherung", (Sicherung_Modus == SICH_AUS ? "1-aus"
                  : (Sicherung_Modus == SICH_SCHLIESSEN ? "2-schliessen" : "3-SL nachziehen")));
   s = s + PZeile("Limit per Knopf", (Limit_Anbieten
                  ? StringConcatenate("an, ", DoubleToString(LimitAbstand(), 0), " Pips") : "aus"));
   //--- Seit V.32: die Order-Art haengt an den Knoepfen M / L / K.
   s = s + PZeile("Order-Art", StringConcatenate(OrderArtTxt(),
                  (Order_Knoepfe_Zeigen ? "  (Knoepfe M/L/K an)" : "  (Knoepfe aus)")));
   s = s + PZeile("Kerzen-Open", StringConcatenate(KerzenOpenTxt(), ", noch ",
                  KerzenRestTxt(), (Kerzen_Open_MaxSek > 0
                  ? ", Grenze " + IntegerToString(Kerzen_Open_MaxSek) + "s" : "")));
   s = s + PZeile("R-Level manuell", (MRL_Active
                  ? StringConcatenate("an, ", DoubleToString(MRL_Ziel_R, 1), "R, ",
                    IntegerToString(MRL_ExtendBars), " Kerzen") : "aus"));
   s = s + PZeile("Ebenen", (Ebenen_Modus == EB_STANDARD ? "1-Standard"
                  : (Ebenen_Modus == EB_SIGNALE ? "2-Signale und R-Level vorn"
                  : (Ebenen_Modus == EB_MARKEN  ? "3-Kursmarken vorn"
                                                : "4-eigene Reihenfolge"))));
   s = s + PZeile("Heute-Prozent", (Heute_Prozent_Bezug == HB_ZIEL ? "1-vom Tagesziel"
                  : (Heute_Prozent_Bezug == HB_KAPITAL ? "2-vom Leiterkapital"
                                                       : "3-vom Kontostand")));
   s = s + PZeile("Handelspfeile", StringConcatenate((Handels_Pfeile ? "an" : "aus"),
                  ", aufraeumen ", (Marker_Aufraeumen == MKA_AUS ? "1-aus"
                  : (Marker_Aufraeumen == MKA_STRICH ? "2-nur Striche" : "3-alles"))));
   s = s + PZeile("Timer", StringConcatenate((g_timerOK ? TimerArtTxt(g_timerMs) : "LAEUFT NICHT"),
                  (Verwaltung_ImTimer ? ", Verwaltung auch ohne Tick" : ", Verwaltung nur bei Ticks")));
   s = s + PZeile("VWAP-Signale", (VWS_Active
                  ? StringConcatenate((VWS_Long ? "Long " : ""), (VWS_Short ? "Short " : ""),
                    "- Modus ", IntegerToString((int)VWS_Einstieg), ", bis ", IntegerToString(VWS_MaxKerzen),
                    " Kerzen, Durchstich ", DoubleToString(VWS_DurchstichATR, 2), " ATR")
                  : "aus"));
   s = s + PZeile("EMA-Linien", EMA_PresetName(g_emaPreset));
   s = s + PZeile("Kommentar", Handel.BaueKommentar(g_aktStufe));
   return s;
  }

//--- FENSTER 2, zweiter Teil: was gerade schieflaeuft. Leer, wenn
//--- alles passt.
string HilfeWarnungen()
  {
   string s = "";
   if(!Leiter.KapitalReicht())
      s = s + StringConcatenate("ACHTUNG: Stufe 1 ergibt nur ",
              DoubleToString(Leiter.Betrag(1), 2), ". Fuer ",
              IntegerToString(g_stufenN), " Stufen braucht es mindestens ",
              DoubleToString(Leiter.MindestKapital(), 2), " Kapital.|");

   //--- Echtes Chance-Risiko-Verhaeltnis gegen das der Leiter.
   double slD = Markt.SL_Distanz(OP_BUY);
   double tpD = Markt.TP_Distanz(slD);
   double rr  = (slD > 0.0 ? tpD / slD : 0.0);
   if(Warnung_RR_Abweichung && rr > 0.0 && MathAbs(rr - g_rWert) > 0.01)
     {
      s = s + StringConcatenate("ACHTUNG: die Leiter ist auf ",
              Leiter.RText(ChanceRisiko), " ausgelegt, der TP holt aber 1:",
              ZahlKurz(rr, 2), ".|");
      //--- Folgenreich ist das nur in Waechter-Modus 4. In 1 bis 3
      //--- nimmt der Waechter den Zielgewinn ohnehin bei 2 R heraus.
      if(TPModus == TPM_NUR_TP)
         s = s + "  Waechter-Modus 4 laeuft bis zum festen TP durch - "
                 "der Gewinn weicht damit vom Plan der Leiter ab.|";
      else
         s = s + StringConcatenate("  Waechter-Modus ", IntegerToString((int)TPModus),
                 " nimmt den Zielgewinn vorher heraus, der Rest laeuft als "
                 "Freilaeufer. Die Leiter bekommt ihren Plan.|");
     }

   //--- Teil-Schluss braucht mindestens zwei Mindest-Lots.
   if(TPModus == TPM_TEIL_DECK || TPModus == TPM_TEIL_CAP)
     {
      //--- BerechneLot bekommt den SL-Abstand als Referenz und gibt
      //--- ohne ihn sofort 0 zurueck. Also die echte Strecke uebergeben.
      string dummy = "";
      double sl2 = slD;
      double lot = Markt.BerechneLot(Leiter.Betrag(1), sl2, dummy);
      double minL = Sym.MinLot();
      if(minL <= 0.0) minL = Sym.LotStep();
      if(lot > 0.0 && lot < 2.0 * minL - 0.0000001)
         s = s + StringConcatenate("ACHTUNG: Waechter-Modus ",
                 IntegerToString((int)TPModus), " gewaehlt, Stufe 1 ergibt aber nur ",
                 DoubleToString(lot, 2), " Lot. Ein Teil-Schluss braucht mindestens ",
                 DoubleToString(2.0 * minL, 2), " (zwei Mindest-Lots). "
                 "Bis dahin wirkt der Modus wie Modus 1.|");
     }

   if(!g_sitzSauber && Warnung_Sitzung)
      s = s + "ACHTUNG: die letzte Sitzung wurde nicht sauber beendet. "
              "Offene Positionen und Leiterstand bitte pruefen.|";

   if(StringLen(s) > 0) s = "|----- WARNUNGEN -----|" + s;
   return s;
  }

//--- FENSTER 3: was die Modi bedeuten.
string HilfeModi()
  {
   string s = "";
   s = s + "WIE DIE STUFE WEITERWANDERT (AutoModus)|";
   s = s + "1  Gewinn -> zurueck auf Stufe 1. Verlust -> eine Stufe hoch.|";
   s = s + "   Die klassische Leiter, gerechnet in der Theorie.|";
   s = s + "2  Stur 1,2,3...N durch, das Ergebnis ist egal. Dann von vorn.|";
   s = s + "3  AUSGLEICH (Werkseinstellung): die Stufe steigt so weit, dass|";
   s = s + "   das DEFIZIT DES LAUFENDEN DURCHGANGS gedeckt ist - gerechnet|";
   s = s + "   in echtem Geld, also mit Spread, Slippage, Kommission und Swap.|";
   s = s + "   Kostet ein Stop mehr als geplant, wird eine Stufe uebersprungen.|";
   s = s + "4  Anti-Martingale: hoch nach GEWINN, zurueck auf 1 nach Verlust.|";
   s = s + "5  Feste Stufe, kein Wechsel.|";
   s = s + "|Unterschied 1 zu 3: Modus 1 rechnet in R, Modus 3 in Euro.|";
   s = s + "Das Defizit ist das des DURCHGANGS, nicht das seit EA-Start.|";
   s = s + "Es wird bei jedem Zyklus-Ende auf null gesetzt.|";
   s = s + "|DER PROFIT-WAECHTER|";
   s = s + "1  Alles zu, sobald Defizit und Puffer gedeckt sind.|";
   s = s + "2  Teil-Schluss: nur die Deckung, der Rest laeuft als Freilaeufer.|";
   s = s + "3  wie 2, aber hoechstens der eingestellte Anteil der Position.|";
   s = s + "4  Nur der feste TP, kein Schluss dazwischen.|";
   s = s + "5  Gesamtziel: bei einem bestimmten Kontogewinn alles zu.|";
   s = s + "|Modus 2 und 3 brauchen mindestens zwei Mindest-Lots, sonst|";
   s = s + "laesst sich nichts abspalten und sie wirken wie Modus 1.|";
   s = s + "|AUTOMATIK-EINSTIEG (nur bei Handelsmodus 2)|";
   s = s + "Der EA eroeffnet dann von selbst. Drei Schalter muessen dafuer|";
   s = s + "stimmen: Modus auf AUTOMATIK, ON-Knopf an, keine Pause.|";
   s = s + "1  nur Long    2  nur Short|";
   s = s + "3  abwechselnd - jeder neue Trade auf die andere Seite|";
   s = s + "4  Seite nach jedem VERLUST wechseln|";
   s = s + "5  Seite erst nach N Verlusten IN FOLGE wechseln|";
   s = s + "6  Richtung der letzten geschlossenen Kerze|";
   s = s + "7  gegen die letzte Kerze|";
   s = s + "8  Kurs ueber der EMA = Long, darunter = Short|";
   s = s + "9  Kurs ueber dem VWAP = Long, darunter = Short|";
   s = s + "10 EMA gegen VWAP. Auto_CrossMaxKerzen sagt, wie frisch die|";
   s = s + "   Kreuzung sein muss - 3 heisst hoechstens drei Kerzen her.|";
   s = s + "11 Pivot-Ausbruch: Schluss ueber dem hoechsten Hoch der|";
   s = s + "   letzten Auto_PivotKerzen Kerzen = Long, unter dem|";
   s = s + "   tiefsten Tief = Short. Ohne Ausbruch wird gewartet.|";
   s = s + "Auto_WarteKerzen sagt, wieviele Kerzen nach dem letzten|";
   s = s + "Schluss vergehen muessen. 1 = erst bei der naechsten|";
   s = s + "Kerzenoeffnung, 3 = nach drei Kerzen.|";
   s = s + "|EINSTIEG AM PIVOT|";
   s = s + "2 AUSBRUCH: BUYSTOP ueber dem Pivot-Hoch, SELLSTOP unter dem|";
   s = s + "  Tief. Loest erst aus, wenn der Kurs ausbricht.|";
   s = s + "3 ABPRALLER: ueber Kreuz - BUYLIMIT am TIEF, SELLLIMIT am|";
   s = s + "  HOCH. Fuer den Handel innerhalb der Spanne, wenn der Kurs|";
   s = s + "  am Pivot abprallt statt durchzubrechen.|";
   s = s + "Liegen beide Seiten, loescht der erste Treffer den anderen.|";
   s = s + "SL und TP stehen schon beim Aufgeben fest und werden vom|";
   s = s + "AUFTRAGSPREIS gerechnet, nicht vom Kurs von jetzt - sonst|";
   s = s + "saesse der Stop nach dem Ausloesen falsch und das Risiko der|";
   s = s + "Stufe waere verfehlt.|";
   s = s + "Pivot_GueltigKerzen laesst den Auftrag verfallen, wenn nichts|";
   s = s + "passiert. Pivot_Nachziehen zieht ihn an ein neues Pivot nach.|";
   s = s + "Ein zweiter Druck auf BUY oder SELL nimmt ihn zurueck.|";
   s = s + "|WANN AUSGELOEST WIRD (Pivot_Ausloesung)|";
   s = s + "1 BERUEHREN: der Auftrag liegt am Pivot und loest MITTEN in|";
   s = s + "  der Kerze aus, sobald der Kurs ihn erreicht. Frueher drin,|";
   s = s + "  faengt aber auch jeden Fehlausbruch mit.|";
   s = s + "2 KERZENSCHLUSS (ab Werk): es liegt KEIN Auftrag im Markt.|";
   s = s + "  Der EA wartet, bis eine Kerze jenseits des Pivots|";
   s = s + "  geschlossen hat, und steigt zur NAECHSTEN Kerze zum|";
   s = s + "  Marktpreis ein. Bestaetigt, dafuer spaeter und teurer.|";
   s = s + "|WIE UEBERZEUGEND MUSS DER DURCHBRUCH SEIN?|";
   s = s + "Pivot_DB_MinProzent sagt, wieviel Prozent der Kerze jenseits|";
   s = s + "des Pivots liegen muessen. Bezug ist der KOERPER, in der|";
   s = s + "Docht-Messart die ganze Spanne.|";
   s = s + "Beispiel: Pivot 3900, Kerze oeffnet 3890. Bei 50% muss sie|";
   s = s + "bei 3910 oder hoeher schliessen, sonst zaehlt sie nicht.|";
   s = s + "100% ist dasselbe wie Messart 3 (ganze Kerze jenseits).|";
   s = s + "ACHTUNG: der Prozentwert misst die Kerze an SICH SELBST.|";
   s = s + "Eine winzige Kerze knapp ueber dem Pivot kommt leicht durch.|";
   s = s + "Dagegen hilft Pivot_DB_MinPips als absolute Untergrenze.|";
   s = s + "|DURCHBRUECHE ZAEHLEN (Pivot_Durchbrueche)|";
   s = s + "1 = sofort. 2 = der Auftrag wird erst gelegt, nachdem das|";
   s = s + "Pivot einmal durchbrochen wurde und der Kurs zurueckkam -|";
   s = s + "der naechste Durchbruch loest dann aus. Gemessen wird am|";
   s = s + "Kerzenschluss (ruhig) oder am Docht (schneller, nervoeser).|";
   s = s + "Der Zaehler faengt von vorn an, sobald sich das Pivot aendert.|";
   s = s + "|LAGE DES AUFTRAGS (Pivot_Lage)|";
   s = s + "1 = genau auf dem Pivot. 2 = darueber hinaus, der Ausbruch|";
   s = s + "ist dann bestaetigt. 3 = davor, also in die Spanne hinein -|";
   s = s + "loest frueher aus, auch bei einem Anlauf, der das Pivot gar|";
   s = s + "nicht erreicht.|";
   s = s + "|WARTESCHLANGE BEIM SPREAD|";
   s = s + "Ist beim Knopfdruck nur der Spread zu hoch, wird die Order|";
   s = s + "vorgemerkt und eroeffnet, sobald er faellt. Bis V.16 war der|";
   s = s + "Knopfdruck in diesem Fall schlicht weg. Ein zweiter Druck auf|";
   s = s + "BUY oder SELL nimmt die Vormerkung zurueck.|";
   s = s + "|MEHRERE LEITERN (Slots)|";
   s = s + "Jede Leiter laeuft fuer sich: eigene Stufe, eigenes Defizit,|";
   s = s + "eigener Durchgang. Getrennt werden sie ueber die Magic -|";
   s = s + "Leiter 1 traegt die eingestellte, Leiter 2 die naechsthoehere.|";
   s = s + "Slots_KapitalTeilen = true teilt das Kapital auf, das|";
   s = s + "GESAMTRISIKO bleibt damit gleich. Auf false bekommt JEDE|";
   s = s + "Leiter die volle Summe - bei drei Leitern das Dreifache.|";
   s = s + "Dann warnt der EA und nennt, wieviele Leitern gedeckt sind.|";
   s = s + "LeiterN_Richtung 1 = nur Long, 2 = nur Short sperrt den|";
   s = s + "Gegenknopf dieser Leiter. BUY und SELL gelten fuer die|";
   s = s + "ANGEZEIGTE Leiter. Umschalten mit L1, L2 ... ueber den|";
   s = s + "Stufen oder mit dem Knopf Leiter 1/5 unten.|";
   s = s + "RESET setzt nur die angezeigte Leiter zurueck, RESET ALL|";
   s = s + "alle Leitern und die Statistik.|";
   s = s + "|FREILAEUFER|";
   s = s + "Was nach dem Teil-Schluss stehen bleibt. Es zaehlt in Gesamt,|";
   s = s + "Tag und Statistik, aber NICHT in das Defizit des neuen|";
   s = s + "Durchgangs - sonst wuerde ein alter Rest die Leiter verfaelschen.|";
   return s;
  }

//--- FENSTER 4: das Dashboard Zeile fuer Zeile.
string HilfeDashboard()
  {
   string s = "";
   s = s + "DAS DASHBOARD - ZEILE FUER ZEILE|";
   s = s + "|KOPF|";
   s = s + "-Time: Brokerzeit. -{-PC+1H-}- sagt, wie weit sie von|";
   s = s + "der PC-Uhr abweicht.|";
   s = s + "Knoepfe oben: ON Handel scharf, EMA1..5 das EMA-Preset|";
   s = s + "(Klick schaltet durch), VW VWAP, SIG Signalpfeile,|";
   s = s + "L Kursmarken, RR R-Level-Linien, X alles zu, S Kursskala,|";
   s = s + "[-] Panel einklappen.|";
   s = s + "|MODI|";
   s = s + "-Richtung / -naechster: Richtung der Automatik und was als|";
   s = s + "naechstes kaeme. -Einstieg / -Pivot: Einstiegsart, Pivot.|";
   s = s + "-Auftrag / -SL/TP: was liegt - Limit, Pivot-Auftrag oder|";
   s = s + "Vormerkung - mit den Kursen.|";
   s = s + "|LADDER|";
   s = s + "-Init.Cap.: Kapital dieser Leiter, dahinter (Konto) oder|";
   s = s + "(fest). Rot: die Leitern riskieren mehr als das Konto.|";
   s = s + "-Leiter: angezeigte Leiter und ihre Richtungssperre.|";
   s = s + "-seit: Start des laufenden Durchgangs.|";
   s = s + "-Stufe: aktive Stufe, gelb wenn von Hand gewaehlt.|";
   s = s + "-logisch: was die Leiter selbst vorschlagen wuerde.|";
   s = s + "-zuletzt: letzte GESCHLOSSENE Stufe mit Ergebnis.|";
   s = s + "-vorher: Stufe vor der letzten Aenderung von Hand.|";
   s = s + "-Defizit: offener Verlust des Durchgangs. -Ziel: was die|";
   s = s + "Stufe holen muss (Defizit plus Puffer).|";
   s = s + "-Schwebend: S4-0.03-L/-12.40-$ = Stufe, Lots, Ergebnis.|";
   s = s + "-Zyklus: laufender Durchgang. -Zyklus letzt: der zuletzt|";
   s = s + "beendete. -Zyklen ges.: alle beendeten zusammen.|";
   s = s + "-Startkapital / -Ziel: womit die Leiter rechnet und wo sie|";
   s = s + "nach einem vollen Durchgang steht. -Stand jetzt / -bis Ziel.|";
   s = s + "|ACTIVE LADDERS (nur bei mehreren Leitern)|";
   s = s + "Je Leiter: Richtung, Stufe, Lots und Ergebnis - oder frei mit|";
   s = s + "offenem Defizit. Rechts Start- und Zielkapital.|";
   s = s + "|SESSION TARGET und DAILY GOALS|";
   s = s + "Plan aus dem Manager-Blatt. -Sessions: heute beendete|";
   s = s + "Durchgaenge von den noetigen.|";
   s = s + "-Heute / -Gestern / -Woche / -Monat: echter Profit aus der|";
   s = s + "Broker-Historie, nur die eigenen Magics.|";
   s = s + "|KNOEPFE|";
   s = s + "L1-S4: Leiter 1 auf Stufe 4. Gruen = Position offen,|";
   s = s + "rot = Defizit offen, grau = frei, weiss umrandet = angezeigt.|";
   s = s + "1:8.82/17.64: Stufe 1, Einsatz 8.82, Gewinn beim TP 17.64.|";
   s = s + "BUY / SELL: Rueckfrage mit JA = Markt, NEIN = Limit.|";
   s = s + "MAN / AUTO: Handelsmodus. PAUSE. CLOSE: alle eigenen zu.|";
   s = s + "RESET: nur diese Leiter. RESET ALL: alle und die Statistik.|";
   s = s + "-> N: zurueck auf die logische Stufe. Leiter 1/5: weiter.|";
   s = s + "|STATISTICS|";
   s = s + "-Max.-DD / -Akt.-DD: groesster und jetziger Rueckgang.|";
   s = s + "-Zyklen: heute und insgesamt beendete Durchgaenge.|";
   s = s + "|Die Schalter rechts an den Trennlinien klappen Bloecke zu.|";
   s = s + "Blau = ein Knopf-Bereich ist zu. Rot = unten zu und Pause.|";
   s = s + "|KOPFKNOEPFE IM EINZELNEN|";
   s = s + "ON Handel scharf. A Hand/Automatik. EMA1-5, VW, SIG, L, RR|";
   s = s + "schalten Linien und Pfeile. X schliesst ALLE Leitern,|";
   s = s + "S haelt die Kursskala fest, [-] klappt das Panel ein.|";
   s = s + "L2BE: SL der angezeigten Leiter auf Einstieg plus Puffer.|";
   s = s + "A2BE: dasselbe fuer alle Leitern.|";
   s = s + "L-TP50 / A-TP50: schliesst den eingestellten Anteil|";
   s = s + "(Teil_Knopf_Prozent) der angezeigten bzw. aller Leitern.|";
   s = s + "L-SL / L-TP: gibt SL bzw. TP der angezeigten Leiter frei -|";
   s = s + "gelb heisst frei, gruen heisst fixiert. Linie im Chart|";
   s = s + "ziehen, nochmal druecken uebernimmt den neuen Stand.|";
   s = s + "Bei mehreren Leitern steht die Nummer im Knopf: L2-SL.|";
   s = s + "Kopf_Reihen 1-3 verteilt die Knoepfe auf mehrere Reihen.|";
   s = s + "|NEUE ZEILEN|";
   s = s + "-Spread-Tag: kleinster, groesster und mittlerer Spread|";
   s = s + "des Tages, wie im Manager V.241.|";
   s = s + "-Lot-Grenze: ab welcher Stufe das Broker-Maximum an Lot|";
   s = s + "nicht mehr reicht. Rot heisst: diese Stufe wird gekappt.|";
   s = s + "-Aktiv-Kapital: wieviel Kapital die Leitern wirklich|";
   s = s + "umsetzen koennen, gegen das, was da ist.|";
   s = s + "-Netto-zus. in ALL LADDERS: Schwebend minus Defizit ueber|";
   s = s + "alle Leitern - also was bei alles-zu herauskaeme. Daneben|";
   s = s + "dasselbe fuer einen Druck auf A-TP und auf A2BE.|";
   return s;
  }

//--- FENSTER 5: die wichtigsten Einstellungen je Arbeitsweise.
string HilfeEinrichtung()
  {
   string s = "";
   s = s + "SO STELLST DU ES EIN|";
   s = s + "|1. LEITER VON HAND|";
   s = s + "HandelsModus 1. Kapital eintragen oder Kapital_Quelle 1|";
   s = s + "(Kontostand). StufenAnzahl und ChanceRisiko waehlen.|";
   s = s + "Stufe per Knopf waehlen, BUY oder SELL druecken. Nach einem|";
   s = s + "Verlust setzt die Leiter die naechste Stufe selbst.|";
   s = s + "PlusStop_Regel: schliesst eine Stufe im Plus, deckt aber|";
   s = s + "nicht alles - 1 gleiche Stufe, 2 Stufe 1, 3 Stufe 1 nur|";
   s = s + "wenn der Gewinn den letzten Verlust uebersteigt.|";
   s = s + "|2. AUTOMATIK|";
   s = s + "HandelsModus 2, Auto_Richtung und Auto_WarteKerzen.|";
   s = s + "Auto_MaxLeitern begrenzt, wieviele Leitern gleichzeitig laufen.|";
   s = s + "|3. EINSTIEG AM PIVOT|";
   s = s + "Einstieg_Art 2 Ausbruch oder 3 Abpraller, Pivot_Kerzen,|";
   s = s + "Pivot_Ausloesung 2 = erst nach Kerzenschluss.|";
   s = s + "|4. MEHRERE LEITERN|";
   s = s + "Slots_Anzahl. Slots_KapitalTeilen = true teilt das Kapital.|";
   s = s + "LeiterN_Richtung 1 = nur Long, 2 = nur Short.|";
   s = s + "BUY / SELL gelten fuer die angezeigte Leiter.|";
   s = s + "|5. SCHUTZ|";
   s = s + "SL_Hand 1: jede Aenderung des SL von Hand wird zurueckgesetzt.|";
   s = s + "TP_Schutz_An: der TP ebenso.|";
   s = s + "Overshoot: Kurs hinter dem SL -> Gnadenfrist 180 s, harte|";
   s = s + "Notbremse ab 3 R gegen den Einstieg.|";
   s = s + "Sicherung_Modus 2: schliessen bei Verlust plus Aufschlag.|";
   s = s + "Sicherung_Modus 3: SL so ziehen, dass Verlust plus Aufschlag|";
   s = s + "gesichert ist - der Trade laeuft weiter zum TP.|";
   s = s + "|6. LIMIT PER KNOPF|";
   s = s + "Limit_Anbieten. Abstand: Limit_Abstand_BTC (1000 Pips|";
   s = s + "= 10 im Kurs), Limit_Abstand_Gold (100 Pips = 1.00),|";
   s = s + "sonst Limit_AbstandPips. 1 Pip = 0.01 bei 2 und 3|";
   s = s + "Nachkommastellen, sonst 1 Point.|";
   s = s + "In der Kauf-Rueckfrage NEIN = Limit-Auftrag.|";
   s = s + "|7. FREILAEUFER|";
   s = s + "Waechter-Modus 2 oder 3 mit weiterem TP: die Deckung wird|";
   s = s + "herausgenommen, der Rest laeuft frei weiter.|";
   s = s + "|8. CHART|";
   s = s + "EMA_Preset 1 bis 5, der EMA-Knopf schaltet durch.|";
   s = s + "Signalpfeile, Kursmarken, R-Level-Linien, Sweeps,|";
   s = s + "Extrempunkte und das OsMA-Feld sind ab Werk aus.|";
   s = s + "|9. BREAK-EVEN UND TEILSCHLUSS VON HAND|";
   s = s + "L2BE / A2BE ziehen den SL auf Einstieg plus Puffer:|";
   s = s + "BE_Puffer_BTC 100 Pips (= 1.00 im Kurs), BE_Puffer_Gold 10,|";
   s = s + "sonst BE_PufferPips. BE_Kosten_Mit rechnet Kommission und|";
   s = s + "Swap dazu, BE_MitFrei nimmt Freilaeufer mit. Ein SL, der|";
   s = s + "schon besser steht, bleibt; zu nah am Kurs wird uebersprungen.|";
   s = s + "L-TP50 / A-TP50 schliessen Teil_Knopf_Prozent der offenen|";
   s = s + "Lots. Mehrfach druecken halbiert immer den Rest.|";
   s = s + "Ist das Defizit danach gedeckt, wird der Rest Freilaeufer|";
   s = s + "und die Leiter beginnt wieder bei Stufe 1.|";
   s = s + "Teil_RestFreigeben = true gibt den Rest IMMER frei, auch bei|";
   s = s + "offenem Defizit - die naechste Stufe deckt es dann.|";
   s = s + "|10. SL UND TP VON HAND VERSCHIEBEN|";
   s = s + "Dauerhaft ueber die Einstellungen: SL_Hand 1 gesperrt,|";
   s = s + "2 nur enger erlaubt, 3 frei. TP_Schutz_An fuer den TP.|";
   s = s + "Fuer einen Griff zwischendurch die Knoepfe L-SL und L-TP:|";
   s = s + "freigeben, Linie ziehen, wieder fixieren. Gilt je Leiter.|";
   s = s + "|11. SL FOLGT DEM ATR|";
   s = s + "SL_ATR_Folge 1 = SL bleibt wie beim Einstieg (ab Werk).|";
   s = s + "2 = der SL folgt dem laufenden ATR, am Einstieg verankert,|";
   s = s + "wie Modus 2 im Manager. SL_ATR_Aufweiten erlaubt auch den|";
   s = s + "Weg nach hinten, aber nur solange der SL im Verlust steht.|";
   s = s + "ATR_Schicht 1 = letzte geschlossene Kerze, 0 = laufende.|";
   s = s + "ATR_Glaettung 1 Wilder, 2 SMA, 3 EMA.|";
   s = s + "|12. KAPITAL UND LOT-GRENZE|";
   s = s + "Kapital_Quelle 1 nimmt den Kontostand, 2 den festen Betrag.|";
   s = s + "Slots_KapitalTeilen verteilt es auf die Leitern.|";
   s = s + "Der Broker begrenzt die Lots (bei BTC oft 100). Die Zeilen|";
   s = s + "-Lot-Grenze und -Aktiv-Kapital zeigen, ob die obersten|";
   s = s + "Stufen noch passen. Kapital_MaxAuto = true begrenzt das|";
   s = s + "Kapital von selbst darauf.|";
   s = s + "|13. R-LINIEN IM CHART|";
   s = s + "MRL_Active zeichnet Entry, SL und Ziel an der EIGENEN|";
   s = s + "Position, MRL_ExtendBars Kerzen weit, MRL_Width dick.|";
   s = s + "MRL_Stufen zeigt zusaetzlich die Stufen aus Abschnitt 41,|";
   s = s + "ihre Werte stehen in Abschnitt 126 (z.B. -2.3 statt -2).|";
   s = s + "Ab Werk an: 1R gelb, 1.5R weiss gestrichelt, 2R gruen.|";
   s = s + "Linienart: MRL_Style, MRL_StufenStyle, MRL_HalbStyle -|";
   s = s + "halbe Stufen sind ab Werk gestrichelt. Dasselbe am|";
   s = s + "Signalpfeil ueber RRL_Style, RRL_LevelStyle, RRL_HalbStyle.|";
   s = s + "|14. VWAP-SIGNALE|";
   s = s + "VWS_Active zeichnet Vorwarn-Punkt und Einstiegs-Pfeil.|";
   s = s + "Ein Punkt ohne Pfeil verschwindet wieder: VWS_WarnWegKerzen,|";
   s = s + "0 = sobald das Setup verfaellt (VWS_MaxKerzen).|";
   s = s + "Farben VWS_WarnFarbeLong gruen und VWS_WarnFarbeShort rot.|";
   s = s + "VWS_Warn_Zeigen und VWS_Pfeil_Zeigen schalten sie einzeln.|";
   s = s + "|15. PANEL|";
   s = s + "Dashboard_Breite 655, Dashboard_BreiteAuto macht es breiter,|";
   s = s + "wenn eine Zeile sonst ueber den Rahmen liefe - die|";
   s = s + "Kopfleiste zaehlt mit. Dashboard_AutoHoehe rechnet die Hoehe.|";
   s = s + "Dashboard_UeberschriftGroesse ist die Schrift der Trennlinien.|";
   s = s + "|16. STUFEN IM LAUFENDEN TRADE (V.47, Abschnitte 85-110)|";
   s = s + "Aus dem Manager V.241, ab Werk AUS (Stufen_Aktiv). Nicht die|";
   s = s + "Risiko-Stufen der Leiter: sie ziehen den SL EINES Trades.|";
   s = s + "BE-Stufe 1-10: ab Ausloeser SL auf Einstieg + X, auf Wunsch|";
   s = s + "ein Teilschluss. TS-Stufe 1-10: SL folgt dem Kurs im Abstand.|";
   s = s + "Werte in R (Abstand Einstieg-SL beim Einstieg) oder Pips.|";
   s = s + "Teilprofit-Leiter PT01-PT10, Einzel- und Alle-Schluss bei|";
   s = s + "Gewinn/Verlust. Der SL wandert nur in Gewinnrichtung.|";
   s = s + "|17. TP AUFWEITEN, SL AUFS ZIEL, FREILAEUFER (V.47)|";
   s = s + "TPW_Aktiv: ab TPW_AbR (unter dem TP!) TP auf TPW_AufR.|";
   s = s + "SLZ_Aktiv: ab SLZ_AbR SL auf SLZ_AufR - 2 R = Ziel der Stufe.|";
   s = s + "Frei_SL2BE (ab Werk aus): Freilaeufer bekommen SL auf|";
   s = s + "Break-Even plus Puffer oder auf Frei_SL_R.|";
   s = s + "|18. TAGESZIEL UND MARGIN (V.47)|";
   s = s + "ZyklusEnde 5 pausiert nur bis zum naechsten Handelstag|";
   s = s + "(Tagesstop_AutoWeiter). StopTag_Bezug 2 rechnet Prozent vom|";
   s = s + "Kontostand zu Tagesbeginn. Lot_MargePruefen laesst Orders aus,|";
   s = s + "fuer die die Margin nicht reicht. -Lot-Grenze meldet, wenn|";
   s = s + "Stufe 1 unter dem Mindest-Lot liegt und ab welchem Kapital.|";
   s = s + "|19. RICHTUNGSFILTER (V.48, Abschnitte 5-14)|";
   s = s + "Zehn Filter fuer den AUTOMATIK-Einstieg, ab Werk alle AUS.|";
   s = s + "Sie pruefen nur, ob die Seite aus Auto_Richtung gerade|";
   s = s + "erlaubt ist. Sperrt einer, wartet die Automatik; der Grund|";
   s = s + "steht bei -Auto-Status:. Offene Trades bleiben unberuehrt.|";
   s = s + "1 Trend: schnelle MA ueber langsamer (H1 8/100) = Long.|";
   s = s + "2 Einstieg: Kurs ueber der kurzen MA (M5 8) = Long.|";
   s = s + "3 Abstand: mehr als X ATR ueber der MA = kein Long.|";
   s = s + "4 Tagestrend: Tages-Open, Vortag-Close, MA H4 - UND/ODER.|";
   s = s + "5 Schutz: kein Long knapp unter altem Hoch, Long erst nach|";
   s = s + "Ruecksetzer. Abstaende in ATR (passt fuer Gold und BTC).|";
   s = s + "6 RSI: Long nur, wenn der RSI kuerzlich unter X war.|";
   s = s + "7 MA-Seite, 8 MA-Steigung, 9 HILO: mit oder gegen Trend.|";
   s = s + "Achtung: 7 gegen Trend und 8 mit Trend widersprechen sich.|";
   s = s + "10 Zeit: Wochentage und Uhrzeit in BROKERZEIT.|";
   s = s + "Pruefung gegen den Bid, Kerzenwerte ab der letzten|";
   s = s + "geschlossenen Kerze, wo es darauf ankommt.|";
   s = s + "|20. NEU IN V.49 (Abschnitte 4 und 15-17)|";
   s = s + "11 Kerzen in Folge: erst nach N gleichfarbigen Kerzen, auf|";
   s = s + "bis zu 3 Zeitrahmen (z.B. 7 x M1 UND 2 x M5). Modus 2 =|";
   s = s + "gegen den Trend: nach roten Kerzen Long.|";
   s = s + "12 Anteil gruen/rot der letzten N Kerzen (Anzahl, Koerper,|";
   s = s + "Druck mit Dochten, Balance of Power), bis 3 Bloecke.|";
   s = s + "13 Mean Reversion: Long nur weit UNTER der MA (ATR, Std.-|";
   s = s + "Abw., Prozent oder CCI). Widerspricht Trendfiltern.|";
   s = s + "Abschnitt 4: eigene Pause nach Gewinn/Verlust, laengere|";
   s = s + "Pause nach N Verlusten/Gewinnen in Folge, Mindestabstand|";
   s = s + "zum letzten Trade auch in ATR. Ab Werk wie V.48.|";
   s = s + "|21. NEU IN V.50: MARKTPHASE (Abschnitt 18)|";
   s = s + "14 Marktphase fragt nicht nach der Richtung, sondern ob der|";
   s = s + "Markt LAEUFT oder PENDELT - gegen Seitwaertsphasen, in denen|";
   s = s + "die Leiter mehrfach ausgestoppt wird. Bis zu drei Messungen|";
   s = s + "gleichzeitig (UND) oder eine davon reicht (ODER).|";
   s = s + "Methoden: 1 ADX | 2 Choppiness Index | 3 Kaufman-Effizienz|";
   s = s + "4 R-Quadrat der Regression | 5 ATR kurz gegen ATR lang|";
   s = s + "6 Bollinger-Bandbreite | 7 Kanalbreite in ATR|";
   s = s + "8 Autokorrelation | 9 Varianz-Verhaeltnis | 10 Steigung/ATR.|";
   s = s + "Vergleich 1 = Messwert MEHR als die Schwelle (Trend|";
   s = s + "verlangen), 2 = WENIGER (Ruhe verlangen).|";
   s = s + "Filt_Phase_Perzentil macht aus der Schwelle einen RANG: 80 =|";
   s = s + "nur die obersten 20 % der letzten Filt_Phase_RangFenster|";
   s = s + "Kerzen. Passt sich Gold, BTC und ruhigen Monaten selbst an.|";
   s = s + "Gerechnet wird je Kerze einmal, nur mit geschlossenen Kerzen.|";
   s = s + "Fehlt die Geschichte, sperrt der Filter und sagt -nicht|";
   s = s + "messbar- - dann Zeitrahmen oder Periode kleiner waehlen.|";
   s = s + "Filt_NurStufe1: alle Filter gelten nur fuer Stufe 1, ab|";
   s = s + "Stufe 2 fasst die Leiter ungefiltert nach.|";
   s = s + "|22. NEU IN V.51: DASHBOARD MIT KAESTEN|";
   s = s + "Titel und Ueberschriften stehen mittig in Kaesten wie im|";
   s = s + "ORB-Manager (Dashboard_Kaesten, Farbe_Kasten, Farbe_KastenBG,|";
   s = s + "Farbe_KastenText, Kasten_Polster). false = Stil bis V.50.|";
   s = s + "Der Titel bleibt eingeklappt immer sichtbar und sitzt mittig.|";
   s = s + "Unter zugeklapptem STAGES keine Leerzeile mehr.|";
   s = s + "|23. NEU IN V.52: KOPF WIE IM ORB-MANAGER|";
   s = s + "Titel allein in der ersten Reihe, mittig, Linien links und|";
   s = s + "rechts. Darunter mittig die Kopfknoepfe. Ueberschriften|";
   s = s + "groesser und mit Luft: Kasten_TitelGroesse,|";
   s = s + "Kasten_SchriftGroesse, Kasten_Luft, Kasten_KopfAbstand.|";
   return s;
  }

void StartFenster()
  {
   if(!Popup_BeiTFWechsel && IstChartWechsel())
     {
      Print("[WW] Startfenster uebersprungen: nur Wechsel der Zeiteinheit oder des Symbols.");
      return;
     }
   if(PopupGesperrt())
     {
      Print("[WW] Startfenster unterdrueckt (Popup_SperreMin).");
      return;
     }

   string titel = StringConcatenate("-WealthWarriors-EA-", WW_VERSION, "-");
   if(Popup_1_Zeigen)
      ZeigePopup(titel, StringConcatenate("-VrilyaSS-WealthWarriors-EA-",
                 WW_VERSION, "-", WW_DATUM, "-|Risiko-Leiter nach dem Wealth Warriors ",
                 "Trade Manager V3.0.12.|Symbol ", g_sym, "   Magic ",
                 IntegerToString(Magic)), (int)Popup_1_Stil);
   //--- Riskieren die Leitern zusammen mehr als das Konto? Dann gleich
   //--- beim Start sagen, nicht erst beim ersten Kauf.
   string warnS = KapitalWarnung();
   if(warnS != "")
     {
      Log.Schreib(warnS);
      string warnP = warnS;
      StringReplace(warnP, "\n", Popup_Umbruch);
      ZeigePopup(titel + "Kapital-", warnP, (int)POPUP_ALERT);
     }
   if(Popup_2_Zeigen)
      ZeigePopup(titel + "Einstellungen-",
                 HilfeEinstellungen() + HilfeWarnungen(), (int)Popup_2_Stil);
   if(Popup_3_Zeigen)
      ZeigePopup(titel + "Modi-", HilfeModi(), (int)Popup_3_Stil);
   if(Popup_4_Zeigen)
      ZeigePopup(titel + "Dashboard-erklaert-", HilfeDashboard(), (int)Popup_4_Stil);
   if(Popup_5_Zeigen)
      ZeigePopup(titel + "So-stellst-du-es-ein-", HilfeEinrichtung(), (int)Popup_5_Stil);
  }

//==================================================================
//  RUECKFRAGEN
//==================================================================
//==================================================================
//  RUECKFRAGEN AUSRICHTEN (V.36)
//  Windows zeigt die Rueckfragen in einer PROPORTIONALEN Schrift. Mit
//  Leerzeichen aufgefuellte Beschriftungen ("Asset:             ")
//  standen darum schief - ein "i" ist schmaler als ein "W". Jetzt wird
//  jede Beschriftung in der Fensterschrift GEMESSEN und je Absatz auf
//  dieselbe Breite gebracht: die Werte stehen auf einer Linie.
//  Erkannt wird eine Zeile "Beschriftung:  Wert" am ersten Doppelpunkt
//  mit mindestens zwei Leerzeichen dahinter. Die Breite des Fensters
//  bestimmt Windows selbst, nach der laengsten Zeile.
//==================================================================
double FragePx(string t)
  {
   if(t == "") return 0.0;
   int g = Frage_SchriftGroesse; if(g < 6) g = 6;
   TextSetFont(Frage_Schrift, -g * 10);
   uint w = 0, h = 0;
   if(!TextGetSize(t, w, h)) return StringLen(t) * 6.0;
   return (double)w;
  }

//--- Wo die Beschriftung endet, einschliesslich Doppelpunkt. -1 = keine.
int FrageLabelEnde(string z)
  {
   //--- V.45: schon EIN Leerzeichen nach dem Doppelpunkt genuegt. Bis V.44
   //--- verlangte die Erkennung zwei - Zeilen wie "Defizit: 0.00-$" blieben
   //--- deshalb ganz ohne Ausrichtung stehen.
   int pos = StringFind(z, ": ");
   if(pos > 0 && pos <= 30) return pos + 1;
   //--- V.37: auch Zeilen wie "JA          = sofort zum Markt". Die
   //--- Beschriftung endet vor den Leerzeichen, der Wert beginnt mit "=".
   int gl = StringFind(z, "  = ");
   if(gl > 0 && gl <= 30) return gl;
   return -1;
  }

string FrageAusrichten(string text)
  {
   if(!Frage_Ausrichten) return text;
   string zeilen[];
   int n = StringSplit(text, '\n', zeilen);
   if(n <= 1) return text;
   //--- Breite eines Leerzeichens und eines Haarspatiums (rund 1 px) fuer
   //--- den Feinabgleich. Einzeln gemessen liefert TextGetSize 0, darum
   //--- als Differenz zwischen zwei Buchstaben.
   double wSp = FragePx("a a") - FragePx("aa");
   if(wSp <= 0.0) wSp = 3.0;
   string haar  = ShortToString(0x200A);
   double wHaar = FragePx("a" + haar + "a") - FragePx("aa");
   if(wHaar <= 0.0) wHaar = 1.0;

   //--- V.45: mit Frage_SpalteGlobal gilt EINE Wertespalte fuer das ganze
   //--- Fenster. Sonst wird wie bis V.44 je Absatz ausgerichtet.
   double globB = 0.0;
   if(Frage_SpalteGlobal)
      for(int g = 0; g < n; g++)
        {
         int eg = FrageLabelEnde(zeilen[g]);
         if(eg < 0) continue;
         double wg = FragePx(StringSubstr(zeilen[g], 0, eg));
         if(wg > globB) globB = wg;
        }

   int a = 0;
   while(a < n)
     {
      //--- Ein Absatz reicht bis zur naechsten leeren Zeile.
      int b = a;
      while(b < n && StringLen(zeilen[b]) > 0) b++;
      double maxB = globB;
      for(int i = a; i < b; i++)
        {
         int e = FrageLabelEnde(zeilen[i]);
         if(e < 0) continue;
         double wl = FragePx(StringSubstr(zeilen[i], 0, e));
         if(wl > maxB) maxB = wl;
        }
      if(maxB > 0.0)
        {
         int luft = Frage_SpalteExtra; if(luft < 0) luft = 0; if(luft > 20) luft = 20;
         double ziel = maxB + (double)luft * wSp;
         for(int j = a; j < b; j++)
           {
            int e2 = FrageLabelEnde(zeilen[j]);
            if(e2 < 0) continue;
            string lab  = StringSubstr(zeilen[j], 0, e2);
            string wert = StringSubstr(zeilen[j], e2);
            while(StringLen(wert) > 0 && StringGetCharacter(wert, 0) == ' ')
               wert = StringSubstr(wert, 1);
            double w2  = FragePx(lab);
            string pad = "";
            int    k   = 0;
            while(w2 + wSp   <= ziel && k < 200) { pad = pad + " ";  w2 += wSp;   k++; }
            while(w2 + wHaar <= ziel && k < 400) { pad = pad + haar; w2 += wHaar; k++; }
            zeilen[j] = lab + pad + wert;
           }
        }
      a = b + 1;
     }
   string s = "";
   for(int m = 0; m < n; m++)
     {
      s = s + zeilen[m];
      if(m < n - 1) s = s + "\n";
     }
   return s;
  }

//--- V.39: Text der Rueckfrage beim Umstellen der Order-Art (Knoepfe M / L / K).
//--- Ein eigener Text aus Text_Frage_M / _L / _K ersetzt ihn. "|" wird dort
//--- zum Zeilenumbruch - MT4-Eingaben koennen keinen Umbruch enthalten.
string OrderArtFrage(int art)
  {
   string eigen = (art == OA_LIMIT ? Text_Frage_L : (art == OA_KERZE ? Text_Frage_K : Text_Frage_M));
   if(eigen != "")
     {
      StringReplace(eigen, "|", "\n");
      return eigen;
     }
   return StringConcatenate("Order-Art auf ", OrderArtName(art), " umstellen?\n\n",
                            OrderArtErklaerung(art));
  }

//--- V.40: Hinweis, wenn die gedrueckte Order-Art schon eingestellt ist.
//--- Dieselben Angaben wie beim Umstellen - nur ohne Frage.
string OrderArtBereits(int art)
  {
   return StringConcatenate("Order-Art ", OrderArtName(art), " ist bereits eingestellt.\n\n",
                            OrderArtErklaerung(art));
  }

string OrderArtName(int art)
  {
   if(art == OA_LIMIT) return "2-LIMIT";
   if(art == OA_KERZE) return "3-KERZEN-OPEN";
   return "1-MARKET";
  }

void OrderArtBereitsMelden(int art)
  {
   if(!Hinweis_OrderArtAktiv) return;
   if(IsTesting() || IsOptimization() || IsVisualMode()) return;
   MessageBox(FrageAusrichten(OrderArtBereits(art)), "Order-Art", MB_OK | MB_ICONINFORMATION);
  }

//--- Was BUY und SELL mit dieser Order-Art tun und wo man es einstellt.
string OrderArtErklaerung(int art)
  {
   if(art == OA_LIMIT)
     {
      double abst = LimitAbstand();
      string cur  = SymbolInfoString(g_sym, SYMBOL_CURRENCY_PROFIT);
      string eh   = ((cur == "USD" || cur == "") ? "-$" : "-" + cur);
      return StringConcatenate(
         "BUY und SELL setzen danach einen LIMIT-Auftrag:\n",
         "BUY LIMIT unter dem Kurs, SELL LIMIT darueber.\n\n",
         "Abstand fuer ", g_sym, ":  ", DoubleToString(abst, 0), "-Pips (=",
         DoubleToString(abst * Sym.PipSize(), g_digits), eh, " im Kurs)\n\n",
         "Einstellbar unter 6. LIMIT-ORDER UEBER BUY/SELL:\n",
         "Limit_Abstand_BTC:  ", DoubleToString(Limit_Abstand_BTC, 0), "-Pips\n",
         "Limit_Abstand_Gold:  ", DoubleToString(Limit_Abstand_Gold, 0), "-Pips\n",
         "Limit_AbstandPips:  ", DoubleToString(Limit_AbstandPips, 0), "-Pips (alle anderen Symbole)");
     }
   if(art == OA_KERZE)
      return StringConcatenate(
         "BUY und SELL warten danach auf das naechste ", KerzenOpenTxt(), "-Open\n",
         "und eroeffnen beim ersten Tick der neuen Kerze zum Markt.\n",
         "Die laufende Kerze hat noch ", KerzenRestTxt(), ".\n\n",
         "Einstellbar unter 7. ORDER-ART UEBER KNOEPFE (M / L / K):\n",
         "Kerzen_Open_TF:  ", KerzenOpenTxt(), "\n",
         "Kerzen_Open_MaxSek:  ",
         (Kerzen_Open_MaxSek > 0 ? IntegerToString(Kerzen_Open_MaxSek) + "-s" : "0 (ohne Grenze)"));
   return StringConcatenate(
      "BUY und SELL eroeffnen danach SOFORT zum aktuellen Kurs.\n",
      (Warte_Spread_An
       ? StringConcatenate("Ist der Spread zu hoch, wird die Order vorgemerkt und eroeffnet,\n",
                           "sobald er faellt (laengstens ", IntegerToString(Warte_Spread_Sek), "-s).")
       : "Ist der Spread zu hoch, wird der Knopfdruck verworfen (Warte_Spread_An ist aus)."));
  }

bool Rueckfrage(bool an, string titel, string text)
  {
   if(!an) return true;
   //--- Im Tester und in der Optimierung gibt es keine Dialoge.
   if(IsTesting() || IsOptimization() || IsVisualMode()) return true;
   int a = MessageBox(FrageAusrichten(text), titel, MB_YESNO | MB_ICONQUESTION);
   return (a == IDYES);
  }

//==================================================================
//  CHART-GRAFIK ZEICHNEN
//==================================================================
//--- Reihenfolge = Ebenen: was zuerst angelegt wird, liegt hinten.
//--- VWAP (in Indi.Zeichne) -> EMAs -> Kursmarken -> Signale mit R-Level
//--- -> Sweeps -> Extrempunkte. Das OsMA-Feld sitzt am Chartrand.
//==================================================================
//  13k-02b. R-LEVEL AN DER EIGENEN OFFENEN POSITION
//  Nicht am Signalpfeil wie RRL, sondern an dem, was WIRKLICH offen
//  ist: Einstiegskurs, Stop und Ziel des Trades. Auch ein Trade, den
//  du selbst ueber BUY oder SELL eroeffnet hast, bekommt sie.
//  1 R ist der Abstand Einstieg -> Stop. Fehlt der Stop, kann nichts
//  gerechnet werden und es wird nur der Einstieg gezeichnet.
//==================================================================
string MRL_Head(int ticket) { return "WWG_MRL_" + IntegerToString(ticket) + "_"; }

//--- Alle Linien wieder weg.
void MRL_RemoveAll()
  {
   for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i);
      if(StringFind(nm, "WWG_MRL_") == 0) ObjectDelete(0, nm);
     }
  }

//--- Die Linien EINES Tickets wieder weg.
void MRL_Remove(int ticket)
  {
   string kopf = MRL_Head(ticket);
   for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i);
      if(StringFind(nm, kopf) == 0) ObjectDelete(0, nm);
     }
  }

//--- Eine waagerechte Strecke mit Beschriftung.
void MRL_Line(int ticket, int seq, datetime t1, datetime t2, double preis,
              string txt, color clr, int stil = -1)
  {
   if(preis <= 0.0) return;
   string nm = MRL_Head(ticket) + "L" + IntegerToString(seq);
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_TREND, 0, t1, preis, t2, preis)) return;
      g_MACreated = true;
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT,  false);
      ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
     }
   //--- V.43: Linienart einstellbar. -1 = die Art der Hauptlinien.
   ObjectSetInteger(0, nm, OBJPROP_STYLE, (stil >= 0 ? stil : (int)MRL_Style));
   ObjectSetInteger(0, nm, OBJPROP_TIME1,  t1);
   ObjectSetDouble (0, nm, OBJPROP_PRICE1, preis);
   ObjectSetInteger(0, nm, OBJPROP_TIME2,  t2);
   ObjectSetDouble (0, nm, OBJPROP_PRICE2, preis);
   ObjectSetInteger(0, nm, OBJPROP_COLOR,  clr);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH,  (MRL_Width > 0 ? MRL_Width : 1));
   ObjectSetInteger(0, nm, OBJPROP_BACK,   MRL_Background);

   if(!MRL_Labels || txt == "") return;
   string nt = MRL_Head(ticket) + "T" + IntegerToString(seq);
   if(ObjectFind(0, nt) < 0)
     {
      if(!ObjectCreate(0, nt, OBJ_TEXT, 0, t2, preis)) return;
      g_MACreated = true;
      ObjectSetInteger(0, nt, OBJPROP_ANCHOR,     ANCHOR_LEFT);
      ObjectSetInteger(0, nt, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nt, OBJPROP_HIDDEN,     true);
     }
   ObjectSetInteger(0, nt, OBJPROP_TIME1,  t2);
   ObjectSetDouble (0, nt, OBJPROP_PRICE1, preis);
   ObjectSetText(nt, " " + txt, MRL_FontSize, "Arial", clr);
  }

//--- Gehoert diese Magic zu uns?
bool MRL_EigeneMagic(int mg)
  {
   return (mg >= SlotMagic(0) && mg <= SlotMagic(SlotsAktiv() - 1));
  }

//--- Alle offenen Positionen durchgehen und ihre Linien setzen.
//--- Geschlossene Tickets verlieren ihre Linien wieder.
void MRL_UpdateAll()
  {
   if(!MRL_Active) { MRL_RemoveAll(); return; }

   //--- Erst aufraeumen: was nicht mehr offen ist, fliegt raus.
   int offen[64];
   ArrayInitialize(offen, 0);
   int anzOffen = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != g_sym) continue;
      if(OrderType() > OP_SELL)  continue;
      if(!MRL_EigeneMagic(OrderMagicNumber()) && !MRL_FremdeTrades) continue;
      if(anzOffen < 64) { offen[anzOffen] = OrderTicket(); anzOffen++; }
     }
   for(int o = ObjectsTotal(0, -1, -1) - 1; o >= 0; o--)
     {
      string nm = ObjectName(0, o);
      if(StringFind(nm, "WWG_MRL_") != 0) continue;
      string rest = StringSubstr(nm, 8);
      int us = StringFind(rest, "_");
      if(us <= 0) continue;
      int tk = (int)StringToInteger(StringSubstr(rest, 0, us));
      bool da = false;
      for(int k = 0; k < anzOffen; k++) if(offen[k] == tk) { da = true; break; }
      if(!da) ObjectDelete(0, nm);
     }

   int tf = Period();
   for(int j = 0; j < anzOffen; j++)
     {
      if(!OrderSelect(offen[j], SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int    tk    = OrderTicket();
      bool   kauf  = (OrderType() == OP_BUY);
      double entry = OrderOpenPrice();
      double sl    = OrderStopLoss();
      double tp    = OrderTakeProfit();

      //--- Von der Einstiegskerze aus nach rechts, oder ab jetzt.
      datetime t1 = (MRL_VonEinstieg ? OrderOpenTime() : iTime(g_sym, tf, 0));
      int bars = (MRL_ExtendBars > 0 ? MRL_ExtendBars : 1);
      datetime t2 = t1 + bars * tf * 60;
      //--- Die Linie soll nie VOR dem Kurs enden, sonst sieht man nichts.
      datetime tJetzt = iTime(g_sym, tf, 0) + tf * 60;
      if(t2 < tJetzt) t2 = tJetzt;

      int seq = 0;
      MRL_Line(tk, seq, t1, t2, entry, "Entry", MRL_EntryColor); seq++;

      if(sl > 0.0)
        {
         MRL_Line(tk, seq, t1, t2, sl, "SL", MRL_SlColor); seq++;
         double r = MathAbs(entry - sl);
         if(r > 0.0)
           {
            if(MRL_Zeige_1R)
              {
               double p1 = (kauf ? entry + r : entry - r);
               MRL_Line(tk, seq, t1, t2, p1, "1R", MRL_TpColor); seq++;
              }
            //--- Die Ziellinie: entweder R-Vielfaches oder der echte TP.
            double zielR = MRL_Ziel_R;
            double pz    = 0.0;
            string tz    = "";
            if(zielR > 0.0)
              {
               pz = (kauf ? entry + zielR * r : entry - zielR * r);
               tz = StringConcatenate("TP ", DoubleToString(zielR, 1), "R");
              }
            else if(tp > 0.0)
              {
               pz = tp;
               tz = StringConcatenate("TP ", DoubleToString(MathAbs(tp - entry) / r, 1), "R");
              }
            if(pz > 0.0) { MRL_Line(tk, seq, t1, t2, pz, tz, MRL_TpColor); seq++; }
            if(MRL_Zeige_3R)
              {
               double p3 = (kauf ? entry + 3.0 * r : entry - 3.0 * r);
               MRL_Line(tk, seq, t1, t2, p3, "3R", MRL_TpColor); seq++;
              }
            //--- V.42: die einzelnen Stufen auch an der eigenen Position.
            //--- Schalter und Farben unter 27. R-LEVEL: DIE EINZELNEN STUFEN,
            //--- Werte unter 84. R-LEVEL: STUFENWERTE. Bis V.41 wirkten sie nur
            //--- an den Signalpfeilen. Was schon als TP, 1R oder 3R dasteht und
            //--- -1R auf dem SL kommen nicht doppelt.
            if(MRL_Stufen)
              {
               for(int lv = 0; lv < 17; lv++)
                 {
                  if(!RRL_OnOf(lv)) continue;
                  double mv = RRL_MultOf(lv);
                  if(MathAbs(mv) < 0.0001) continue;
                  if(zielR > 0.0 && MathAbs(mv - zielR) < 0.0001) continue;
                  if(MRL_Zeige_1R && MathAbs(mv - 1.0) < 0.0001) continue;
                  if(MRL_Zeige_3R && MathAbs(mv - 3.0) < 0.0001) continue;
                  if(RRL_SLIsMinus1R && MathAbs(mv + 1.0) < 0.0001) continue;
                  double pv = (kauf ? entry + mv * r : entry - mv * r);
                  bool   halb = (MathAbs(mv - MathRound(mv)) > 0.0001);
                  MRL_Line(tk, seq, t1, t2, pv, RRL_NameOf(lv), RRL_ColorOf(lv),
                           (int)(halb ? MRL_HalbStyle : MRL_StufenStyle)); seq++;
                 }
              }
           }
        }
      else if(tp > 0.0)
        {
         //--- Ohne Stop laesst sich kein R rechnen - dann nur der TP.
         MRL_Line(tk, seq, t1, t2, tp, "TP", MRL_TpColor); seq++;
        }
     }
  }

//--- Welche Ebene eine Gruppe hat. Bei Modus 4 zaehlen die Zahlen,
//--- sonst die feste Reihenfolge des Modus.
int EbeneVon(int gruppe)
  {
   //--- gruppe: 0 EMA, 1 VWAP, 2 Marken, 3 Signale, 4 R-Level, 5 Sweeps, 6 Extrem
   if(Ebenen_Modus == EB_EIGEN)
     {
      switch(gruppe)
        {
         case 0: return Ebene_EMA;
         case 1: return Ebene_VWAP;
         case 2: return Ebene_Marken;
         case 3: return Ebene_Signale;
         case 4: return Ebene_RLevel;
         case 5: return Ebene_Sweeps;
         case 6: return Ebene_Extrem;
        }
      return 0;
     }
   if(Ebenen_Modus == EB_SIGNALE)
     {
      //--- Signale und R-Level ganz vorn.
      switch(gruppe)
        {
         case 0: return 10; case 1: return 20; case 2: return 30;
         case 5: return 40; case 6: return 50;
         case 3: return 80; case 4: return 90;
        }
      return 0;
     }
   if(Ebenen_Modus == EB_MARKEN)
     {
      //--- Kursmarken ganz vorn.
      switch(gruppe)
        {
         case 0: return 10; case 1: return 20; case 3: return 30;
         case 4: return 40; case 5: return 50; case 6: return 60;
         case 2: return 90;
        }
      return 0;
     }
   //--- Standard.
   switch(gruppe)
     {
      case 0: return 10; case 1: return 20; case 2: return 30;
      case 3: return 40; case 4: return 45; case 5: return 50; case 6: return 60;
     }
   return 0;
  }

//--- EINE Gruppe zeichnen.
void EbeneZeichnen(int gruppe)
  {
   switch(gruppe)
     {
      case 0: g_MAOn = g_emaAn; MA_UpdateAll();                     return;
      case 1: if(g_MACreated) Indi.NeuAnlegen();                    return;
      case 2: Lvl_UpdateAll();                                      return;
      case 3: Sig_UpdateAll();                                      return;
      case 4: MRL_UpdateAll();                                      return;
      case 5: Swp_UpdateAll();                                      return;
      case 6: Xtr_UpdateAll();                                      return;
     }
  }

//==================================================================
//  13f-2. VWAP-SIGNALE: VORWARNUNG UND EINSTIEG (V.37)
//  LONG (der Kurs lag ueber dem VWAP), SHORT gespiegelt:
//  VORWARNUNG - Punkt: die erste abgeschlossene Kerze, deren Tief den
//    VWAP beruehrt oder durchsticht, nachdem VWS_TrendKerzen Kerzen
//    darueber geschlossen haben.
//  EINSTIEG - gefuellter Pfeil: die erste Kerze, die danach wieder UEBER
//    dem VWAP schliesst, hoechstens VWS_MaxKerzen nach der Vorwarnung.
//    Modus 1 (V.38): ab der Kerze NACH der Vorwarnung ist der erste Schluss
//    ueber dem VWAP der Einstieg - auch ohne Schluss darunter (der vierte
//    Fall: leicht beruehrt, abgeprallt). Auf der Vorwarnkerze SELBST nur mit
//    deutlichem Docht-Durchstich (Hammer) - dann Punkt UND Pfeil dort.
//  Bewertet werden nur ABGESCHLOSSENE Kerzen, mit genau den Werten der
//  gezeichneten VWAP-Linie. Kein Signal wandert nachtraeglich.
//==================================================================
void VWS_RemoveAll()
  {
   for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i);
      if(StringFind(nm, "WWG_VWS_") == 0) ObjectDelete(0, nm);
     }
  }

string VWS_TfTxt()
  {
   int tf = Period();
   if(tf < 60)    return "M" + IntegerToString(tf);
   if(tf < 1440)  return "H" + IntegerToString(tf / 60);
   if(tf < 10080) return "D1";
   if(tf < 43200) return "W1";
   return "MN";
  }

//--- Ein Zeichen an eine Kerze. unter = true: unter die Kerze, sonst darueber.
//--- V.43: eigene Farbe je Richtung. clrNONE = die gemeinsame VWS_WarnFarbe.
color VWS_WarnFarbeL() { return (FarbeLeer(VWS_WarnFarbeLong) ? VWS_WarnFarbe : VWS_WarnFarbeLong); }
color VWS_WarnFarbeS() { return (FarbeLeer(VWS_WarnFarbeShort) ? VWS_WarnFarbe : VWS_WarnFarbeShort); }

void VWS_Zeichen(string nm, datetime t, double preis, int code, color c, int breite,
                 bool unter, string tip)
  {
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_ARROW, 0, t, preis)) return;
      g_MACreated = true;
     }
   ObjectSetInteger(0, nm, OBJPROP_TIME1, t);
   ObjectSetDouble (0, nm, OBJPROP_PRICE1, preis);
   ObjectSetInteger(0, nm, OBJPROP_ARROWCODE, code);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, c);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, (breite < 1 ? 1 : (breite > 5 ? 5 : breite)));
   //--- Unter der Kerze haengt das Zeichen mit der Oberkante am Preis,
   //--- darueber steht es mit der Unterkante darauf - nie in der Kerze.
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, (unter ? ANCHOR_TOP : ANCHOR_BOTTOM));
   ObjectSetInteger(0, nm, OBJPROP_BACK, false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetString (0, nm, OBJPROP_TOOLTIP, tip);
  }

//--- Alarm fuer die gerade geschlossene Kerze. Nicht beim ersten Lauf nach
//--- dem Start - sonst meldete der EA alte Signale neu.
void VWS_Alarm(bool einstieg, bool lang, datetime t)
  {
   if(g_vwsErster) return;
   if(einstieg ? !VWS_Alarm_Einstieg : !VWS_Alarm_Warnung) return;
   string msg = StringConcatenate(
      (einstieg ? "VWAP-EINSTIEG " : "VWAP-VORWARNUNG "), (lang ? "LONG " : "SHORT "),
      g_sym, " ", VWS_TfTxt(), " ", TimeToString(t, TIME_MINUTES), " - ",
      (einstieg ? (lang ? "Schluss wieder ueber dem VWAP" : "Schluss wieder unter dem VWAP")
                : "Kerze hat den VWAP beruehrt, Einstieg eventuell auf der naechsten Kerze"));
   Log.Schreib(msg);
   if(VWS_Alarm_Fenster) Alert(msg);
   if(VWS_Alarm_Ton)     PlaySound(VWS_Alarm_Datei);
   if(VWS_Alarm_Push)    SendNotification(msg);
   if(VWS_Alarm_Mail)    SendMail("WealthWarriors VWAP-Signal", msg);
  }

//--- Haben die k Kerzen vor Kerze i auf der richtigen Seite geschlossen?
bool VWS_TrendOk(bool lang, int i, int k, int tf)
  {
   for(int j = 1; j <= k; j++)
     {
      double vj = Indi.VWAPWert(i + j);
      if(vj <= 0.0) return false;
      double cj = iClose(g_sym, tf, i + j);
      if(lang ? (cj <= vj) : (cj >= vj)) return false;
     }
   return true;
  }

//--- Alle Signale neu rechnen und zeichnen - einmal je neuer Kerze.
void VWS_UpdateAll()
  {
   if(!VWS_Active || !g_vwapAn)
     {
      if(g_vwsDa) { VWS_RemoveAll(); g_vwsDa = false; }
      g_vwsBar = 0;
      return;
     }
   int tf = Period();
   datetime b0 = iTime(g_sym, tf, 0);
   if(b0 == g_vwsBar) return;

   int n      = Indi.Anzahl();
   int trend  = VWS_TrendKerzen;     if(trend < 0)  trend  = 0;
   int maxK   = VWS_MaxKerzen;       if(maxK < 0)   maxK   = 0;
   int sperre = VWS_SperreNachReset; if(sperre < 0) sperre = 0;
   int maxS   = VWS_ScanKerzen;
   if(maxS > n - 2 - trend) maxS = n - 2 - trend;
   if(maxS < 3) return;                   // VWAP noch nicht gerechnet: naechster Takt

   g_vwsBar = b0;
   VWS_RemoveAll();
   g_vwsDa = true;

   //--- V.43: Ein Punkt gehoert IMMER zu einem Pfeil. Kommt keiner, wird er
   //--- wieder entfernt - entweder sobald das Setup verfaellt oder nach
   //--- VWS_WarnWegKerzen. Ein neuer Punkt loescht einen alten ohne Pfeil.
   int    wegK    = (VWS_WarnWegKerzen > 0 ? VWS_WarnWegKerzen : maxK);
   string lWarnNm = "", sWarnNm = "";
   int    lWarnBar = -1, sWarnBar = -1;
   int  lWarn = -1, sWarn = -1;           // Kerze der offenen Vorwarnung, -1 = keine
   bool lUnten = false, sOben = false;    // schon eine Kerze auf der anderen Seite geschlossen?
   for(int i = maxS; i >= 1; i--)
     {
      double v = Indi.VWAPWert(i);
      if(v <= 0.0) { lWarn = -1; sWarn = -1; continue; }

      //--- Sperre nach dem Neustart des VWAP.
      bool gesperrt = false;
      if(VWAP_Reset != VWR_ROLLEND)
         for(int a = i; a < i + sperre && a < n - 1; a++)
            if(Indi.AnkerBei(a)) { gesperrt = true; break; }
      if(gesperrt) { lWarn = -1; sWarn = -1; continue; }

      double o   = iOpen (g_sym, tf, i);
      double h   = iHigh (g_sym, tf, i);
      double l   = iLow  (g_sym, tf, i);
      double c   = iClose(g_sym, tf, i);
      double atr = iATR(g_sym, tf, 14, i);
      if(atr <= 0.0) atr = h - l;
      double   off = VWS_AbstandATR * atr;
      datetime t   = iTime(g_sym, tf, i);
      string   ts  = IntegerToString((long)t);

      //--- LONG
      if(VWS_Long)
        {
         bool warnL = false;
         if(lWarn < 0 && VWS_TrendOk(true, i, trend, tf) && l <= v + VWS_NaeheATR * atr)
           {
            lWarn = i; lUnten = false; warnL = true;
            if(lWarnNm != "") ObjectDelete(0, lWarnNm);   // alter Punkt ohne Pfeil
            lWarnNm = "WWG_VWS_WL_" + ts; lWarnBar = i;
            if(VWS_Warn_Zeigen)
               VWS_Zeichen(lWarnNm, t, l - off, VWS_WarnCode, VWS_WarnFarbeL(),
                           VWS_WarnGroesse, true, "VWAP-Vorwarnung LONG: VWAP beruehrt");
            if(i == 1) VWS_Alarm(false, true, t);
           }
         if(lWarn >= 0)
           {
            bool jenseitsL = (VWS_KoerperJenseits ? MathMin(o, c) > v : c > v);
            bool stichL    = (l < v - VWS_DurchstichATR * atr);
            bool einL      = false;
            if(jenseitsL)
              {
               if(VWS_Einstieg == VWSE_JEDER)             einL = true;
               else if(VWS_Einstieg == VWSE_NACH_SCHLUSS) einL = lUnten;
               else                                       einL = (lWarn - i >= 1 || stichL);
              }
            if(einL)
              {
               //--- Steht an derselben Kerze schon der Punkt, kommt der Pfeil darunter.
               if(VWS_Pfeil_Zeigen)
                  VWS_Zeichen("WWG_VWS_EL_" + ts, t, l - off - (warnL ? off * 1.8 : 0.0),
                              VWS_LongCode, VWS_LongFarbe, VWS_PfeilGroesse, true,
                              "VWAP-Einstieg LONG: Schluss wieder ueber dem VWAP");
               if(i == 1) VWS_Alarm(true, true, t);
               lWarn = -1;
               lWarnNm = "";        // dieser Punkt hat seinen Pfeil bekommen
              }
            else
              {
               if(c < v) lUnten = true;
               if(lWarn - i >= maxK) lWarn = -1;      // verfallen
              }
           }
         //--- Punkt ohne Pfeil wieder wegnehmen.
         if(lWarnNm != "" && lWarnBar >= 0 && lWarnBar - i >= wegK)
           {
            ObjectDelete(0, lWarnNm);
            lWarnNm = "";
           }
        }

      //--- SHORT, gespiegelt
      if(VWS_Short)
        {
         bool warnS = false;
         if(sWarn < 0 && VWS_TrendOk(false, i, trend, tf) && h >= v - VWS_NaeheATR * atr)
           {
            sWarn = i; sOben = false; warnS = true;
            if(sWarnNm != "") ObjectDelete(0, sWarnNm);   // alter Punkt ohne Pfeil
            sWarnNm = "WWG_VWS_WS_" + ts; sWarnBar = i;
            if(VWS_Warn_Zeigen)
               VWS_Zeichen(sWarnNm, t, h + off, VWS_WarnCode, VWS_WarnFarbeS(),
                           VWS_WarnGroesse, false, "VWAP-Vorwarnung SHORT: VWAP beruehrt");
            if(i == 1) VWS_Alarm(false, false, t);
           }
         if(sWarn >= 0)
           {
            bool jenseitsS = (VWS_KoerperJenseits ? MathMax(o, c) < v : c < v);
            bool stichS    = (h > v + VWS_DurchstichATR * atr);
            bool einS      = false;
            if(jenseitsS)
              {
               if(VWS_Einstieg == VWSE_JEDER)             einS = true;
               else if(VWS_Einstieg == VWSE_NACH_SCHLUSS) einS = sOben;
               else                                       einS = (sWarn - i >= 1 || stichS);
              }
            if(einS)
              {
               if(VWS_Pfeil_Zeigen)
                  VWS_Zeichen("WWG_VWS_ES_" + ts, t, h + off + (warnS ? off * 1.8 : 0.0),
                              VWS_ShortCode, VWS_ShortFarbe, VWS_PfeilGroesse, false,
                              "VWAP-Einstieg SHORT: Schluss wieder unter dem VWAP");
               if(i == 1) VWS_Alarm(true, false, t);
               sWarn = -1;
               sWarnNm = "";        // dieser Punkt hat seinen Pfeil bekommen
              }
            else
              {
               if(c > v) sOben = true;
               if(sWarn - i >= maxK) sWarn = -1;
              }
           }
         //--- Punkt ohne Pfeil wieder wegnehmen.
         if(sWarnNm != "" && sWarnBar >= 0 && sWarnBar - i >= wegK)
           {
            ObjectDelete(0, sWarnNm);
            sWarnNm = "";
           }
        }
     }
   g_vwsErster = false;
  }

void GrafikZeichnen()
  {
   //--- Die sieben Gruppen nach ihrer Ebene sortiert zeichnen. Wer die
   //--- GROESSTE Zahl hat, kommt zuletzt dran und liegt damit oben -
   //--- MT4 kennt keine echten Ebenen.
   int folge[7] = {0, 1, 2, 3, 4, 5, 6};
   for(int a = 0; a < 6; a++)
      for(int b = 0; b < 6 - a; b++)
         if(EbeneVon(folge[b]) > EbeneVon(folge[b + 1]))
           {
            int h = folge[b]; folge[b] = folge[b + 1]; folge[b + 1] = h;
           }

   //--- Der VWAP ist ein Sonderfall: er liegt schon da und muss nur dann
   //--- neu entstehen, wenn er ueber die EMAs soll. Steht EMA_UeberVWAP,
   //--- bleibt er, wo er ist, und die EMAs kommen darueber.
   for(int f = 0; f < 7; f++)
     {
      if(folge[f] == 1 && EMA_UeberVWAP) continue;
      EbeneZeichnen(folge[f]);
     }
   //--- V.37: VWAP-Signale zuletzt, damit sie obenauf liegen.
   VWS_UpdateAll();
   OSP_Update();
   //--- Neue Linien liegen ueber dem Panel - einmal nach vorn holen.
   if(g_MACreated)
     {
      g_MACreated = false;
      Panel.NachVorn();
     }
  }

void GrafikRaeumen()
  {
   MA_RemoveAll();
   Lvl_RemoveAll();
   Sig_RemoveAll();
   RRL_RemoveAll();
   MRL_RemoveAll();
   VWS_RemoveAll();
   Swp_RemoveAll();
   Xtr_RemoveAll();
   OSP_RemoveAll();
  }

//==================================================================
//  EREIGNISSE
//==================================================================
int OnInit()
  {
   g_sym    = Symbol();
   g_digits = (int)MarketInfo(g_sym, MODE_DIGITS);
   g_pip    = Sym.PipSize();
   //--- V.46: Mausereignisse fuer das Ziehen des OsMA-Feldes und fuer
   //--- "Klick holt nach vorn".
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);

   if(StufenAnzahl < 2 || StufenAnzahl > WW_MAX_STUFEN)
      Print("[WW] Stufenzahl ausserhalb 2..", WW_MAX_STUFEN, " - wird begrenzt.");

   Leiter.Baue();
   Log.Oeffne();

   //--- Alle Slots auf Anfang, bevor gelesen wird.
   for(int sl = 0; sl < WW_MAX_SLOTS; sl++) SlotLeeren(sl);
   SlotLaden(0);

   //--- Vorgaben setzen, bevor der gespeicherte Stand sie ueberschreibt.
   g_emaAn  = EMA_An;
   g_orderArt = Order_Art_Start;
   g_emaPreset = (int)EMA_Preset;
   g_SigOn  = Sig_Active;
   g_LvlOn  = Lvl_Master_Active;
   g_RRLOn  = RRL_Active;
   g_OspOn  = OSP_Show;
   g_vwapAn = VWAP_An;
   g_zuBlock[0] = Block_Kopf_Zu;
   g_zuBlock[1] = Block_Modi_Zu;
   g_zuBlock[2] = Block_Markt_Zu;
   g_zuBlock[3] = Block_Leiter_Zu;
   g_zuBlock[4] = Block_Session_Zu;
   g_zuBlock[5] = Block_Tag_Zu;
   g_zuBlock[6] = Block_Stufen_Zu;
   g_zuBlock[7] = Block_Letzt_Zu;
   g_zuBlock[8] = Block_Stat_Zu;
   g_zuBlock[9] = Block_Unten_Zu;
   g_zuBlock[10]= Block_Leitern_Zu;
   g_zuBlock[11]= Block_Alle_Zu;
   //--- Jeden Slot aus seinem eigenen Satz wiederherstellen. Das
   //--- Kontoweite liest nur Slot 1, siehe Stelle_Her().
   int anzS = SlotsAktiv();
   for(int sl2 = 0; sl2 < anzS; sl2++)
     {
      SlotLaden(sl2);
      Zustand.Stelle_Her();
      SlotSichern(sl2);
     }
   SlotLaden(0);

   if(g_startBalance <= 0.0) g_startBalance = AccountBalance();
   g_startEquity = AccountEquity();

   //--- Offene Positionen jedem Slot zuordnen. Die Magic entscheidet.
   for(int sl3 = 0; sl3 < anzS; sl3++)
     {
      SlotWechsel(sl3);
      Handel.SammleOffene();
      Waechter.UebernimmNeue();
      Waechter.MerkeStand();
      Waechter.NachbuchenAnmelden();
      g_freilaeufer = g_offeneAnz - Handel.LeiterAnzahl();
     }
   SlotWechsel(0);
   Waechter.PruefeTagesWechsel();

   //--- Jetzt erst der Hoechststand, und zwar aus derselben Quelle,
   //--- aus der spaeter auch gemessen wird.
   if(g_peakEquity <= 0.0) g_peakEquity = Stats.DDBasis();

   if(g_leiterDrift > Leiter_MaxDriftPct)
      Print("[WW] WARNUNG: die gerundete Leiter weicht bis zu ",
            DoubleToString(g_leiterDrift, 3), "% von der exakten Rechnung ab ",
            "(erlaubt: ", DoubleToString(Leiter_MaxDriftPct, 2), "%). ",
            "Mehr Nachkommastellen in Leiter_Dezimalen helfen.");

   //--- Zeiten dieser Sitzung. g_eaStart ueberlebt den Neustart und
   //--- wird nur einmal gesetzt.
   g_sitzStart = TimeCurrent();
   if(g_eaStart <= 0) g_eaStart = g_sitzStart;
   g_gesamtBeiStart   = g_gesamtPL;
   g_leiternBeiStart  = g_durchgAbg;
   g_sitzPL           = 0.0;

   g_initOK = true;

   Log.Schreib("=================================================");
   Log.Schreib("WealthWarriors EA " + WW_VERSION + " gestartet auf " + g_sym);
   Log.Schreib(StringConcatenate("Magic ", IntegerToString(Magic),
               " | Leiter-Quelle ", IntegerToString((int)LeiterQuelle),
               " | Stufen ", IntegerToString(g_stufenN),
               " | R:R ", Leiter.RText(ChanceRisiko),
               " | Faktor ", DoubleToString(g_faktor, 4)));
   string leiterTxt = "Stufen:";
   for(int i = 1; i <= g_stufenN; i++)
      leiterTxt = leiterTxt + " " + DoubleToString(Leiter.Betrag(i), 2);
   Log.Schreib(leiterTxt);
   Log.Schreib(StringConcatenate("Summe ", DoubleToString(Leiter.Summe(), 2),
               " | Initial Capital ", DoubleToString(Leiter.KapitalBasis(), 2)));
   if(!Leiter.KapitalReicht())
      Print("[WW] ACHTUNG: Stufe 1 waere ", DoubleToString(Leiter.Betrag(1), 4),
            " - das liegt unter Mindest_Stufe1 (", DoubleToString(Mindest_Stufe1, 2),
            "). Noetiges Mindestkapital: ", DoubleToString(Leiter.MindestKapital(), 2),
            " bei ", IntegerToString(g_stufenN), " Stufen.");
   Log.Schreib(StringConcatenate("Mindestkapital ", DoubleToString(Leiter.MindestKapital(), 2),
               " | Stufe 1 ", DoubleToString(Leiter.Betrag(1), 2),
               (Leiter.KapitalReicht() ? " - reicht" : " - ZU WENIG")));
   Log.Schreib(StringConcatenate("Spread-Filter: ", Sym.SpreadPresetText(),
               " | Grenze ", DoubleToString(Sym.SpreadGrenze(), 0), " Points",
               " | aktuell ", IntegerToString(Sym.Spread())));
   Log.Schreib(StringConcatenate("ZIEL: Win Profit ", DoubleToString(Leiter.Zielgewinn(), 2),
               " | Capital Final ", DoubleToString(Leiter.CapitalFinal(), 2),
               " | Account Gain ", DoubleToString(Leiter.AccountGainPct(), 2), "%",
               " | Min. W/R ", DoubleToString(Leiter.MinWinratePct(), 2), "%",
               " | Stop Loss ", DoubleToString(Leiter.StopLossNiveau(), 2),
               " | Max Loss Limit ", IntegerToString(g_stufenN)));
   Log.Schreib(StringConcatenate("Stand: Stufe ", IntegerToString(g_aktStufe),
               " | Durchgang ", IntegerToString(g_durchgang),
               " | Defizit ", DoubleToString(g_defizit, 2),
               (g_pause ? " | PAUSE" : "")));
   Log.Schreib("=================================================");

   Indi.Init();
   Indi.Zeichne(true);
   GrafikZeichnen();

   Panel.Baue();
   //--- Timer wie im Manager V.241: pruefen, melden, wiederholen. Bis V.33
   //--- stand hier ein einzelnes EventSetTimer(1), dessen Ergebnis niemand
   //--- ansah - schlug es beim Terminalstart fehl, lief nur noch bei Ticks.
   g_timerOK       = false;
   g_timerVersuche = 0;
   TimerSetzen();
   //--- Liegengebliebene Handelspfeile frueherer Laeufe gleich wegraeumen.
   MarkerAufraeumen(false);
   StartFenster();
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   //--- JEDEN Slot sichern, nicht nur den zuletzt geladenen.
   int merkD = g_slotAkt;
   for(int sd = 0; sd < SlotsAktiv(); sd++)
     {
      SlotWechsel(sd);
      Zustand.Speichere();
     }
   SlotWechsel(merkD);

   //--- Schwebende Auftraege wegnehmen, wenn der EA WIRKLICH geht.
   //--- Bei einem Wechsel der Zeiteinheit bleiben sie stehen, sonst
   //--- waere nach jedem Umschalten der Auftrag weg.
   if(Pivot_LoeschenBeimEnde &&
      (reason == REASON_REMOVE || reason == REASON_CHARTCLOSE))
     {
      //--- Fuer JEDE Leiter: Pivot- und Limit-Auftraege.
      for(int sdl = 0; sdl < SlotsAktiv(); sdl++)
        {
         SlotWechsel(sdl);
         PivotAufraeumen("EA wird vom Chart genommen");
         LimitLoeschen("EA wird vom Chart genommen");
        }
      SlotWechsel(merkD);
     }
   Zustand.Speichere();
   //--- Kennzeichen fuer die saubere Beendigung. Fehlt es beim naechsten
   //--- Start, gab es einen Abbruch - dann meldet der EA das.
   GlobalVariableSet(Zustand.KeyP("SAUBER"), 1.0);
   Indi.Raeume();
   GrafikRaeumen();
   Stats.MonatsBericht();
   Log.Schreib("WealthWarriors EA beendet (Grund " + IntegerToString(reason) + ")");
   Log.Schliesse();
   //--- Pfeile geschlossener Positionen wegraeumen. Die offener nur, wenn
   //--- der EA wirklich geht - nicht beim Wechsel der Zeiteinheit.
   MarkerAufraeumen(Marker_BeimEntfernen_Alle &&
                    (reason == REASON_REMOVE || reason == REASON_CHARTCLOSE));
   Panel.Raeume();
   ChartRedraw();
  }

//--- Das Dashboard laeuft im Takt der Uhr, damit es auch dann
//--- aktuell bleibt, wenn gerade keine Ticks kommen.
void OnTimer()
  {
   //--- Herzschlag alle 30 Sekunden. Er belegt, dass der EA bis zuletzt
   //--- gelaufen ist; zusammen mit dem SAUBER-Kennzeichen aus OnDeinit
   //--- laesst sich ein Abbruch von einem geordneten Ende trennen.
   static datetime letzterPuls = 0;
   if(TimeCurrent() - letzterPuls >= 30)
     {
      letzterPuls = TimeCurrent();
      //--- Der Herzschlag gilt kontoweit, also mit dem ersten Slot.
      int merkP = g_slotAkt;
      SlotWechsel(0);
      GlobalVariableSet(Zustand.KeyP("PULS"), (double)letzterPuls);
      SlotWechsel(merkP);
     }

   //--- Die Verwaltung wie im Manager auch ohne Tick.
   if(Verwaltung_ImTimer)
     {
      int vs = Verwaltung_TimerSek; if(vs < 1) vs = 1;
      uint jetztV = GetTickCount();
      if(g_verwMs == 0 || jetztV - g_verwMs >= (uint)(vs * 1000))
        {
         g_verwMs = jetztV;
         VerwaltungsTakt();
        }
     }
   //--- Liegengebliebene Handelspfeile wegraeumen, alle Marker_PruefSek.
   MarkerTakt();

   Indi.Zeichne();        // zeichnet nur bei neuer Kerze oder Umschalten
   GrafikZeichnen();
   Panel.Zeichne();
   Panel.HalteVorn();
   ChartRedraw();
  }

//==================================================================
//  TIMER SETZEN - MIT WIEDERHOLUNG (aus dem Manager V.241)
//  Beim Terminalstart, wenn mehrere Charts und EAs gleichzeitig hoch-
//  fahren, schlaegt EventSetTimer regelmaessig fehl. Darum: pruefen,
//  melden, wiederholen - und notfalls die andere Terminal-Funktion.
//==================================================================
string TimerFehlerTxt(int e)
  {
   if(e == 4024) return "interner Fehler des Terminals - meist: MT4 ist beim Laden noch beschaeftigt";
   if(e == 4022) return "System beschaeftigt";
   if(e == 4019) return "Funktion darf hier nicht aufgerufen werden";
   if(e == 0)    return "kein Fehlercode gesetzt";
   return "siehe MQL4-Fehlerliste";
  }

string TimerArtTxt(bool ms) { return (ms ? "Millisekunden-Timer" : "Sekunden-Timer"); }

//--- Ein einzelner Versuch.
bool TimerVersuch(bool ms)
  {
   //--- Nur beim ersten Versuch abraeumen. Bei jedem neu zu killen stellt
   //--- genau den Zustand her, an dem MT4 nach einem Neustart scheitert.
   if(g_timerVersuche == 0) EventKillTimer();
   ResetLastError();
   bool ok = (ms ? EventSetMillisecondTimer(1000) : EventSetTimer(1));
   g_timerVersuche++;
   g_timerMs = ms;
   if(!ok && Timer_Log)
     {
      int te = GetLastError();
      Print("[WW] TIMER: ", TimerArtTxt(ms), " fehlgeschlagen, Fehler ", te, " - ",
            TimerFehlerTxt(te), " (Versuch ", g_timerVersuche, ")");
     }
   g_timerOK = ok;
   return ok;
  }

//--- Eine Runde Versuche mit einer Variante.
bool TimerRunde(bool ms, int versuche, int warteMs)
  {
   for(int i = 0; i < versuche; i++)
     {
      if(TimerVersuch(ms))
        {
         if(Timer_Log)
            Print("[WW] TIMER: laeuft. ", TimerArtTxt(ms), ", Versuch ", g_timerVersuche,
                  ". Die Verwaltung arbeitet ab jetzt auch dann, wenn keine Ticks kommen.");
         return true;
        }
      if(warteMs > 0) Sleep(warteMs);
     }
   return false;
  }

//--- Beim Start: erst die eingestellte Variante mehrmals, dann die andere.
void TimerSetzen()
  {
   if(g_timerOK) return;
   int versuche = Timer_Versuche; if(versuche < 1) versuche = 1;
   int warteMs  = Timer_WarteMs;  if(warteMs < 0)  warteMs  = 0;
   if(TimerRunde(Timer_Millisekunden, versuche, warteMs)) return;
   if(Timer_AutoWechsel)
     {
      bool andere = !Timer_Millisekunden;
      Print("[WW] TIMER: ", TimerArtTxt(Timer_Millisekunden), " liess sich nach ", versuche,
            " Versuchen nicht setzen. Wechsle automatisch auf ", TimerArtTxt(andere), ".");
      if(TimerRunde(andere, versuche, warteMs)) return;
     }
   Print("[WW] TIMER: KEINE der beiden Varianten liess sich setzen. Der EA laeuft jetzt NUR bei ",
         "Ticks - ein verschobener SL wird erst beim naechsten Tick zurueckgezogen. ",
         "Er versucht es bei jedem Tick weiter.");
  }

//--- Nachfassen bei jedem Tick, solange der Timer nicht laeuft.
void TimerNachfassen()
  {
   if(g_timerOK) return;
   bool ms = (Timer_AutoWechsel ? !g_timerMs : Timer_Millisekunden);
   if(TimerVersuch(ms) && Timer_Log)
      Print("[WW] TIMER: laeuft doch noch. ", TimerArtTxt(ms), ", Versuch ", g_timerVersuche, ".");
  }

//==================================================================
//  HANDELSPFEILE AUFRAEUMEN (nach CleanupOrphanedArrows im Manager V.241)
//  MT4 legt die Pfeile unter Namen wie "#996519289 buy 0.03 BTCUSD at
//  0.00" an und laesst sie nach dem Schliessen liegen. Die Ticketnummer
//  steht vorn im Namen - daran wird erkannt, wem der Pfeil gehoert.
//  Angefasst werden NUR Tickets mit den eigenen Magic Numbers auf diesem
//  Symbol. Pfeile, deren Ticket der EA nicht findet, bleiben IMMER liegen:
//  dann laesst sich nicht pruefen, ob sie ihm gehoeren.
//==================================================================

//--- Ticketnummer aus dem Namen: "#996519289 buy ..." -> 996519289
int MarkerTicket(string name)
  {
   if(StringSubstr(name, 0, 1) != "#") return 0;
   int sp = StringFind(name, " ");
   string ziffern = (sp > 1 ? StringSubstr(name, 1, sp - 1) : StringSubstr(name, 1));
   if(StringLen(ziffern) < 1) return 0;
   return (int)StringToInteger(ziffern);
  }

//--- 0 = SL-Strich, 1 = TP-Strich, 2 = etwas anderes (Pfeil, Linie).
//--- Anders als im Manager zaehlt "stop loss at" als SL: sonst ersetzte
//--- ein spaeterer "sl modified"-Strich den der Eroeffnung nie.
int MarkerSorte(string name)
  {
   if(StringFind(name, " stop loss ") > 0 || StringFind(name, " sl ") > 0)   return 0;
   if(StringFind(name, " take profit ") > 0 || StringFind(name, " tp ") > 0) return 1;
   return 2;
  }

//--- force = true nimmt auch die Pfeile offener Positionen mit.
void MarkerAufraeumen(bool force)
  {
   if(Marker_Aufraeumen == MKA_AUS && !force) return;
   datetime jetzt = TimeCurrent();
   int life = Marker_Standzeit; if(life < 0) life = 0;
   int m0 = SlotMagic(0);
   int m1 = SlotMagic(SlotsAktiv() - 1);

   //--- ERSTER DURCHGANG: einsammeln. Erst wenn alle bekannt sind, laesst
   //--- sich sagen, welcher Strich je Ticket der neueste ist.
   string   mName[];
   int      mTicket[];
   int      mSorte[];
   datetime mZeit[];
   bool     mOffen[];
   int n = 0;
   for(int i = ObjectsTotal(0, -1, -1) - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i);
      if(StringSubstr(nm, 0, 1) != "#") continue;
      long ot = ObjectGetInteger(0, nm, OBJPROP_TYPE);
      if(ot != OBJ_ARROW && ot != OBJ_TREND) continue;
      int tk = MarkerTicket(nm);
      if(tk < 1) continue;
      int sorte = MarkerSorte(nm);
      if(Marker_Aufraeumen == MKA_STRICH && sorte == 2 && !force) continue;

      //--- Wem gehoert das Ticket? OrderSelect findet offene UND geschlossene
      //--- Orders, sofern der Kontoverlauf im Terminal geladen ist.
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;   // unbekannt: liegen lassen
      if(OrderSymbol() != g_sym) continue;
      int mg = OrderMagicNumber();
      if(mg < m0 || mg > m1) continue;                   // fremder EA oder Handtrade

      ArrayResize(mName, n + 1);  ArrayResize(mTicket, n + 1); ArrayResize(mSorte, n + 1);
      ArrayResize(mZeit, n + 1);  ArrayResize(mOffen, n + 1);
      mName[n]   = nm;
      mTicket[n] = tk;
      mSorte[n]  = sorte;
      mZeit[n]   = (datetime)ObjectGetInteger(0, nm, OBJPROP_TIME);
      mOffen[n]  = (OrderCloseTime() == 0);
      n++;
     }

   //--- ZWEITER DURCHGANG: entscheiden und loeschen.
   int weg = 0;
   for(int a = 0; a < n; a++)
     {
      bool loeschen = force;
      if(!loeschen)
        {
         //--- Position zu: ohne Ausnahme weg.
         if(!mOffen[a]) loeschen = true;
         //--- Standzeit abgelaufen?
         else if(life > 0 && mZeit[a] > 0 && (int)(jetzt - mZeit[a]) >= life) loeschen = true;
         //--- Position laeuft: nur der neueste Strich je Ticket und Sorte bleibt.
         else if(Marker_NurNeueste && mSorte[a] != 2)
           {
            for(int b = 0; b < n; b++)
              {
               if(b == a || mTicket[b] != mTicket[a] || mSorte[b] != mSorte[a]) continue;
               //--- Neuer heisst spaeter gesetzt. Bei gleicher Sekunde zaehlt die
               //--- Reihenfolge: MT4 haengt neue hinten an, beim Rueckwaertslaufen
               //--- stehen sie in der Sammlung vorn.
               if(mZeit[b] > mZeit[a] || (mZeit[b] == mZeit[a] && b < a)) { loeschen = true; break; }
              }
           }
        }
      if(loeschen && ObjectDelete(0, mName[a])) weg++;
     }
   if(weg > 0)
     {
      if(Marker_Log)
         Log.Schreib(StringConcatenate("Handelspfeile weggeraeumt: ", IntegerToString(weg)));
      ChartRedraw();
     }
  }

//--- Im Timer: alle Marker_PruefSek Sekunden einmal.
void MarkerTakt()
  {
   int sek = Marker_PruefSek; if(sek < 1) sek = 1;
   uint jetzt = GetTickCount();
   if(g_markerMs != 0 && jetzt - g_markerMs < (uint)(sek * 1000)) return;
   g_markerMs = jetzt;
   MarkerAufraeumen(false);
  }

//--- V.41: SL FOLGT DEM LAUFENDEN ATR, am Einstieg verankert - wie Modus 2
//--- (ATRSL_ENTRY_LIVE) im Manager V.241. Nur bei SL-Quelle 1 und
//--- SL_ATR_Folge 2.
//---   Soll-SL = Einstieg -/+ SL_Mult x ATR von jetzt
//---   naeher am Einstieg als der jetzige SL -> enger ziehen
//---   weiter weg -> nur mit SL_ATR_Aufweiten, nur solange der SL noch auf
//---   der Verlustseite steht (vor Break-Even) und nur, wenn ihn seit dem
//---   letzten Mal niemand sonst verschoben hat (Hand, Sicherung)
//--- Der ATR aendert sich bei ATR_Schicht 1 nur einmal je Kerze. Aenderungen
//--- unter 1 % der SL-Strecke bleiben liegen, damit nicht jeder Takt einen
//--- Auftrag zum Broker schickt.
void SlAtrFolgen()
  {
   if(SL_ATR_Folge != SAF_FOLGT) return;
   if(SL_Quelle != SLS_ATR) return;
   if(g_slFrei[g_slotAkt]) return;      // V.44: SL von Hand freigegeben
   double dist = Markt.ATR_Distanz();
   if(dist <= 0.0) return;
   double pip      = Sym.PipSize();
   double minAbst  = Sym.StopLevelPreis();
   double schwelle = MathMax(pip, dist * 0.01);
   int    dig      = (int)MarketInfo(g_sym, MODE_DIGITS);

   for(int i = 0; i < g_offeneAnz; i++)
     {
      int tk = g_offeneTickets[i];
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;
      double slAlt = OrderStopLoss();
      if(slAlt <= 0.0) continue;                  // fehlt ganz: das macht der SL-Schutz
      double open  = OrderOpenPrice();
      double tpAlt = OrderTakeProfit();

      //--- Nach einem Fehlschlag nicht in jedem Takt erneut versuchen.
      datetime fehl = (datetime)(long)WW_TGet(tk, "SAFF", 0.0);
      if(fehl > 0 && TimeCurrent() - fehl < 60) continue;

      //--- Welchen SL hat die Folge zuletzt selbst gesetzt? Beim ersten Mal
      //--- ist das der SL vom Einstieg.
      double eigen = WW_TGet(tk, "SAF", 0.0);
      if(eigen <= 0.0) { eigen = slAlt; WW_TSet(tk, "SAF", slAlt); }

      double soll = NormalizeDouble(typ == OP_BUY ? open - dist : open + dist, dig);
      if(MathAbs(soll - slAlt) < schwelle) continue;

      bool enger = (typ == OP_BUY ? soll > slAlt : soll < slAlt);
      if(!enger)
        {
         if(!SL_ATR_Aufweiten) continue;
         bool verlustSeite = (typ == OP_BUY ? slAlt < open : slAlt > open);
         if(!verlustSeite) continue;
         if(MathAbs(slAlt - eigen) > schwelle) continue;   // jemand anderes hat ihn gesetzt
        }

      //--- Nie so eng, dass der SL am oder hinter dem Kurs laege.
      double kurs = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID) : MarketInfo(g_sym, MODE_ASK));
      if(typ == OP_BUY  && soll > kurs - minAbst - pip) continue;
      if(typ == OP_SELL && soll < kurs + minAbst + pip) continue;

      if(Handel.SetzePreise(tk, soll, tpAlt))
        {
         WW_TSet(tk, "SAF", soll);
         WW_TSet(tk, "SAFF", 0.0);
         //--- Der EA hat den SL selbst gesetzt - der SL-Schutz haelt ab jetzt
         //--- diesen Kurs und holt ihn nicht zurueck.
         WW_TSet(tk, "SLP", soll);
         Log.Schreib(StringConcatenate("SL FOLGT ATR: T", IntegerToString(tk), " SL ",
                     DoubleToString(slAlt, dig), " -> ", DoubleToString(soll, dig),
                     (enger ? " (enger)" : " (weiter)"), " | ", DoubleToString(SL_Mult, 2),
                     " x ATR = ", DoubleToString(dist / pip, 1), " Pips"));
        }
      else
         WW_TSet(tk, "SAFF", (double)TimeCurrent());
     }
  }

//==================================================================
//  KNOEPFE: SL AUF BREAK-EVEN UND TEILSCHLUSS VON HAND (V.43)
//==================================================================
//--- Puffer ueber dem Einstieg, in Kurspunkten. Je Symbolgruppe eigene
//--- Pips, genau wie beim Limit-Abstand.
double BePufferPreis()
  {
   string s = g_sym;
   StringToUpper(s);
   double pips = BE_PufferPips;
   if(StringFind(s, "BTC") >= 0)                                  pips = BE_Puffer_BTC;
   else if(StringFind(s, "XAU") >= 0 || StringFind(s, "GOLD") >= 0) pips = BE_Puffer_Gold;
   if(pips < 0.0) pips = 0.0;
   return pips * Sym.PipSize();
  }

//--- V.44: Was braechte ein Druck auf A2BE gerade? Jede eigene Position
//--- wuerde am Einstieg plus Puffer schliessen. Mit BE_Kosten_Mit deckt der
//--- Puffer auch Kommission und Swap, sonst kommen sie hier noch dazu.
double BeErgebnisAlle()
  {
   double summe  = 0.0;
   double puffer = BePufferPreis();
   double jePuf  = Sym.GeldProLot(puffer);
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != g_sym) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;
      int mg = OrderMagicNumber();
      if(mg < SlotMagic(0) || mg > SlotMagic(SlotsAktiv() - 1)) continue;
      double erg = OrderLots() * jePuf;
      if(!BE_Kosten_Mit) erg += OrderCommission() + OrderSwap();
      summe += erg;
     }
   return summe;
  }

//--- Wieviele eigene Positionen ueber ALLE Leitern offen sind.
int OffenAlleLeitern()
  {
   int n = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != g_sym) continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
      int mg = OrderMagicNumber();
      if(mg < SlotMagic(0) || mg > SlotMagic(SlotsAktiv() - 1)) continue;
      n++;
     }
   return n;
  }

//--- SL der GERADE GELADENEN Leiter auf Einstieg plus Puffer ziehen.
//--- Nie zurueck, nie naeher als der Mindestabstand des Brokers, nur
//--- eigene Magic. Rueckgabe: wieviele verschoben wurden.
int SlAufBreakEven(string woher, int &uebersprungen)
  {
   uebersprungen = 0;
   int    n       = 0;
   double puffer  = BePufferPreis();
   double minAbst = Sym.StopLevelPreis();
   double pip     = Sym.PipSize();
   int    dig     = (int)MarketInfo(g_sym, MODE_DIGITS);

   for(int i = 0; i < g_offeneAnz; i++)
     {
      int tk = g_offeneTickets[i];
      if(!BE_MitFrei && Maschine.IstFreilaeufer(tk)) continue;
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;

      double open  = OrderOpenPrice();
      double lots  = OrderLots();
      double extra = puffer;
      //--- Kommission und Swap sind negativ: als Kursstrecke draufrechnen.
      if(BE_Kosten_Mit)
        {
         double jeKurs = lots * Sym.GeldProLot(1.0);
         double kosten = -(OrderCommission() + OrderSwap());
         if(jeKurs > 0.0 && kosten > 0.0) extra += kosten / jeKurs;
        }
      double soll  = NormalizeDouble((typ == OP_BUY ? open + extra : open - extra), dig);
      double slAlt = OrderStopLoss();
      //--- Steht der SL schon besser, bleibt er.
      if(slAlt > 0.0 && (typ == OP_BUY ? soll <= slAlt + pip * 0.5
                                       : soll >= slAlt - pip * 0.5)) { uebersprungen++; continue; }
      double kurs = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID) : MarketInfo(g_sym, MODE_ASK));
      if(typ == OP_BUY  && soll > kurs - minAbst - pip) { uebersprungen++; continue; }
      if(typ == OP_SELL && soll < kurs + minAbst + pip) { uebersprungen++; continue; }

      if(Handel.SetzePreise(tk, soll, OrderTakeProfit()))
        {
         WW_TSet(tk, "SLP", soll);
         WW_TSet(tk, "SAF", soll);
         n++;
         Log.Schreib(StringConcatenate("BREAK-EVEN (", woher, "): T", IntegerToString(tk),
                     " SL ", DoubleToString(slAlt, dig), " -> ", DoubleToString(soll, dig),
                     " | Einstieg ", DoubleToString(open, dig),
                     " | Puffer ", DoubleToString(extra / pip, 1), " Pips"));
        }
      else
         uebersprungen++;
     }
   return n;
  }

//--- Teilschluss der GERADE GELADENEN Leiter. Rueckgabe: geschlossene Lots.
double TeilSchlussKnopf(string woher, int &anzahl, int &uebersprungen)
  {
   anzahl = 0; uebersprungen = 0;
   double zu     = 0.0;
   double prozent = Teil_Knopf_Prozent;
   if(prozent <= 0.0) return 0.0;
   if(prozent > 100.0) prozent = 100.0;
   double anteil = prozent / 100.0;
   double minL   = Sym.MinLot();
   if(minL <= 0.0) minL = Sym.LotStep();

   for(int i = g_offeneAnz - 1; i >= 0; i--)
     {
      int tk = g_offeneTickets[i];
      if(!Teil_Knopf_MitFrei && Maschine.IstFreilaeufer(tk)) continue;
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;

      double voll = OrderLots();
      double teil = Sym.NormLot(voll * anteil);
      bool   ganz = (anteil >= 0.999);
      if(ganz) teil = voll;

      //--- Teilen geht nur, wenn beide Haelften das Mindest-Lot erreichen.
      if(!ganz && teil < minL - 0.0000001)
        {
         if(Teil_RestZuKlein == RK_GANZ) { teil = voll; ganz = true; }
         else { uebersprungen++; continue; }
        }
      if(!ganz && voll - teil < minL - 0.0000001)
        {
         if(Teil_RestZuKlein == RK_GANZ) { teil = voll; ganz = true; }
         else
           {
            teil = Sym.NormLot(voll - minL);
            if(teil < minL - 0.0000001) { uebersprungen++; continue; }
           }
        }
      if(teil >= voll) { teil = voll; ganz = true; }

      if(Handel.Schliesse(tk, teil))
        {
         anzahl++;
         zu += teil;
         Log.Schreib(StringConcatenate("TEILSCHLUSS (", woher, "): ",
                     DoubleToString(teil, 2), " von ", DoubleToString(voll, 2),
                     " Lot | T", IntegerToString(tk),
                     (ganz ? " | Position ganz zu" : " | Rest laeuft weiter")));
        }
      else
         uebersprungen++;
     }
   return zu;
  }

//--- Nach dem Teilschluss sofort verbuchen. Ist das Defizit gedeckt oder
//--- gab es gar keines, wird der Rest Freilaeufer und der Durchgang ist
//--- fertig - die Leiter bleibt auf Stufe 1 statt hochzuwandern.
void TeilNachlauf()
  {
   g_teilKnopfDeckung = true;
   TickSlot();
   g_teilKnopfDeckung = false;
   //--- V.44: Auf Wunsch wird der Rest auch bei OFFENEM Defizit freigegeben.
   //--- Die Leiter kann dann sofort wieder oeffnen; das Defizit bleibt stehen
   //--- und wird von der naechsten Stufe gedeckt.
   if(Teil_RestFreigeben && Handel.LeiterAnzahl() > 0)
     {
      int freiR = Maschine.GibRestFrei();
      if(freiR > 0)
        {
         Handel.SammleOffene();
         Log.Schreib(StringConcatenate("Teil-Rest freigegeben: ", IntegerToString(freiR),
                     " Position(en) laufen als Freilaeufer weiter | Defizit ",
                     DoubleToString(g_defizit, 2), " bleibt offen"));
        }
     }
  }

//--- Text der Rueckfrage fuer den Teilschluss der geladenen Leiter.
string TeilFrageText()
  {
   int    anz = 0;
   double lots = 0.0, fl = 0.0;
   string offen = LeiterOffenTxt(g_slotAkt, anz, lots, fl);
   double anteil = Teil_Knopf_Prozent / 100.0;
   int    typ = LeiterOffenTyp(g_slotAkt);
   datetime auf = 0;
   for(int i = 0; i < g_offeneAnz; i++)
     {
      int tk = g_offeneTickets[i];
      if(!Teil_Knopf_MitFrei && Maschine.IstFreilaeufer(tk)) continue;
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(auf == 0 || OrderOpenTime() < auf) auf = OrderOpenTime();
     }
   return StringConcatenate(
      (SlotsAktiv() > 1 ? "Leiter " + IntegerToString(g_slotAnzeige + 1) + ", " : ""),
      "Stufe ", IntegerToString(g_aktStufe), " - ",
      DoubleToString(Teil_Knopf_Prozent, 0), " % schliessen?\n\n",
      "Symbol:        ", g_sym, "  (Magic ", IntegerToString(g_magicAkt), ")\n",
      "Richtung:      ", (typ >= 0 ? RichtungTxt(typ) : "-"), "\n",
      "Eroeffnet:     ", (auf > 0 ? TimeToString(auf, TIME_DATE | TIME_MINUTES) : "-"), "\n",
      "Offen:         ", offen, "\n",
      "Lots:          ", DoubleToString(lots, 2), "\n",
      "Davon zu:      ", DoubleToString(lots * anteil, 2), "\n",
      "Bleibt offen:  ", DoubleToString(lots - lots * anteil, 2), "\n\n",
      "Schwebend:     ", GeldTxt(fl), "\n",
      "Wird gebucht:  ", GeldTxt(fl * anteil), "\n",
      "Laeuft weiter: ", GeldTxt(fl - fl * anteil), "\n\n",
      "Defizit jetzt: ", GeldTxt(-g_defizit), "\n",
      "Danach:        ", GeldTxt(-MathMax(0.0, g_defizit - fl * anteil)), "\n\n",
      NurEigeneTxt(IntegerToString(g_magicAkt)));
  }

//--- Text der Rueckfrage fuer Break-Even.
string BeFrageText(bool alle)
  {
   double pip = Sym.PipSize();
   double pf  = BePufferPreis();
   int    anz = 0;
   double lots = 0.0, fl = 0.0;
   string liste = (alle ? AlleLeiternTxt(anz, lots, fl)
                        : StringConcatenate("Offen:  ", LeiterOffenTxt(g_slotAkt, anz, lots, fl), "\n"));
   return StringConcatenate(
      (alle ? StringConcatenate("ALLE ", IntegerToString(SlotsAktiv()), " Leiter(n)")
            : StringConcatenate("Leiter ", IntegerToString(g_slotAnzeige + 1))),
      " auf Break-Even setzen?\n\n",
      "Symbol:        ", g_sym, "\n",
      "Magic:         ", (alle ? MagicBereichTxt() : IntegerToString(g_magicAkt)), "\n",
      liste, "\n",
      "Positionen:    ", IntegerToString(anz), "\n",
      "Schwebend:     ", GeldTxt(fl), "\n\n",
      "Neuer SL:      Einstieg ", (pip > 0.0 ? "+/- " + DoubleToString(pf / pip, 1) + " Pips" : ""),
      (BE_Kosten_Mit ? "\n               plus Kommission und Swap" : ""), "\n\n",
      "Ein SL, der schon besser steht, bleibt stehen.\n",
      "Zu nah am Kurs: die Position wird uebersprungen.\n\n",
      NurEigeneTxt(alle ? MagicBereichTxt() : IntegerToString(g_magicAkt)));
  }

//==================================================================
//  V.47: STUFEN IM LAUFENDEN TRADE (aus dem Manager V.241, Abschnitte
//  70 und 75 bis 99). NICHT zu verwechseln mit den Risiko-Stufen der
//  Leiter: diese Stufen ziehen den SL EINES offenen Trades nach,
//  schliessen Teile und schliessen bei Gewinn oder Verlust.
//
//  Ablauf je Ticket und Takt, wie im Manager (ProcessStages):
//   1. BE-Stufen 1-10: Gewinn >= Ausloeser -> SL auf Einstieg + X,
//      auf Wunsch ein Teilschluss. Jede Stufe feuert einmal je Trade.
//   2. TS-Stufen 1-10: ab dem Start folgt der SL dem Kurs im Abstand;
//      die hoechste erreichte Stufe gibt den (kleinsten) Abstand vor.
//   3. Legacy BE / Legacy TS, wenn die jeweiligen Stufen aus sind.
//   4. SL aufs Ziel und TP aufweiten (Wunsch V.47), SL fuer Freilaeufer.
//  Der SL wandert NUR in Gewinnrichtung. Jede eigene Verschiebung wird
//  als SLP/SAF gemerkt, damit SL-Schutz und SL-Folge sie dulden.
//
//  1 R je Ticket: Abstand Einstieg-SL beim ersten Sehen des Tickets
//  (Merkfeld R0). Fehlt ein SL, gilt der SL-Abstand des Marktes.
//
//  Merkfelder je Ticket (GlobalVariables, ueberleben einen Neustart
//  und gehen beim Teilschluss auf das Rest-Ticket ueber):
//   R0  = 1 R als Kursstrecke       PL0 = Lots beim ersten Sehen
//   SBE = erledigte BE-Stufen (Bits) SPT = erledigte PT-Stufen (Bits)
//   TSG = Trailing-Abstand (Kurs)    TSS = Trailing-Schritt (Kurs)
//   TPW = TP schon aufgeweitet       FBE = Freilaeufer-SL schon gesetzt
//==================================================================
datetime g_stufeTeilZeit = 0;   // letzter Teilschluss durch eine Stufe (Sperrzeit)

//--- Werte einer BE-Stufe. false = Stufe aus.
bool StufeBE(int id, bool &inR, double &trigP, double &trigR, double &slP, double &slR,
             bool &teilAn, int &teilArt, double &teilWert)
  {
   bool an = false;
   switch(id)
     {
      case 1:  an=BE01_Aktiv; inR=BE01_InR; trigP=BE01_TrigPips; trigR=BE01_TrigR; slP=BE01_SLPips; slR=BE01_SLR; teilAn=BE01_TeilAn; teilArt=(int)BE01_TeilArt; teilWert=BE01_TeilWert; break;
      case 2:  an=BE02_Aktiv; inR=BE02_InR; trigP=BE02_TrigPips; trigR=BE02_TrigR; slP=BE02_SLPips; slR=BE02_SLR; teilAn=BE02_TeilAn; teilArt=(int)BE02_TeilArt; teilWert=BE02_TeilWert; break;
      case 3:  an=BE03_Aktiv; inR=BE03_InR; trigP=BE03_TrigPips; trigR=BE03_TrigR; slP=BE03_SLPips; slR=BE03_SLR; teilAn=BE03_TeilAn; teilArt=(int)BE03_TeilArt; teilWert=BE03_TeilWert; break;
      case 4:  an=BE04_Aktiv; inR=BE04_InR; trigP=BE04_TrigPips; trigR=BE04_TrigR; slP=BE04_SLPips; slR=BE04_SLR; teilAn=BE04_TeilAn; teilArt=(int)BE04_TeilArt; teilWert=BE04_TeilWert; break;
      case 5:  an=BE05_Aktiv; inR=BE05_InR; trigP=BE05_TrigPips; trigR=BE05_TrigR; slP=BE05_SLPips; slR=BE05_SLR; teilAn=BE05_TeilAn; teilArt=(int)BE05_TeilArt; teilWert=BE05_TeilWert; break;
      case 6:  an=BE06_Aktiv; inR=BE06_InR; trigP=BE06_TrigPips; trigR=BE06_TrigR; slP=BE06_SLPips; slR=BE06_SLR; teilAn=BE06_TeilAn; teilArt=(int)BE06_TeilArt; teilWert=BE06_TeilWert; break;
      case 7:  an=BE07_Aktiv; inR=BE07_InR; trigP=BE07_TrigPips; trigR=BE07_TrigR; slP=BE07_SLPips; slR=BE07_SLR; teilAn=BE07_TeilAn; teilArt=(int)BE07_TeilArt; teilWert=BE07_TeilWert; break;
      case 8:  an=BE08_Aktiv; inR=BE08_InR; trigP=BE08_TrigPips; trigR=BE08_TrigR; slP=BE08_SLPips; slR=BE08_SLR; teilAn=BE08_TeilAn; teilArt=(int)BE08_TeilArt; teilWert=BE08_TeilWert; break;
      case 9:  an=BE09_Aktiv; inR=BE09_InR; trigP=BE09_TrigPips; trigR=BE09_TrigR; slP=BE09_SLPips; slR=BE09_SLR; teilAn=BE09_TeilAn; teilArt=(int)BE09_TeilArt; teilWert=BE09_TeilWert; break;
      case 10: an=BE10_Aktiv; inR=BE10_InR; trigP=BE10_TrigPips; trigR=BE10_TrigR; slP=BE10_SLPips; slR=BE10_SLR; teilAn=BE10_TeilAn; teilArt=(int)BE10_TeilArt; teilWert=BE10_TeilWert; break;
     }
   return an;
  }

//--- Werte einer TS-Stufe. false = Stufe aus.
bool StufeTS(int id, bool &inR, double &startP, double &startR, double &gapP, double &gapR,
             double &stepP, double &stepR)
  {
   bool an = false;
   switch(id)
     {
      case 1:  an=TS01_Aktiv; inR=TS01_InR; startP=TS01_StartPips; startR=TS01_StartR; gapP=TS01_AbstandPips; gapR=TS01_AbstandR; stepP=TS01_SchrittPips; stepR=TS01_SchrittR; break;
      case 2:  an=TS02_Aktiv; inR=TS02_InR; startP=TS02_StartPips; startR=TS02_StartR; gapP=TS02_AbstandPips; gapR=TS02_AbstandR; stepP=TS02_SchrittPips; stepR=TS02_SchrittR; break;
      case 3:  an=TS03_Aktiv; inR=TS03_InR; startP=TS03_StartPips; startR=TS03_StartR; gapP=TS03_AbstandPips; gapR=TS03_AbstandR; stepP=TS03_SchrittPips; stepR=TS03_SchrittR; break;
      case 4:  an=TS04_Aktiv; inR=TS04_InR; startP=TS04_StartPips; startR=TS04_StartR; gapP=TS04_AbstandPips; gapR=TS04_AbstandR; stepP=TS04_SchrittPips; stepR=TS04_SchrittR; break;
      case 5:  an=TS05_Aktiv; inR=TS05_InR; startP=TS05_StartPips; startR=TS05_StartR; gapP=TS05_AbstandPips; gapR=TS05_AbstandR; stepP=TS05_SchrittPips; stepR=TS05_SchrittR; break;
      case 6:  an=TS06_Aktiv; inR=TS06_InR; startP=TS06_StartPips; startR=TS06_StartR; gapP=TS06_AbstandPips; gapR=TS06_AbstandR; stepP=TS06_SchrittPips; stepR=TS06_SchrittR; break;
      case 7:  an=TS07_Aktiv; inR=TS07_InR; startP=TS07_StartPips; startR=TS07_StartR; gapP=TS07_AbstandPips; gapR=TS07_AbstandR; stepP=TS07_SchrittPips; stepR=TS07_SchrittR; break;
      case 8:  an=TS08_Aktiv; inR=TS08_InR; startP=TS08_StartPips; startR=TS08_StartR; gapP=TS08_AbstandPips; gapR=TS08_AbstandR; stepP=TS08_SchrittPips; stepR=TS08_SchrittR; break;
      case 9:  an=TS09_Aktiv; inR=TS09_InR; startP=TS09_StartPips; startR=TS09_StartR; gapP=TS09_AbstandPips; gapR=TS09_AbstandR; stepP=TS09_SchrittPips; stepR=TS09_SchrittR; break;
      case 10: an=TS10_Aktiv; inR=TS10_InR; startP=TS10_StartPips; startR=TS10_StartR; gapP=TS10_AbstandPips; gapR=TS10_AbstandR; stepP=TS10_SchrittPips; stepR=TS10_SchrittR; break;
     }
   return an;
  }

//--- Werte einer Teilprofit-Stufe. false = Stufe aus.
bool StufePT(int id, int &ausl, double &auslWert, int &menge, double &mengeWert)
  {
   bool an = false;
   switch(id)
     {
      case 1:  an=PT01_Aktiv; ausl=(int)PT01_Ausl; auslWert=PT01_AuslWert; menge=(int)PT01_Menge; mengeWert=PT01_MengeWert; break;
      case 2:  an=PT02_Aktiv; ausl=(int)PT02_Ausl; auslWert=PT02_AuslWert; menge=(int)PT02_Menge; mengeWert=PT02_MengeWert; break;
      case 3:  an=PT03_Aktiv; ausl=(int)PT03_Ausl; auslWert=PT03_AuslWert; menge=(int)PT03_Menge; mengeWert=PT03_MengeWert; break;
      case 4:  an=PT04_Aktiv; ausl=(int)PT04_Ausl; auslWert=PT04_AuslWert; menge=(int)PT04_Menge; mengeWert=PT04_MengeWert; break;
      case 5:  an=PT05_Aktiv; ausl=(int)PT05_Ausl; auslWert=PT05_AuslWert; menge=(int)PT05_Menge; mengeWert=PT05_MengeWert; break;
      case 6:  an=PT06_Aktiv; ausl=(int)PT06_Ausl; auslWert=PT06_AuslWert; menge=(int)PT06_Menge; mengeWert=PT06_MengeWert; break;
      case 7:  an=PT07_Aktiv; ausl=(int)PT07_Ausl; auslWert=PT07_AuslWert; menge=(int)PT07_Menge; mengeWert=PT07_MengeWert; break;
      case 8:  an=PT08_Aktiv; ausl=(int)PT08_Ausl; auslWert=PT08_AuslWert; menge=(int)PT08_Menge; mengeWert=PT08_MengeWert; break;
      case 9:  an=PT09_Aktiv; ausl=(int)PT09_Ausl; auslWert=PT09_AuslWert; menge=(int)PT09_Menge; mengeWert=PT09_MengeWert; break;
      case 10: an=PT10_Aktiv; ausl=(int)PT10_Ausl; auslWert=PT10_AuslWert; menge=(int)PT10_Menge; mengeWert=PT10_MengeWert; break;
     }
   return an;
  }

//--- Ein Rest-Ticket aus einem Teilschluss erbt die Merkfelder der Stufen.
//--- Aufgerufen aus Waechter.UebernimmNeue, sobald "from #" erkannt ist.
void StufenErbe(int alt, int neu)
  {
   if(alt <= 0 || neu <= 0) return;
   string felder[8] = {"R0", "PL0", "SBE", "SPT", "TSG", "TSS", "TPW", "FBE"};
   for(int i = 0; i < 8; i++)
     {
      double v = WW_TGet(alt, felder[i], -1.0);
      if(v >= 0.0) WW_TSet(neu, felder[i], v);
     }
  }

//--- 1 R des Tickets als Kursstrecke. Beim ersten Sehen gemerkt.
double StufenR(int tk, int typ, double open, double sl)
  {
   double r = WW_TGet(tk, "R0", 0.0);
   if(r > 0.0) return r;
   if(sl > 0.0 && (typ == OP_BUY ? sl < open : sl > open)) r = MathAbs(open - sl);
   if(r <= 0.0) r = Markt.SL_Distanz(typ);
   if(r > 0.0) WW_TSet(tk, "R0", r);
   return r;
  }

//--- Lots, die ein Teilschluss wirklich schliessen darf. 0 = faellt aus.
//--- restHalten: nie die ganze Position schliessen.
double StufenTeilLots(double voll, double wunsch, bool restHalten)
  {
   double minL = Sym.MinLot();
   if(minL <= 0.0) minL = Sym.LotStep();
   double teil = Sym.NormLot(wunsch);
   if(teil < minL - 0.0000001)
     {
      if(!Stufen_TeilAufrunden) return 0.0;
      teil = minL;
     }
   if(teil >= voll - 0.0000001)
     {
      if(restHalten) return 0.0;
      return voll;
     }
   //--- Der Rest muss selbst noch ein handelbares Lot sein.
   if(voll - teil < minL - 0.0000001)
     {
      if(restHalten) return 0.0;
      return voll;
     }
   return teil;
  }

//--- Teilschluss durch eine Stufe, mit Sperrzeit und Protokoll.
bool StufenTeilSchluss(int tk, double lots, string woher)
  {
   if(lots <= 0.0) return false;
   if(!OrderSelect(tk, SELECT_BY_TICKET)) return false;
   double voll = OrderLots();
   if(Handel.Schliesse(tk, lots))
     {
      g_stufeTeilZeit = TimeCurrent();
      if(Stufen_Log)
         Log.Schreib(StringConcatenate("STUFE ", woher, ": Teilschluss ", DoubleToString(lots, 2),
                     " von ", DoubleToString(voll, 2), " Lot | T", IntegerToString(tk)));
      return true;
     }
   return false;
  }

bool StufenTeilGesperrt()
  {
   if(Stufen_TeilSperreSek <= 0 || g_stufeTeilZeit <= 0) return false;
   return (TimeCurrent() - g_stufeTeilZeit < Stufen_TeilSperreSek);
  }

//--- Neuen SL vormerken, wenn er in Gewinnrichtung besser ist.
void StufenSLBesser(int typ, double kandidat, double &finalSL)
  {
   if(kandidat <= 0.0) return;
   if(typ == OP_BUY) { if(finalSL <= 0.0 || kandidat > finalSL) finalSL = kandidat; }
   else              { if(finalSL <= 0.0 || kandidat < finalSL) finalSL = kandidat; }
  }

//--- Liegt ein SL gueltig, also mit Mindestabstand auf der richtigen Seite?
bool StufenPruefeSL(int typ, double sl, double kurs, double minAbst, double pip)
  {
   if(sl <= 0.0) return false;
   if(typ == OP_BUY)  return (sl <= kurs - minAbst - pip);
   return (sl >= kurs + minAbst + pip);
  }

//--- Den vorgemerkten SL setzen, wenn er besser ist als der jetzige.
void StufenSetzeSL(int tk, int typ, double slIst, double finalSL, double tp, double kurs,
                   double minAbst, double pip, int dig, string grund)
  {
   if(finalSL <= 0.0) return;
   if(slIst > 0.0 && (typ == OP_BUY ? finalSL <= slIst + pip * 0.5 : finalSL >= slIst - pip * 0.5)) return;
   if(!StufenPruefeSL(typ, finalSL, kurs, minAbst, pip)) return;   // naechster Takt
   //--- Nach einem Fehlschlag nicht in jedem Takt erneut versuchen.
   datetime fehl = (datetime)(long)WW_TGet(tk, "STFF", 0.0);
   if(fehl > 0 && TimeCurrent() - fehl < 30) return;
   if(Handel.SetzePreise(tk, finalSL, tp))
     {
      WW_TSet(tk, "SLP", finalSL);
      WW_TSet(tk, "SAF", finalSL);
      WW_TSet(tk, "STFF", 0.0);
      if(Stufen_Log)
         Log.Schreib(StringConcatenate("STUFE ", grund, ": T", IntegerToString(tk), " SL ",
                     DoubleToString(slIst, dig), " -> ", DoubleToString(finalSL, dig)));
     }
   else
      WW_TSet(tk, "STFF", (double)TimeCurrent());
  }

//--- Ein Takt fuer ALLE offenen Tickets der geladenen Leiter.
void StufenTakt()
  {
   bool stufen = Stufen_Aktiv;
   bool frei   = Frei_SL2BE;
   bool tpw    = (TPW_Aktiv && TPW_AufR > 0.0);
   bool slz    = (SLZ_Aktiv && SLZ_AufR > 0.0);
   bool einzel = (Einzel_Verlust_An || Einzel_Gewinn_An);
   if(!stufen && !frei && !tpw && !slz && !einzel) return;

   double pip     = Sym.PipSize();
   double minAbst = Sym.StopLevelPreis();
   int    dig     = (int)MarketInfo(g_sym, MODE_DIGITS);

   for(int i = g_offeneAnz - 1; i >= 0; i--)
     {
      int tk = g_offeneTickets[i];
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;

      double open = OrderOpenPrice();
      double lots = OrderLots();
      double slIst = OrderStopLoss();
      double tpIst = OrderTakeProfit();
      double geldP = OrderProfit() + OrderSwap() + OrderCommission();
      bool   istFrei = Maschine.IstFreilaeufer(tk);

      //--- Manager 98: einzelne Order bei Gewinn oder Verlust schliessen.
      if(einzel)
        {
         bool zuV = (Einzel_Verlust_An && Einzel_Verlust > 0.0 && geldP <= -Einzel_Verlust);
         bool zuG = (Einzel_Gewinn_An  && Einzel_Gewinn  > 0.0 && geldP >=  Einzel_Gewinn);
         if(zuV || zuG)
           {
            if(Handel.Schliesse(tk, lots))
               Log.Schreib(StringConcatenate("EINZEL-SCHLUSS: T", IntegerToString(tk), " bei ",
                           DoubleToString(geldP, 2), (zuV ? " (Verlustgrenze)" : " (Gewinnziel)")));
            continue;
           }
        }

      double r = StufenR(tk, typ, open, slIst);
      if(r <= 0.0) continue;
      if(WW_TGet(tk, "PL0", 0.0) <= 0.0) WW_TSet(tk, "PL0", lots);

      double kurs   = (typ == OP_BUY ? MarketInfo(g_sym, MODE_BID) : MarketInfo(g_sym, MODE_ASK));
      double gewinn = (typ == OP_BUY ? kurs - open : open - kurs);   // Kursstrecke im Gewinn
      double richt  = (typ == OP_BUY ? 1.0 : -1.0);
      double finalSL = slIst;
      string grund   = "";
      bool   stufeHier = (stufen && (!istFrei || Stufen_MitFrei));

      //--- 1. BE-Stufen bzw. Legacy BE.
      if(stufeHier && Stufen_BE_Nutzen)
        {
         int maske = (int)WW_TGet(tk, "SBE", 0.0);
         for(int id = 1; id <= 10; id++)
           {
            bool inR = true, teilAn = false; int teilArt = 0;
            double trigP = 0, trigR = 0, slP = 0, slR = 0, teilWert = 0;
            if(!StufeBE(id, inR, trigP, trigR, slP, slR, teilAn, teilArt, teilWert)) continue;
            int bit = (1 << (id - 1));
            if((maske & bit) != 0) continue;
            double trig = (inR ? trigR * r : trigP * pip);
            if(trig <= 0.0 || gewinn < trig) continue;
            //--- Teilschluss faellig, aber noch Sperrzeit: Stufe bleibt offen.
            if(teilAn && teilWert > 0.0 && StufenTeilGesperrt()) break;
            double off = (inR ? slR * r : slP * pip);
            StufenSLBesser(typ, NormalizeDouble(open + richt * off, dig), finalSL);
            maske |= bit;
            WW_TSet(tk, "SBE", (double)maske);
            grund = grund + "BE" + IntegerToString(id) + " ";
            if(teilAn && teilWert > 0.0)
              {
               double wunsch = (teilArt == (int)TA_LOT ? teilWert : lots * teilWert / 100.0);
               double teil   = StufenTeilLots(lots, wunsch, true);
               if(teil > 0.0)
                 {
                  //--- Erst den SL setzen, dann teilen: der Rest behaelt ihn.
                  StufenSetzeSL(tk, typ, slIst, finalSL, tpIst, kurs, minAbst, pip, dig, grund);
                  StufenTeilSchluss(tk, teil, "BE" + IntegerToString(id));
                  return;   // Ticket hat gewechselt - naechster Takt
                 }
               else if(Stufen_Log)
                  Log.Schreib(StringConcatenate("STUFE BE", IntegerToString(id), ": Teilschluss faellt aus (",
                              DoubleToString(wunsch, 3), " Lot, Rest oder Teil unter Mindest-Lot) | T", IntegerToString(tk)));
              }
           }
        }
      else if(stufeHier && LegBE_Aktiv && WW_TGet(tk, "SBE", 0.0) < 0.5)
        {
         double trigL = (LegBE_InR ? LegBE_Trigger * r : LegBE_Trigger * pip);
         if(trigL > 0.0 && gewinn >= trigL)
           {
            double offL = (LegBE_InR ? LegBE_Shift * r : LegBE_Shift * pip);
            StufenSLBesser(typ, NormalizeDouble(open + richt * offL, dig), finalSL);
            WW_TSet(tk, "SBE", 1.0);
            grund = grund + "BE ";
           }
        }

      //--- 2. TS-Stufen bzw. Legacy TS.
      if(stufeHier && Stufen_TS_Nutzen)
        {
         double gap  = WW_TGet(tk, "TSG", 0.0);
         double step = WW_TGet(tk, "TSS", 0.0);
         for(int id2 = 1; id2 <= 10; id2++)
           {
            bool inR2 = true; double sP = 0, sR = 0, gP = 0, gR = 0, stP = 0, stR = 0;
            if(!StufeTS(id2, inR2, sP, sR, gP, gR, stP, stR)) continue;
            double start = (inR2 ? sR * r : sP * pip);
            if(start <= 0.0 || gewinn < start) continue;
            double g2 = (inR2 ? gR * r : gP * pip);
            if(g2 > 0.0 && (gap <= 0.0 || g2 < gap))
              {
               gap = g2; step = (inR2 ? stR * r : stP * pip);
               WW_TSet(tk, "TSG", gap); WW_TSet(tk, "TSS", step);
               grund = grund + "TS" + IntegerToString(id2) + " ";
              }
           }
         if(gap > 0.0)
           {
            double trail = NormalizeDouble(kurs - richt * gap, dig);
            if(step < 0.0) step = 0.0;
            if(finalSL <= 0.0 || richt * (trail - finalSL) >= step) StufenSLBesser(typ, trail, finalSL);
           }
        }
      else if(stufeHier && LegTS_Aktiv)
        {
         double trigT = (LegTS_InR ? LegTS_Trigger * r : LegTS_Trigger * pip);
         double abst  = (LegTS_InR ? LegTS_Abstand * r : LegTS_Abstand * pip);
         double schr  = (LegTS_InR ? LegTS_Schritt * r : LegTS_Schritt * pip);
         if(trigT > 0.0 && abst > 0.0 && gewinn >= trigT)
           {
            double trailL = NormalizeDouble(kurs - richt * abst, dig);
            if(finalSL <= 0.0 || richt * (trailL - finalSL) >= schr) StufenSLBesser(typ, trailL, finalSL);
           }
        }

      //--- 3. Teilprofit-Leiter (Manager 97).
      if(stufeHier && PT_Aktiv && !StufenTeilGesperrt())
        {
         int maskeP = (int)WW_TGet(tk, "SPT", 0.0);
         double pl0 = WW_TGet(tk, "PL0", lots);
         for(int id3 = 1; id3 <= 10; id3++)
           {
            int ausl = 0, menge = 0; double aw = 0, mw = 0;
            if(!StufePT(id3, ausl, aw, menge, mw)) continue;
            int bit3 = (1 << (id3 - 1));
            if((maskeP & bit3) != 0) continue;
            bool faellig = false;
            if(ausl == (int)PTA_PIPS)      faellig = (aw > 0.0 && gewinn >= aw * pip);
            else if(ausl == (int)PTA_R)    faellig = (aw > 0.0 && gewinn >= aw * r);
            else                           faellig = (aw > 0.0 && geldP >= aw);
            if(!faellig) continue;
            maskeP |= bit3;
            WW_TSet(tk, "SPT", (double)maskeP);
            double wunschP = mw;
            if(menge == (int)PTM_PROZ_START)     wunschP = pl0 * mw / 100.0;
            else if(menge == (int)PTM_PROZ_REST) wunschP = lots * mw / 100.0;
            double teilP = StufenTeilLots(lots, wunschP, PT_RestHalten);
            if(teilP > 0.0)
              {
               StufenSetzeSL(tk, typ, slIst, finalSL, tpIst, kurs, minAbst, pip, dig, grund);
               StufenTeilSchluss(tk, teilP, "PT" + IntegerToString(id3));
               return;
              }
            if(Stufen_Log)
               Log.Schreib(StringConcatenate("STUFE PT", IntegerToString(id3), ": faellt aus (",
                           DoubleToString(wunschP, 3), " Lot passt nicht) | T", IntegerToString(tk)));
           }
        }

      //--- 4. SL aufs Ziel (Wunsch V.47).
      if(slz && gewinn >= SLZ_AbR * r)
        {
         double vor = finalSL;
         StufenSLBesser(typ, NormalizeDouble(open + richt * SLZ_AufR * r, dig), finalSL);
         if(finalSL != vor) grund = grund + "Ziel ";
        }

      //--- 5. Freilaeufer: SL mindestens auf Break-Even bzw. X R (Wunsch V.47).
      if(frei && istFrei)
        {
         double ziel = 0.0;
         if(Frei_SL_Art == FSL_R) ziel = open + richt * Frei_SL_R * r;
         else
           {
            double extra = BePufferPreis();
            if(BE_Kosten_Mit)
              {
               double jeKurs = lots * Sym.GeldProLot(1.0);
               double kosten = -(OrderCommission() + OrderSwap());
               if(jeKurs > 0.0 && kosten > 0.0) extra += kosten / jeKurs;
              }
            ziel = open + richt * extra;
           }
         double vorF = finalSL;
         StufenSLBesser(typ, NormalizeDouble(ziel, dig), finalSL);
         if(finalSL != vorF) grund = grund + "Frei-BE ";
        }

      //--- 6. TP aufweiten (Wunsch V.47). Einmal je Trade.
      double tpNeu = tpIst;
      if(tpw && WW_TGet(tk, "TPW", 0.0) < 0.5 && gewinn >= TPW_AbR * r)
        {
         double tpZiel = NormalizeDouble(open + richt * TPW_AufR * r, dig);
         bool weiter = (tpIst <= 0.0) || (typ == OP_BUY ? tpZiel > tpIst : tpZiel < tpIst);
         if(weiter) { tpNeu = tpZiel; grund = grund + "TP-weiter "; }
         WW_TSet(tk, "TPW", 1.0);
        }

      if(tpNeu != tpIst)
        {
         //--- TP und (falls faellig und gueltig) den neuen SL in EINEM Auftrag.
         double slMit = slIst;
         bool   slBesser = (finalSL > 0.0 && (slIst <= 0.0 ||
                            (typ == OP_BUY ? finalSL > slIst + pip * 0.5 : finalSL < slIst - pip * 0.5)));
         if(slBesser && StufenPruefeSL(typ, finalSL, kurs, minAbst, pip)) slMit = finalSL;
         if(Handel.SetzePreise(tk, slMit, tpNeu))
           {
            //--- TP-Schutz und SL-Schutz dulden die eigene Verschiebung.
            WW_TSet(tk, "TPP", tpNeu);
            WW_TSet(tk, "SLP", slMit);
            WW_TSet(tk, "SAF", slMit);
            if(Stufen_Log)
               Log.Schreib(StringConcatenate("STUFE TP-WEITER: T", IntegerToString(tk), " TP ",
                           DoubleToString(tpIst, dig), " -> ", DoubleToString(tpNeu, dig),
                           " (", DoubleToString(TPW_AufR, 1), " R)"));
            continue;
           }
         WW_TSet(tk, "TPW", 0.0);   // abgelehnt - naechster Takt versucht es erneut
        }

      StufenSetzeSL(tk, typ, slIst, finalSL, tpIst, kurs, minAbst, pip, dig, grund);
     }
  }

//--- Manager 99: alle eigenen Positionen (alle Leitern) bei Gesamtgewinn
//--- oder Gesamtverlust schliessen. Einmal je Takt, vor den Leitern.
void AlleSchliessenPruefen()
  {
   if(!Alle_Verlust_An && !Alle_Gewinn_An) return;
   double summe = 0.0;
   int    n     = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != g_sym) continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
      int mg = OrderMagicNumber();
      if(mg < SlotMagic(0) || mg > SlotMagic(SlotsAktiv() - 1)) continue;
      summe += OrderProfit() + OrderSwap() + OrderCommission();
      n++;
     }
   if(n == 0) return;
   bool zuV = (Alle_Verlust_An && Alle_Verlust > 0.0 && summe <= -Alle_Verlust);
   bool zuG = (Alle_Gewinn_An  && Alle_Gewinn  > 0.0 && summe >=  Alle_Gewinn);
   if(!zuV && !zuG) return;
   int zu = 0;
   for(int j = OrdersTotal() - 1; j >= 0; j--)
     {
      if(!OrderSelect(j, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != g_sym) continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
      int mg2 = OrderMagicNumber();
      if(mg2 < SlotMagic(0) || mg2 > SlotMagic(SlotsAktiv() - 1)) continue;
      if(Handel.Schliesse(OrderTicket(), OrderLots())) zu++;
     }
   Log.Schreib(StringConcatenate("ALLE GESCHLOSSEN: ", IntegerToString(zu), " Position(en) bei ",
               DoubleToString(summe, 2), (zuV ? " (Gesamtverlust)" : " (Gesamtgewinn)")));
  }

//--- SL/TP-SCHUTZ nach dem Vorbild des Managers V.241.
//---
//--- Gemerkt ist je Ticket der SL und TP, den der EA selbst gesetzt hat.
//--- Weicht der Wert beim Broker ab, hat ein MENSCH ihn verschoben:
//---   SL_Hand 1  jede Aenderung zurueck, auch enger (Stopp-Halter)
//---   SL_Hand 2  weiter weg zurueck, enger bleibt (SL-Rueckholung)
//---   SL_Hand 3  der SL wird nicht angefasst
//---   geloeschter SL wird neu gesetzt
//---   TP: naeher, weiter weg oder geloescht -> zurueck
//--- Steht der Kurs schon hinter dem gemerkten SL, laesst er sich nicht
//--- mehr setzen - dann uebernimmt der Overshoot-Schutz mit Gnadenfrist
//--- und Notbremse. Waere der gemerkte TP schon erreicht, wird
//--- geschlossen, genau wie es der TP getan haette.
void SchutzPruefe()
  {
   bool slAn = (SL_Hand != SLH_FREI);
   //--- V.44: Der Knopf L-SL bzw. L-TP hat diese Leiter freigegeben.
   if(g_slFrei[g_slotAkt]) slAn = false;
   bool tpAn = (TP_Schutz_An && !g_tpFrei[g_slotAkt]);
   if(!slAn && !tpAn) return;
   double pip   = Sym.PipSize();
   double tolSL = Schutz_TolPips * pip; if(tolSL < 2.0 * pip) tolSL = 2.0 * pip;
   double tolTP = Schutz_TolPips * pip; if(tolTP < pip)       tolTP = pip;
   int    dig   = (int)MarketInfo(g_sym, MODE_DIGITS);

   for(int i = 0; i < g_offeneAnz; i++)
     {
      int tk = g_offeneTickets[i];
      if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
      if(OrderCloseTime() != 0) continue;
      int typ = OrderType();
      if(typ != OP_BUY && typ != OP_SELL) continue;

      double slMerk  = WW_TGet(tk, "SLP", 0.0);
      double tpMerk  = WW_TGet(tk, "TPP", 0.0);
      double slJetzt = OrderStopLoss();
      double tpJetzt = OrderTakeProfit();

      //--- Noch nichts gemerkt, etwa ein Ticket aus einer aelteren
      //--- Fassung: den jetzigen Stand als Ausgangspunkt nehmen.
      if(slMerk <= 0.0 && tpMerk <= 0.0)
        {
         SchutzMerke(tk);
         continue;
        }

      //--- Nach einem Fehlschlag nicht in jedem Takt erneut versuchen.
      datetime fehlZeit = (datetime)(long)WW_TGet(tk, "SFAIL", 0.0);
      if(fehlZeit > 0 && TimeCurrent() - fehlZeit < 60) continue;

      double bid  = MarketInfo(g_sym, MODE_BID);
      double ask  = MarketInfo(g_sym, MODE_ASK);
      double kurs = (typ == OP_BUY ? bid : ask);

      double slNeu = slJetzt;
      double tpNeu = tpJetzt;
      string was   = "";

      if(slAn && slMerk > 0.0)
        {
         bool weiter = (slJetzt <= 0.0) ||
                       (typ == OP_BUY ? slJetzt < slMerk - tolSL : slJetzt > slMerk + tolSL);
         bool enger  = (slJetzt > 0.0) &&
                       (typ == OP_BUY ? slJetzt > slMerk + tolSL : slJetzt < slMerk - tolSL);
         if(enger && SL_Hand == SLH_ENGER)
           {
            WW_TSet(tk, "SLP", slJetzt);
            if(Schutz_Log)
               Log.Schreib(StringConcatenate("SL-SCHUTZ: T", IntegerToString(tk),
                           " - SL enger gezogen, neuer Stand ", DoubleToString(slJetzt, dig)));
           }
         else if(weiter || enger)
           {
            bool jenseits = (typ == OP_BUY ? kurs <= slMerk : kurs >= slMerk);
            if(jenseits)
              {
               if(WW_TGet(tk, "SJEN", 0.0) <= 0.0)
                 {
                  WW_TSet(tk, "SJEN", 1.0);
                  if(Schutz_Log)
                     Log.Schreib(StringConcatenate("SL-SCHUTZ: T", IntegerToString(tk),
                                 " - Kurs steht schon hinter dem gemerkten SL ",
                                 DoubleToString(slMerk, dig), ", der Overshoot-Schutz uebernimmt"));
                 }
              }
            else
              {
               WW_TSet(tk, "SJEN", 0.0);
               slNeu = slMerk;
               was   = (slJetzt <= 0.0 ? "SL geloescht"
                        : (weiter ? "SL weiter weg gezogen" : "SL enger gezogen"));
              }
           }
        }

      if(tpAn && tpMerk > 0.0 && MathAbs(tpJetzt - tpMerk) > tolTP)
        {
         bool erreicht = (typ == OP_BUY ? bid >= tpMerk : ask <= tpMerk);
         if(erreicht)
           {
            if(Schutz_Log)
               Log.Schreib(StringConcatenate("TP-SCHUTZ: T", IntegerToString(tk),
                           " - der gemerkte TP ", DoubleToString(tpMerk, dig),
                           " ist schon erreicht, Position wird geschlossen"));
            Handel.Schliesse(tk, OrderLots());
            continue;
           }
         tpNeu = tpMerk;
         if(was != "") was = was + ", ";
         was = was + (tpJetzt <= 0.0 ? "TP geloescht" : "TP verschoben");
        }

      if(was == "") continue;

      if(Handel.SetzePreise(tk, slNeu, tpNeu))
        {
         WW_TSet(tk, "SFAIL", 0.0);
         if(Schutz_Log)
            Log.Schreib(StringConcatenate("SL-SCHUTZ: T", IntegerToString(tk), " - ", was,
                        " -> zurueckgesetzt auf SL ", DoubleToString(slNeu, dig),
                        " / TP ", DoubleToString(tpNeu, dig)));
        }
      else
        {
         WW_TSet(tk, "SFAIL", (double)TimeCurrent());
         if(Schutz_Log)
            Log.Schreib(StringConcatenate("SL-SCHUTZ: T", IntegerToString(tk), " - ", was,
                        ", Zuruecksetzen abgelehnt (", IntegerToString(GetLastError()),
                        "). Neuer Versuch in 60 s."));
        }
     }
  }

//--- Ein Takt fuer die GERADE GELADENE Leiter. Der Inhalt ist
//--- unveraendert der aus V.28 - er weiss nichts von Slots und muss es
//--- auch nicht: vor dem Aufruf liegt der richtige Stand in den
//--- globalen Variablen, danach wird er wieder weggesichert.
void TickSlot()
  {
   //--- Beim Kontostand hat jede Leiter ihr eigenes Kapital.
   LeiterPruefen();
   Handel.SammleOffene();
   Waechter.UebernimmNeue();
   //--- Vor allem anderen: stehen SL und TP noch da, wo sie hingehoeren?
   SchutzPruefe();
   //--- V.41: SL dem laufenden ATR nachfuehren (nur SL_ATR_Folge 2).
   SlAtrFolgen();
   //--- V.47: alle Positionen bei Gesamtgewinn/-verlust (Manager 99), dann
   //--- die Stufen im laufenden Trade (Manager 70, 75-98) und die Wuensche
   //--- TP aufweiten, SL aufs Ziel und SL fuer Freilaeufer.
   AlleSchliessenPruefen();
   Handel.SammleOffene();
   StufenTakt();
   //--- Limit-Auftrag ausgeloest oder abgelaufen?
   LimitPflege();

   //--- Wurde etwas geschlossen? Dann verbuchen und die Stufe setzen.
   bool warGewinn = false;
   bool gebucht   = Waechter.PruefeGeschlossene(warGewinn);
   if(gebucht) Handel.SammleOffene();

   //--- REIHENFOLGE IST WICHTIG: erst verbuchen, dann entscheiden.
   //--- Andersherum landete die Gutschrift im NEUEN Durchgang.
   if(gebucht)
     {
      int offenLeiter = Handel.LeiterAnzahl();

      if(offenLeiter == 0)
        {
         //--- Normalfall: nichts mehr offen, die Stufe wandert weiter.
         Maschine.RueckeWeiter(warGewinn);
        }
      else if(Waechter_ZyklusEndeBeiZiel && g_defizit <= 0.0
              && (g_zyklusHatteVerlust || g_teilKnopfDeckung
                  || (Waechter_OhneDefizit && g_zyklusPL > 0.0)))
        {
         //--- TEIL-SCHLUSS-FALL: Das Defizit ist gedeckt, es haengt aber
         //--- noch ein Rest im Markt. Der Durchgang ist damit gelaufen -
         //--- der Rest laeuft als Freilaeufer weiter.
         //--- V.41: mit Waechter_OhneDefizit auch ohne Verlust davor,
         //--- sobald der Durchgang im Plus steht (z.B. Stufe 1).
         //--- Massgeblich ist das WIRKLICH verbuchte Geld, nicht der
         //--- Schliess-Vorgang. Darum stimmt es auch bei Modus 3, wo
         //--- mehrere gedeckelte Teil-Schluesse noetig sein koennen.
         int frei = Maschine.GibRestFrei();
         Log.Schreib(StringConcatenate("Defizit gedeckt bei noch ",
                     IntegerToString(offenLeiter), " offenen Position(en) - ",
                     IntegerToString(frei), " als Freilaeufer freigegeben"));
         Maschine.BeendeDurchgang();
        }
      Handel.SammleOffene();
      //--- Die Kerzensperre laeuft ab dem Schluss. Ohne sie ginge die
      //--- naechste Stufe im selben Takt wieder auf.
      SetzeKerzenSperre();
      //--- Und ein alter Pivot-Auftrag der vorigen Stufe ist hinfaellig:
      //--- er traegt noch deren Lot und deren Stop-Abstand.
      if(PivotLaeuft()) PivotAufraeumen("Stufe abgeschlossen, Auftrag neu rechnen");
      //--- Die Statuszeile meldet die Schliessung. Bis V.29 blieb dort
      //--- "Stufe 2 eroeffnet" stehen, obwohl der Trade laengst zu war.
      //--- Leiter, Stufe, dann in Klammern Richtung, Symbol und Ergebnis,
      //--- danach OHNE Leerzeichen der Pfeil auf die naechste Stufe:
      //--- Leiter 3, Stufe 2-(SHORT-BTCUSD-geschlossen -3.00-$)->weiter mit Stufe 3
      g_hinweis = StringConcatenate(
                  (SlotsAktiv() > 1 ? "Leiter " + IntegerToString(g_slotAkt + 1) + ", " : ""),
                  "Stufe ", IntegerToString(g_letztStufeZu), "-(",
                  (g_letztTyp >= 0 ? RichtungTxt(g_letztTyp) + "-" : ""),
                  g_sym, "-geschlossen ", GeldTxt(g_letztBuchung), ")",
                  Status_Pfeil, "weiter mit Stufe ", IntegerToString(g_aktStufe));
      g_hinweisFarbe = (g_letztBuchung >= 0.0 ? Farbe_Plus : Farbe_Minus);
      Zustand.Speichere();
     }

   g_freilaeufer = g_offeneAnz - Handel.LeiterAnzahl();
   Waechter.MerkeStand();
   Waechter.OvershootSchutz();
   Waechter.Profitwaechter();
   Waechter.Sicherung();
   Waechter.SchutzGrenzen();

   //--- Ganz zum Schluss: vorgemerkte Order und selbsttaetiger
   //--- Einstieg. Erst muessen Buchhaltung und Schutzgrenzen durch
   //--- sein, sonst koennte der EA in eine gerade gezogene Notbremse
   //--- hinein eine neue Position eroeffnen.
   PruefeWarteschlange();
   PivotPflege();
  }

//--- Kommt Slot a vor Slot b an die Reihe? Offenes Defizit zuerst,
//--- darunter die niedrigste Stufe, sonst die kleinere Nummer.
bool SlotVor(int a, int b)
  {
   bool dA = (g_slot[a].defizit > 0.0);
   bool dB = (g_slot[b].defizit > 0.0);
   if(dA != dB) return dA;
   if(g_slot[a].aktStufe != g_slot[b].aktStufe)
      return (g_slot[a].aktStufe < g_slot[b].aktStufe);
   return (a < b);
  }

//--- AUTOMATIK UEBER ALLE LEITERN GEMEINSAM.
//---
//--- Bis V.29 lief die Automatik in TickSlot() fuer JEDE Leiter einzeln,
//--- ohne Grenze ueber alle. Bei 5 Leitern konnten im selben Takt fuenf
//--- Positionen aufgehen. Jetzt:
//---   1. belegte Leitern zaehlen - offene Position, liegender Auftrag,
//---      Vormerkung; auch Trades von Hand zaehlen mit
//---   2. ist Auto_MaxLeitern erreicht, passiert nichts
//---   3. freie Leitern ordnen: offenes Defizit zuerst, darunter die
//---      niedrigste Stufe - so bleiben wenige Leitern zugleich im Minus
//---   4. der Reihe nach die Automatik der Leiter pruefen, bis die
//---      Grenze erreicht ist
void AutomatikAlleLeitern()
  {
   if(HandelsModus != TM_AUTO) return;

   int anz  = SlotsAktiv();
   int maxL = Auto_MaxLeitern;
   if(maxL < 1)   maxL = 1;
   if(maxL > anz) maxL = anz;

   int kand[WW_MAX_SLOTS];
   ArrayInitialize(kand, 0);
   int kAnz   = 0;
   int belegt = 0;
   for(int s = 0; s < anz; s++)
     {
      SlotWechsel(s);
      if(SlotIstFrei()) { kand[kAnz] = s; kAnz++; }
      else belegt++;
     }
   if(belegt >= maxL || kAnz == 0) return;

   //--- Der zuletzt geladene Stand muss im Feld stehen, bevor sortiert wird.
   SlotSichern(g_slotAkt);
   for(int a = 1; a < kAnz; a++)
     {
      int k = kand[a];
      int b = a - 1;
      while(b >= 0 && SlotVor(k, kand[b]))
        {
         kand[b + 1] = kand[b];
         b--;
        }
      kand[b + 1] = k;
     }

   for(int j = 0; j < kAnz && belegt < maxL; j++)
     {
      SlotWechsel(kand[j]);
      PruefeAutomatik();
      if(!SlotIstFrei()) belegt++;
     }
  }

void OnTick()
  {
   if(!g_initOK) return;
   TimerNachfassen();
   VerwaltungsTakt();
  }

//--- DIE GANZE VERWALTUNG. Laeuft wie im Manager V.241 bei jedem Tick UND
//--- jede Sekunde im Timer. Bis V.33 nur bei Ticks: kamen 30 Sekunden keine,
//--- zog der EA einen von Hand verschobenen SL 30 Sekunden lang nicht
//--- zurueck. Alles darin fragt den Zustand ab und tut nur, was noch zu tun
//--- ist - ein zweiter Lauf in derselben Sekunde findet also nichts Neues.
void VerwaltungsTakt()
  {
   if(!g_initOK) return;

   //--- Kontoweite Dinge einmal, nicht je Slot.
   Waechter.PruefeTagesWechsel();
   Stats.PflegeDrawdown();
   //--- V.42: kleinster, groesster und mittlerer Spread des Tages.
   SpreadTagPflegen();
   //--- V.43: SL-Abstand merken, die Leiter braucht ihn fuer Kapital_MaxAuto.
   g_slDist = Markt.SL_Distanz(OP_BUY);

   //--- Jede Leiter der Reihe nach. SlotWechsel sichert den alten
   //--- Stand weg und holt den neuen herein.
   int anz = SlotsAktiv();
   for(int s = 0; s < anz; s++)
     {
      SlotWechsel(s);
      TickSlot();
     }

   //--- Automatik erst NACH allen Leitern und ueber alle zusammen.
   AutomatikAlleLeitern();

   //--- Zum Schluss den Slot laden, den das Dashboard zeigt.
   if(g_slotAnzeige >= anz) g_slotAnzeige = 0;
   SlotWechsel(g_slotAnzeige);
  }

//==================================================================
//  KNOPFDRUCK
//==================================================================
//--- Handelsmodus MANUELL <-> AUTOMATIK, mit Rueckfrage. Gemeinsam fuer den
//--- Knopf MAN/AUTO unten und seit V.39 den Kopfknopf A.
void ModusUmschalten()
  {
   string neu = (HandelsModus == TM_MANUELL ? ModTxt(2, "AUTOMATIK") : ModTxt(1, "MANUELL"));
   string warnM = (HandelsModus == TM_MANUELL ? KapitalWarnung() : "");
   if(Rueckfrage(Frage_Modus, "Handelsmodus",
        (warnM != "" ? warnM + "\n\n" : "") + "Handelsmodus umschalten auf:\n" + neu + " ?"))
     {
      HandelsModus = (HandelsModus == TM_MANUELL ? TM_AUTO : TM_MANUELL);
      //--- Frisch auf AUTOMATIK: nicht mitten in der laufenden Kerze
      //--- sofort einsteigen, sondern die Sperre neu anlaufen lassen.
      if(HandelsModus == TM_AUTO)
        {
         //--- Die Sperre fuer ALLE Leitern. Bis V.29 bekam sie nur die
         //--- angezeigte, alle anderen durften sofort einsteigen.
         int merkK = g_slotAkt;
         for(int sk = 0; sk < SlotsAktiv(); sk++)
           {
            SlotWechsel(sk);
            SetzeKerzenSperre();
           }
         SlotWechsel(merkK);
        }
      g_hinweis      = "Handelsmodus: " + neu;
      g_hinweisFarbe = Farbe_Warnung;
      Log.Schreib(g_hinweis);
      Zustand.Speichere();
     }
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   //--- Chartgroesse geaendert: das OsMA-Feld misst seine Lage neu.
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      g_OspLastMs = 0;
      g_OspSig    = "";
      OSP_Update();
      //--- V.35: die Kaesten der Preislevel sitzen in Bildschirm-Pixeln und
      //--- muessen beim Zoomen und Scrollen sofort mitwandern.
      Lvl_UpdateAll();
      ChartRedraw();
      return;
     }
   //--- V.46: Oberkante des OsMA-Feldes ziehen. MT4 meldet bei jeder
   //--- Mausbewegung die Position und ob die linke Taste gedrueckt ist.
   if(id == CHARTEVENT_MOUSE_MOVE)
     {
      if(!OSP_Ziehen || !g_OspOn || g_ospH <= 0) return;
      int mx = (int)lparam;
      int my = (int)dparam;
      bool taste = (StringToInteger(sparam) == 1);
      if(!taste)
        {
         if(g_ospZieht)
           {
            g_ospZieht = false;
            ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
            Zustand.Speichere();
            Log.Schreib(StringConcatenate("OsMA-Feld auf ", IntegerToString(OSP_HoeheJetzt()),
                        " Bildpunkte gezogen"));
           }
         return;
        }
      if(!g_ospZieht)
        {
         //--- Nur die Oberkante fasst an, vier Bildpunkte Toleranz.
         if(mx < g_ospLeft || mx > g_ospLeft + g_ospW) return;
         if(my < g_ospTop - 4 || my > g_ospTop + 4)    return;
         g_ospZieht = true;
         g_ospZiehY = my;
         g_ospZiehH = OSP_HoeheJetzt();
         ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
         return;
        }
      int neu = g_ospZiehH + (g_ospZiehY - my);
      if(neu < 40)  neu = 40;
      if(neu > 900) neu = 900;
      if(neu != g_ospHoehe)
        {
         g_ospHoehe = neu;
         g_OspSig   = "";
         OSP_Update();
         ChartRedraw();
        }
      return;
     }

   //--- V.46: Klick ins OsMA-Feld oder ins Dashboard holt es nach vorn.
   if(id == CHARTEVENT_CLICK)
     {
      int cx = (int)lparam;
      int cy = (int)dparam;
      if(OSP_VornBeiKlick && g_OspOn && g_ospH > 0 &&
         cx >= g_ospLeft && cx <= g_ospLeft + g_ospW &&
         cy >= g_ospTop  && cy <= g_ospTop + g_ospH)
        {
         g_OspSig = "";
         OSP_Update();
         g_vornSperre = TimeCurrent() + Dashboard_VornSek;
         ChartRedraw();
         return;
        }
      if(Dashboard_VornBeiKlick && Dashboard_An && !g_minimiert &&
         cx >= Dashboard_X - 8 && cx <= Dashboard_X + PanelBreite() &&
         cy >= Dashboard_Y - 8 && cy <= Dashboard_Y + 900)
        {
         Panel.VornJetzt();
         ChartRedraw();
        }
      return;
     }

   if(id != CHARTEVENT_OBJECT_CLICK) return;

   //--- V.46: die zwei Hoehen-Knoepfe am OsMA-Feld.
   if(sparam == "WWG_OSB_UP" || sparam == "WWG_OSB_DN")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      int schritt = OSP_Hoehe_Schritt; if(schritt < 5) schritt = 5;
      int neuH = OSP_HoeheJetzt() + (sparam == "WWG_OSB_UP" ? schritt : -schritt);
      if(neuH < 40)  neuH = 40;
      if(neuH > 900) neuH = 900;
      g_ospHoehe = neuH;
      g_OspSig   = "";
      OSP_Update();
      Zustand.Speichere();
      ChartRedraw();
      return;
     }

   //--- Knopf des OsMA-Feldes unten rechts im Chart.
   if(sparam == "WWG_OSB_BTN")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      if(Rueckfrage(Frage_Kopf_OSMA, "OsMA-Feld",
           (g_OspOn ? "OsMA-Feld ausblenden?" : "OsMA-Feld einblenden?")))
        {
         g_OspOn = !g_OspOn;
         if(!g_OspOn) OSP_Delete(); else g_OspSig = "";
         Zustand.Speichere();
         OSP_Update();
        }
      ChartRedraw();
      return;
     }
   if(StringFind(sparam, WW_PRE) != 0) return;

   //--- Der Knopf darf nicht gedrueckt stehenbleiben.
   ObjectSetInteger(0, sparam, OBJPROP_STATE, false);

   string knopf = StringSubstr(sparam, StringLen(WW_PRE));

   //--- Schalter an den Trennlinien: Z0 bis Z8. Genau zwei Zeichen,
   //--- damit ZYK, ZIE und ZPL nicht mit hineinfallen.
   if(StringLen(knopf) >= 2 && StringLen(knopf) <= 3 && StringSubstr(knopf, 0, 1) == "Z" &&
      StringSubstr(knopf, 1) == IntegerToString((int)StringToInteger(StringSubstr(knopf, 1))))
     {
      int blk = (int)StringToInteger(StringSubstr(knopf, 1));
      if(blk >= 0 && blk < WW_BLOECKE)
        {
         if(!Rueckfrage(Frage_Zuklappen, "Block",
              (g_zuBlock[blk] ? "Block wieder aufklappen?" : "Block zuklappen?")))
            return;
         g_zuBlock[blk] = !g_zuBlock[blk];
         Zustand.Speichere();
         //--- Neu aufbauen, damit der Rahmen mitwaechst oder schrumpft.
         Panel.Baue();
         ChartRedraw();
         return;
        }
     }

   //--- ORDER-ART: M, L oder K. Reine Umschaltung, es wird nichts
   //--- eroeffnet - darum ohne Rueckfrage.
   if(knopf == "ORDM" || knopf == "ORDL" || knopf == "ORDK")
     {
      int neuA = (knopf == "ORDM" ? OA_MARKT : (knopf == "ORDL" ? OA_LIMIT : OA_KERZE));
      if(neuA == OA_KERZE && !Order_Knopf_K_Zeigen) return;
      //--- V.39: schon gewaehlt? Dann nichts fragen und nichts aendern.
      if(neuA == g_orderArt)
        {
         g_hinweis      = StringConcatenate("Order-Art steht schon auf ", OrderArtTxt());
         g_hinweisFarbe = Farbe_Wert;
         //--- V.40: Hinweisfenster mit denselben Angaben wie beim Umstellen.
         OrderArtBereitsMelden(neuA);
         Panel.Zeichne();
         ChartRedraw();
         return;
        }
      //--- V.39: Rueckfrage mit Erklaerung, was BUY und SELL danach tun.
      if(!Rueckfrage(Frage_OrderArt, "Order-Art umstellen", OrderArtFrage(neuA))) return;
      g_orderArt = neuA;
      g_hinweis  = StringConcatenate("Order-Art: ", OrderArtTxt(),
                   (neuA == OA_KERZE
                    ? "  (" + KerzenOpenTxt() + ", noch " + KerzenRestTxt() + ")" : ""));
      g_hinweisFarbe = Farbe_Wert;
      Log.Schreib(g_hinweis);
      Zustand.Speichere();
      Panel.Baue();
      ChartRedraw();
      return;
     }

   //--- Umschalter der angezeigten Leiter.
   if(knopf == "SLOT")
     {
      int anzS = SlotsAktiv();
      if(anzS > 1)
        {
         int naechste = (g_slotAnzeige + 1) % anzS;
         if(!Rueckfrage(Frage_Leiter, "Leiter anzeigen",
              StringConcatenate("Leiter ", IntegerToString(naechste + 1), " von ",
              IntegerToString(anzS), " anzeigen?")))
            return;
         g_slotAnzeige = naechste;
         SlotWechsel(g_slotAnzeige);
         Handel.SammleOffene();
         g_hinweis      = StringConcatenate("Leiter ",
                          IntegerToString(g_slotAnzeige + 1), " wird gezeigt");
         g_hinweisFarbe = Farbe_Wert;
         Panel.Baue();
         ChartRedraw();
        }
      return;
     }

   //--- Leiter-Knoepfe LKN1 bis LKN10 ueber den Stufenknoepfen.
   if(StringFind(knopf, "LKN") == 0)
     {
      int nrL = (int)StringToInteger(StringSubstr(knopf, 3)) - 1;
      if(nrL >= 0 && nrL < SlotsAktiv() && nrL != g_slotAnzeige)
        {
         if(!Rueckfrage(Frage_Leiter, "Leiter anzeigen",
              StringConcatenate("Leiter ", IntegerToString(nrL + 1), " von ",
              IntegerToString(SlotsAktiv()), " anzeigen?")))
            return;
         g_slotAnzeige = nrL;
         SlotWechsel(nrL);
         Handel.SammleOffene();
         g_hinweis      = StringConcatenate("Leiter ", IntegerToString(nrL + 1), " wird gezeigt");
         g_hinweisFarbe = Farbe_Wert;
         Panel.Baue();
         ChartRedraw();
        }
      return;
     }

   //--- Stufenknoepfe: immer nur einer gilt.
   if(StringFind(knopf, "ST") == 0)
     {
      if(HandelsModus == TM_AUTO)
        {
         g_hinweis      = "Knoepfe gesperrt - Modus steht auf 2 AUTOMATIK";
         g_hinweisFarbe = Farbe_Warnung;
         Panel.Zeichne(); ChartRedraw();
         return;
        }
      int nr = (int)StringToInteger(StringSubstr(knopf, 2));
      if(nr >= 1 && nr <= g_stufenN)
        {
         //--- Wann wird nachgefragt? Bei Abweichung von der logischen
         //--- Stufe, immer, oder nie - und IMMER bei einem zu grossen
         //--- Sprung, damit ein Fehlklick nicht durchrutscht.
         bool weichtAb = (nr != g_logischeStufe);
         int  sprung   = (int)MathAbs(nr - g_logischeStufe);
         bool fragen   = false;
         if(Frage_Stufe == FS_IMMER) fragen = true;
         else if(Frage_Stufe == FS_ABWEICHEN && weichtAb) fragen = true;
         if(Max_Stufensprung > 0 && sprung > Max_Stufensprung) fragen = true;

         if(fragen)
           {
            double risNeu = Leiter.Betrag(nr);
            double risLog = Leiter.Betrag(g_logischeStufe);
            string vielfach = "";
            if(risLog > 0.0 && risNeu > risLog)
               vielfach = StringConcatenate("\n\nDas ist ",
                          DoubleToString(risNeu / risLog, 1),
                          "x mehr Risiko als die logische Stufe.");

            string text = StringConcatenate(
               "Stufe ", IntegerToString(nr), " aktivieren?\n\n",
               InfoLeiter(), "\n",
               "Logisch waere:  ", IntegerToString(g_logischeStufe),
               "  (Risiko ", DoubleToString(risLog, 2), ")\n",
               "Gewaehlt:       ", IntegerToString(nr),
               "  (Risiko ", DoubleToString(risNeu, 2), ")",
               vielfach);

            if(!Rueckfrage(true, "Stufe wechseln", text))
              { Panel.Zeichne(); ChartRedraw(); return; }
           }

         //--- Modus 5 greift schon hier, damit gar nicht erst ein
         //--- zu grosser Einsatz im Markt landet.
         if(StufenFolge == SF_DECKEL && Max_Stufensprung > 0)
           {
            int grenze = g_logischeStufe + Max_Stufensprung;
            if(grenze > g_stufenN) grenze = g_stufenN;
            if(nr > grenze)
              {
               Log.Schreib(StringConcatenate("Deckel: Stufe ", IntegerToString(nr),
                           " auf ", IntegerToString(grenze), " begrenzt"));
               nr = grenze;
              }
           }

         if(nr != g_aktStufe)
           {
            g_vorherStufe = g_aktStufe;
            g_vorherWie   = 1;
            Log.Schreib(StringConcatenate("Stufe von Hand: ", IntegerToString(g_aktStufe),
                        " -> ", IntegerToString(nr), " (Stufenknopf)"));
           }
         g_aktStufe = nr;
         g_hinweis  = StringConcatenate("Stufe ", IntegerToString(nr),
                      " gewaehlt - Risiko ", DoubleToString(Leiter.Betrag(nr), 2));
         g_hinweisFarbe = Farbe_Plus;
         Log.Schreib(g_hinweis);
         Zustand.Speichere();
        }
     }
   else if(knopf == "BUY" || knopf == "SELL")
     {
      bool kauf = (knopf == "BUY");

      //--- Seit V.30 gilt die ANGEZEIGTE Leiter. Bis V.29 suchte der Knopf
      //--- selbst eine freie und sprang dorthin - welche es wurde, hing
      //--- davon ab, welche gerade zu sehen war.
      if(HandelsModus == TM_MANUELL && !g_pause &&
         g_warteTyp < 0 && !PivotLaeuft() && g_pvWunsch < 0)
        {
         if(g_slotAkt != g_slotAnzeige) SlotWechsel(g_slotAnzeige);
         Handel.SammleOffene();
         string sperre = "";
         if(!SlotDarf(g_slotAkt, (kauf ? OP_BUY : OP_SELL)))
            sperre = StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), " handelt nur ",
                     (SlotRichtung(g_slotAkt) == (int)SR_LONG ? "Long" : "Short"));
         else if(Handel.LeiterAnzahl() > 0)
            sperre = StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1),
                     " hat schon eine offene Position",
                     (SlotsAktiv() > 1 ? " - andere Leiter waehlen" : ""));
         if(sperre != "")
           {
            g_hinweis      = sperre;
            g_hinweisFarbe = Farbe_Warnung;
            Panel.Zeichne(); ChartRedraw();
            return;
           }
        }

      if(g_warteTyp >= 0)
        {
         //--- Es liegt schon eine Vormerkung. Ein zweiter Druck nimmt
         //--- sie zurueck, statt eine zweite daraufzusetzen.
         WarteAbbrechen("von Hand zurueckgenommen");
        }
      else if(g_limitTk > 0)
        {
         //--- Dasselbe fuer den Limit-Auftrag.
         if(Rueckfrage(true, "Limit-Auftrag",
              "Auf dieser Leiter liegt schon ein Limit-Auftrag.\n\nLimit-Auftrag loeschen?"))
            LimitLoeschen("von Hand zurueckgenommen");
        }
      else if(PivotModus() && (PivotLaeuft() || g_pvWunsch >= 0))
        {
         //--- Dasselbe fuer den Pivot-Auftrag: zweiter Druck nimmt ihn weg.
         PivotAufraeumen("von Hand zurueckgenommen");
         g_hinweis      = "Pivot-Auftrag zurueckgenommen";
         g_hinweisFarbe = Farbe_Warnung;
        }
      else if(HandelsModus == TM_AUTO)
        {
         g_hinweis      = "Knoepfe gesperrt - Modus steht auf 2 AUTOMATIK";
         g_hinweisFarbe = Farbe_Warnung;
        }
      else if(g_pause)
        {
         g_hinweis      = "EA pausiert: " + g_pauseGrund;
         g_hinweisFarbe = Farbe_Warnung;
        }
      else
        {
         double betrag = Leiter.Betrag(g_aktStufe);
         double slD    = Markt.SL_Distanz(kauf ? OP_BUY : OP_SELL);
         string meld;
         double slTmp  = slD;
         double lots   = Markt.BerechneLot(betrag, slTmp, meld);

         string warnK = KapitalWarnung();
         if(warnK != "") Log.Schreib(warnK);
         string text = StringConcatenate(
            (warnK != "" ? warnK + "\n\n" : ""),
            (kauf ? "KAUFEN" : "VERKAUFEN"), " auf ", g_sym, "?\n\n",
            InfoLeiter(), "\n",
            "Stufe:   ", IntegerToString(g_aktStufe), " / ", IntegerToString(g_stufenN), "\n",
            "Risiko:  ", GeldTxt(-betrag), "\n",
            "Lots:    ", DoubleToString(lots, 2), "\n",
            "SL:      ", DoubleToString(slTmp / Sym.PipSize(), 1), " Pips\n",
            "TP:      ", DoubleToString(Markt.TP_Distanz(slTmp) / Sym.PipSize(), 1), " Pips\n",
            "Defizit: ", GeldTxt(-g_defizit));
         if(meld != "") text = text + "\n\nHinweis: " + meld;

         if(PivotModus())
            text = text + StringConcatenate("\n\nEs wird KEIN Marktkauf ausgeloest,\n",
                   "sondern ein ", (PivotAbpraller() ? "LIMIT" : "STOP"),
                   "-Auftrag am Pivot\n(", IntegerToString(Pivot_Kerzen),
                   " Kerzen, ", DoubleToString(Pivot_Abstand, 1), " Pips Abstand).");
         else if(Warte_Spread_An)
            text = text + StringConcatenate("\n\nLiegt der Spread zu hoch, wird die\n",
                   "Order vorgemerkt und eroeffnet, sobald\ner faellt (laengstens ",
                   IntegerToString(Warte_Spread_Sek), "s).");

         //--- WOMIT eroeffnet wird. 1 = Markt, 2 = Limit, 3 = Kerzen-Open,
         //--- 0 = nichts. Die Zahlen sind dieselben wie in ENUM_ORDER_ART.
         bool fragen  = (kauf ? Frage_Buy : Frage_Sell);
         int  antwort = 0;

         //--- Seit V.32 sagen die Knoepfe M / L / K, WOMIT eroeffnet wird.
         //--- Dann braucht die Rueckfrage nur Ja oder Nein und kann genau
         //--- beschreiben, was gleich passiert. MT4 kann in einer
         //--- MessageBox ohnehin nur drei Knoepfe - ein vierter fuer das
         //--- Kerzen-Open waere gar nicht moeglich gewesen.
         bool ueberKnopf = (Order_Knoepfe_Zeigen && !PivotModus());
         if(ueberKnopf)
           {
            int wahl = g_orderArt;
            if(wahl == OA_KERZE && !Order_Knopf_K_Zeigen) wahl = OA_MARKT;
            string zus;
            if(wahl == OA_LIMIT)
              {
               double lpK = (kauf ? MarketInfo(g_sym, MODE_ASK) - LimitAbstand() * Sym.PipSize()
                                  : MarketInfo(g_sym, MODE_BID) + LimitAbstand() * Sym.PipSize());
               zus = StringConcatenate("\n\nOrder-Art:  2-LIMIT\n",
                     (kauf ? "BUY LIMIT " : "SELL LIMIT "),
                     DoubleToString(LimitAbstand(), 0), " Pips ",
                     (kauf ? "unter" : "ueber"), " dem Kurs\n",
                     "Limit-Kurs:  ", DoubleToString(lpK, g_digits));
              }
            else if(wahl == OA_KERZE)
               zus = StringConcatenate("\n\nOrder-Art:  3-KERZEN-OPEN\n",
                     "Eroeffnet beim ersten Tick der naechsten ", KerzenOpenTxt(),
                     "-Kerze,\nalso zum Markt - nicht genau zum Open-Kurs.\n",
                     "Die laufende Kerze hat noch ", KerzenRestTxt(), ".");
            else
               zus = "\n\nOrder-Art:  1-MARKET\nEroeffnet sofort zum Kurs.";
            if(Rueckfrage(fragen, (kauf ? "Kauf bestaetigen" : "Verkauf bestaetigen"),
                 text + zus))
               antwort = wahl;
           }
         else
           {
            //--- Ohne die Knoepfe bleibt der alte Weg: die Rueckfrage mit
            //--- drei Antworten, JA = Markt, NEIN = Limit, ABBRECHEN = nichts.
            bool mitLimit = (Limit_Anbieten && fragen && !PivotModus() &&
                             !(IsTesting() || IsOptimization() || IsVisualMode()));
            if(mitLimit)
              {
               double lp = (kauf ? MarketInfo(g_sym, MODE_ASK) - LimitAbstand() * Sym.PipSize()
                                 : MarketInfo(g_sym, MODE_BID) + LimitAbstand() * Sym.PipSize());
               string textL = StringConcatenate(text, "\n\n",
                              "JA          = sofort zum Markt\n",
                              "NEIN        = ", (kauf ? "BUY LIMIT " : "SELL LIMIT "),
                              DoubleToString(LimitAbstand(), 0), " Pips ",
                              (kauf ? "unter" : "ueber"), " dem Kurs (", DoubleToString(lp, g_digits), ")\n",
                              "ABBRECHEN   = nichts");
               int mb = MessageBox(FrageAusrichten(textL), (kauf ? "Kauf bestaetigen" : "Verkauf bestaetigen"),
                                   MB_YESNOCANCEL | MB_ICONQUESTION);
               antwort = (mb == IDYES ? 1 : (mb == IDNO ? 2 : 0));
              }
            else
               antwort = (Rueckfrage(fragen, (kauf ? "Kauf bestaetigen" : "Verkauf bestaetigen"), text) ? 1 : 0);
           }

         if(antwort == 2)
            LimitAufgeben(kauf);
         else if(antwort == 3)
            KerzeAnfordern(kauf ? OP_BUY : OP_SELL, "Knopf");
         else if(antwort == 1)
           {
            if(PivotModus())
              {
               //--- Kein sofortiger Kauf, sondern ein Auftrag am Pivot.
               g_pvWunsch = (kauf ? OP_BUY : OP_SELL);
               g_hinweis  = StringConcatenate("Pivot-Auftrag ",
                            (kauf ? (PivotAbpraller() ? "BUYLIMIT" : "BUYSTOP")
                                  : (PivotAbpraller() ? "SELLLIMIT" : "SELLSTOP")),
                            " angefordert");
               g_hinweisFarbe = Farbe_Warnung;
               Log.Schreib("Knopf: " + g_hinweis);
              }
            else
               EinstiegAnfordern(kauf ? OP_BUY : OP_SELL, "Knopf");
           }
        }
     }
   else if(StringFind(knopf, "K_") == 0)
     {
      if(knopf == "K_SLA" || knopf == "K_TPFA")
        {
         //--- V.46: SL bzw. TP ALLER Leitern freigeben oder fixieren.
         bool istSLa = (knopf == "K_SLA");
         string wasA = (istSLa ? "SL" : "TP");
         bool alleFix = true;
         for(int sa = 0; sa < SlotsAktiv(); sa++)
            if(istSLa ? g_slFrei[sa] : g_tpFrei[sa]) alleFix = false;
         Handel.SammleOffene();
         int anzA2 = OffenAlleLeitern();
         string frA = (alleFix
            ? StringConcatenate(wasA, " ALLER ", IntegerToString(SlotsAktiv()),
              " Leiter(n) FREIGEBEN?\n\nDer Schutz laesst ", wasA,
              " dann in Ruhe - du kannst die Linien im Chart ziehen.\n",
              "Nochmal druecken fixiert sie dort.\n\n")
            : StringConcatenate(wasA, " ALLER Leitern wieder FIXIEREN?\n\n",
              "Der EA uebernimmt den Stand, der jetzt im Markt steht.\n\n"));
         frA = StringConcatenate(frA,
              "Symbol:      ", g_sym, "\n",
              "Magic:       ", MagicBereichTxt(), "\n",
              "Positionen:  ", IntegerToString(anzA2), "\n\n",
              NurEigeneTxt(MagicBereichTxt()));
         if(Rueckfrage(Frage_SLFrei, StringConcatenate(wasA, " freigeben"), frA))
           {
            int merkA = g_slotAkt;
            int nA = 0;
            for(int sb = 0; sb < SlotsAktiv(); sb++)
              {
               if(alleFix)
                 {
                  if(istSLa) g_slFrei[sb] = true;
                  else       g_tpFrei[sb] = true;
                  continue;
                 }
               //--- Fixieren: den jetzigen Stand je Leiter uebernehmen.
               SlotWechsel(sb);
               Handel.SammleOffene();
               for(int iA = 0; iA < g_offeneAnz; iA++)
                 {
                  int tkA = g_offeneTickets[iA];
                  if(!OrderSelect(tkA, SELECT_BY_TICKET)) continue;
                  if(OrderCloseTime() != 0) continue;
                  SchutzMerke(tkA);
                  if(istSLa) WW_TSet(tkA, "SAF", OrderStopLoss());
                  nA++;
                 }
               if(istSLa) g_slFrei[sb] = false;
               else       g_tpFrei[sb] = false;
              }
            SlotWechsel(merkA);
            Handel.SammleOffene();
            g_hinweis = (alleFix
                         ? StringConcatenate(wasA, " aller Leitern freigegeben")
                         : StringConcatenate(wasA, " aller Leitern fixiert (",
                           IntegerToString(nA), " Position(en))"));
            g_hinweisFarbe = (alleFix ? Farbe_Warnung : Farbe_Plus);
            Log.Schreib(g_hinweis);
           }
        }
      else if(knopf == "K_SLF" || knopf == "K_TPF")
        {
         //--- V.44: SL bzw. TP der ANGEZEIGTEN Leiter freigeben oder wieder
         //--- fixieren. Freigegeben holt der Schutz nichts zurueck, du kannst
         //--- die Linie im Chart ziehen. Beim Fixieren uebernimmt der EA den
         //--- Stand, der dann im Markt steht.
         bool istSL = (knopf == "K_SLF");
         int  slot  = g_slotAnzeige;
         bool frei  = (istSL ? g_slFrei[slot] : g_tpFrei[slot]);
         string was = (istSL ? "SL" : "TP");
         string lTxt = (SlotsAktiv() > 1
                        ? StringConcatenate("Leiter ", IntegerToString(slot + 1))
                        : "der Leiter");
         Handel.SammleOffene();
         int    anzF  = 0;
         double lotsF = 0.0, flF = 0.0;
         string offF  = LeiterOffenTxt(slot, anzF, lotsF, flF);
         string frage = (frei
            ? StringConcatenate(was, " von ", lTxt, " wieder FIXIEREN?\n\n",
              "Der EA uebernimmt den Stand, der jetzt im Markt steht,\n",
              "und haelt ihn ab sofort wieder fest.\n\n")
            : StringConcatenate(was, " von ", lTxt, " FREIGEBEN?\n\n",
              "Der Schutz laesst ", was, " dann in Ruhe - du kannst die\n",
              "Linie im Chart ziehen. Nochmal druecken fixiert sie dort.\n\n"));
         frage = StringConcatenate(frage,
              "Symbol:      ", g_sym, "\n",
              "Magic:       ", IntegerToString(SlotMagic(slot)), "\n",
              "Offen:       ", offF, "\n",
              "Positionen:  ", IntegerToString(anzF), "\n",
              "Schwebend:   ", GeldTxt(flF));
         if(Rueckfrage(Frage_SLFrei, StringConcatenate(was, " freigeben"), frage))
           {
            int merkF = g_slotAkt;
            SlotWechsel(slot);
            Handel.SammleOffene();
            if(frei)
              {
               //--- Fixieren: den jetzigen Stand als gewollt merken.
               int nF = 0;
               for(int iF = 0; iF < g_offeneAnz; iF++)
                 {
                  int tkF = g_offeneTickets[iF];
                  if(!OrderSelect(tkF, SELECT_BY_TICKET)) continue;
                  if(OrderCloseTime() != 0) continue;
                  SchutzMerke(tkF);
                  if(istSL) WW_TSet(tkF, "SAF", OrderStopLoss());
                  nF++;
                 }
               if(istSL) g_slFrei[slot] = false;
               else      g_tpFrei[slot] = false;
               g_hinweis = StringConcatenate(was, " von ", lTxt, " fixiert (",
                           IntegerToString(nF), " Position(en))");
               g_hinweisFarbe = Farbe_Plus;
              }
            else
              {
               if(istSL) g_slFrei[slot] = true;
               else      g_tpFrei[slot] = true;
               g_hinweis = StringConcatenate(was, " von ", lTxt,
                           " freigegeben - Linie im Chart ziehen, dann fixieren");
               g_hinweisFarbe = Farbe_Warnung;
              }
            SlotWechsel(merkF);
            Handel.SammleOffene();
            Log.Schreib(g_hinweis);
           }
        }
      else if(knopf == "K_BEL" || knopf == "K_BEA")
        {
         //--- V.43: SL auf Break-Even. K_BEL nur die angezeigte Leiter,
         //--- K_BEA alle - genau wie CLOSE und der Kopfknopf X.
         bool alleBE = (knopf == "K_BEA");
         Handel.SammleOffene();
         int anzBE = (alleBE ? OffenAlleLeitern() : Handel.LeiterAnzahl());
         if(anzBE <= 0)
           {
            g_hinweis      = "keine eigene Position offen";
            g_hinweisFarbe = Farbe_Warnung;
           }
         else if(Rueckfrage(Frage_BE, "Break-Even", BeFrageText(alleBE)))
           {
            int gesetzt = 0, weg = 0;
            if(alleBE)
              {
               int merkB = g_slotAkt;
               for(int sb = 0; sb < SlotsAktiv(); sb++)
                 {
                  SlotWechsel(sb);
                  Handel.SammleOffene();
                  int w = 0;
                  gesetzt += SlAufBreakEven("Knopf A2BE", w);
                  weg     += w;
                 }
               SlotWechsel(merkB);
               Handel.SammleOffene();
              }
            else
               gesetzt = SlAufBreakEven("Knopf L2BE", weg);

            g_hinweis      = StringConcatenate(IntegerToString(gesetzt),
                             " SL auf Break-Even gesetzt",
                             (weg > 0 ? ", " + IntegerToString(weg) + " uebersprungen" : ""));
            g_hinweisFarbe = (gesetzt > 0 ? Farbe_Plus : Farbe_Warnung);
            Log.Schreib(g_hinweis);
           }
        }
      else if(knopf == "K_TPL" || knopf == "K_TPA")
        {
         //--- V.43: Teilschluss von Hand, Anteil aus Teil_Knopf_Prozent.
         bool alleTP = (knopf == "K_TPA");
         Handel.SammleOffene();
         int anzTP = (alleTP ? OffenAlleLeitern() : Handel.LeiterAnzahl());
         if(anzTP <= 0)
           {
            g_hinweis      = "keine eigene Position offen";
            g_hinweisFarbe = Farbe_Warnung;
           }
         else if(Rueckfrage(Frage_TeilKnopf, "Teilschluss",
                 (alleTP ? StringConcatenate("ALLE ", IntegerToString(SlotsAktiv()),
                           " Leiter(n) - ", DoubleToString(Teil_Knopf_Prozent, 0),
                           " % schliessen?\n\n", "Magic:  ", MagicBereichTxt(), "\n\n",
                           NurEigeneTxt(MagicBereichTxt()))
                         : TeilFrageText())))
           {
            int    anzZu = 0, weg = 0;
            double lotsZu = 0.0;
            if(alleTP)
              {
               int merkT = g_slotAkt;
               for(int st = 0; st < SlotsAktiv(); st++)
                 {
                  SlotWechsel(st);
                  Handel.SammleOffene();
                  int a = 0, w = 0;
                  lotsZu += TeilSchlussKnopf("Knopf A-TP", a, w);
                  anzZu  += a;
                  weg    += w;
                  if(a > 0) TeilNachlauf();
                 }
               SlotWechsel(merkT);
               Handel.SammleOffene();
              }
            else
              {
               lotsZu = TeilSchlussKnopf("Knopf L-TP", anzZu, weg);
               if(anzZu > 0) TeilNachlauf();
              }

            g_hinweis      = StringConcatenate(DoubleToString(lotsZu, 2), " Lot aus ",
                             IntegerToString(anzZu), " Position(en) geschlossen",
                             (weg > 0 ? ", " + IntegerToString(weg) + " uebersprungen" : ""));
            g_hinweisFarbe = (anzZu > 0 ? Farbe_Plus : Farbe_Warnung);
            Log.Schreib(g_hinweis);
           }
        }
      else if(knopf == "K_AUTO")
        {
         //--- V.39: Handelsmodus direkt aus der Kopfleiste.
         ModusUmschalten();
        }
      else if(knopf == "K_ON")
        {
         string fr = (g_handelAn
            ? "Handel wirklich AUSschalten?\n\nDer EA eroeffnet dann keine neuen\nPositionen mehr. Offene bleiben unberuehrt."
            : "Handel wieder EINschalten?\n\nDer EA darf dann wieder eroeffnen.");
         if(Rueckfrage(Frage_Kopf_ON, "Handel schalten", fr))
           {
            g_handelAn = !g_handelAn;
            g_hinweis  = (g_handelAn ? "Handel eingeschaltet" : "Handel AUSgeschaltet");
            g_hinweisFarbe = (g_handelAn ? Farbe_Plus : Farbe_Warnung);
            Log.Schreib(g_hinweis);
           }
        }
      else if(knopf == "K_X")
        {
         //--- Seit V.32 nimmt der Kopfknopf ALLE Leitern. Bis V.31 filterte
         //--- auch er nur auf g_magicAkt und schloss damit dasselbe wie
         //--- CLOSE unten - fuer "alles zu" gab es gar keinen Knopf.
         Handel.SammleOffene();
         int    anzA  = 0;
         double lotsA = 0.0, flA = 0.0;
         string liste = AlleLeiternTxt(anzA, lotsA, flA);
         if(anzA <= 0)
           {
            g_hinweis      = "keine eigene Position offen";
            g_hinweisFarbe = Farbe_Warnung;
           }
         else if(Rueckfrage(Frage_CloseAll, "Alle Leitern schliessen",
              StringConcatenate("ALLE ", IntegerToString(SlotsAktiv()),
              " Leiter(n) schliessen?\n\n",
              "Symbol:      ", g_sym, "\n",
              "Magic:       ", MagicBereichTxt(), "\n\n", liste, "\n",
              "Positionen:  ", IntegerToString(anzA), "\n",
              "Lots gesamt: ", DoubleToString(lotsA, 2), "\n",
              "Schwebend:   ", GeldTxt(flA), "\n\n",
              NurEigeneTxt(MagicBereichTxt()))))
           {
            //--- Jede Leiter der Reihe nach: erst ihre Auftraege raeumen,
            //--- dann ihre Positionen. SlotWechsel sichert den alten Stand.
            int merkX = g_slotAkt;
            int nx = 0;
            for(int sx = 0; sx < SlotsAktiv(); sx++)
              {
               SlotWechsel(sx);
               PivotAufraeumen("Kopfknopf X");
               LimitLoeschen("Kopfknopf X");
               Handel.SammleOffene();
               nx += Handel.SchliesseAlle("Kopfknopf X");
              }
            SlotWechsel(merkX);
            Handel.SammleOffene();
            g_hinweis      = StringConcatenate(IntegerToString(nx),
                             " Position(en) aus ", IntegerToString(SlotsAktiv()),
                             " Leiter(n) geschlossen");
            g_hinweisFarbe = Farbe_Warnung;
           }
        }
      else if(knopf == "K_MIN")
        {
         if(Rueckfrage(Frage_Minimieren, "Panel",
              (g_minimiert ? "Panel wieder aufklappen?" : "Panel einklappen?")))
           {
            g_minimiert = !g_minimiert;
            if(g_minimiert) Panel.RaeumeInhalt();
           }
        }
      else if(knopf == "K_EMA")
        {
         //--- Ring: Preset 1 - 2 - 3 - 4 - 5 - aus - 1 ...
         //--- JA = weiter, NEIN = zurueck, ABBRECHEN = nichts.
         int stAlt = (g_emaAn ? g_emaPreset : 0);
         int vor   = (stAlt >= 5 ? 0 : stAlt + 1);
         int zur   = (stAlt <= 0 ? 5 : stAlt - 1);
         int wahl  = vor;
         if(Frage_Kopf_EMA && !(IsTesting() || IsOptimization() || IsVisualMode()))
           {
            string frEma = StringConcatenate("EMA-Linien: ", EMA_PresetName(stAlt), "\n\n",
                           "JA         = weiter zu ", EMA_PresetName(vor), "\n",
                           "NEIN       = zurueck zu ", EMA_PresetName(zur), "\n",
                           "ABBRECHEN  = nichts aendern");
            int a = MessageBox(FrageAusrichten(frEma), "EMA-Preset", MB_YESNOCANCEL | MB_ICONQUESTION);
            if(a == IDYES)     wahl = vor;
            else if(a == IDNO) wahl = zur;
            else               wahl = -1;
           }
         if(wahl >= 0)
           {
            if(wahl == 0) g_emaAn = false;
            else { g_emaAn = true; g_emaPreset = wahl; }
            MA_RemoveAll();
            Indi.Zeichne(true);
            GrafikZeichnen();
            g_hinweis      = "EMA-Linien: " + EMA_PresetName(wahl);
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      else if(knopf == "K_VW")
        {
         if(Rueckfrage(Frage_Kopf_VW, "VWAP-Linie",
              (g_vwapAn ? "VWAP-Linie ausblenden?" : "VWAP-Linie einblenden?")))
           {
            g_vwapAn = !g_vwapAn;
            Indi.Zeichne(true);
            //--- Der VWAP ist eben NEU entstanden und laege ueber den EMAs.
            //--- Die EMAs neu anlegen, damit sie oben bleiben.
            if(g_vwapAn && EMA_UeberVWAP) MA_RemoveAll();
            GrafikZeichnen();
            g_hinweis = (g_vwapAn ? "VWAP-Linie an" : "VWAP-Linie aus");
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      else if(knopf == "K_SIG")
        {
         if(Rueckfrage(Frage_Kopf_SIG, "Signalpfeile",
              (g_SigOn ? "Signalpfeile ausblenden?"
                       : "Signalpfeile 5/8/13 einblenden?\n\nNur Anzeige - der EA handelt danach nichts.")))
           {
            g_SigOn = !g_SigOn;
            if(!g_SigOn) { Sig_RemoveAll(); RRL_RemoveAll(); }
            g_SigLastBar = 0;
            g_SigScanned = 0;
            GrafikZeichnen();
            g_hinweis      = (g_SigOn ? "Signalpfeile an" : "Signalpfeile aus");
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      else if(knopf == "K_LV")
        {
         if(Rueckfrage(Frage_Kopf_LV, "Kursmarken",
              (g_LvlOn ? "Kursmarken ausblenden?" : "Kursmarken Tag/Woche/Monat einblenden?")))
           {
            g_LvlOn = !g_LvlOn;
            if(!g_LvlOn) Lvl_RemoveAll();
            GrafikZeichnen();
            g_hinweis      = (g_LvlOn ? "Kursmarken an" : "Kursmarken aus");
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      else if(knopf == "K_RR")
        {
         if(Rueckfrage(Frage_Kopf_RR, "R-Level-Linien",
              (g_RRLOn ? "R-Level-Linien ausblenden?"
                       : "R-Level-Linien an den Signalpfeilen einblenden?\n\nSie haengen an den Pfeilen - ohne Signalpfeile gibt es keine.")))
           {
            g_RRLOn = !g_RRLOn;
            if(!g_RRLOn) RRL_RemoveAll();
            g_SigLastBar = 0;
            g_SigScanned = 0;
            GrafikZeichnen();
            g_hinweis      = (g_RRLOn ? "R-Level-Linien an" : "R-Level-Linien aus");
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      else if(knopf == "K_S")
        {
         if(Rueckfrage(Frage_Kopf_S, "Kursskala",
              (g_skalaFix ? "Kursskala wieder freigeben?"
                          : "Kursskala festhalten?\n\nDer Chart skaliert dann nicht mehr\nautomatisch mit dem Kurs mit.")))
           {
            g_skalaFix = !g_skalaFix;
            ChartSetInteger(0, CHART_SCALEFIX, (g_skalaFix ? 1 : 0));
            g_hinweis = (g_skalaFix ? "Kursskala festgehalten" : "Kursskala frei");
            g_hinweisFarbe = Farbe_Wert;
           }
        }
      Zustand.Speichere();
     }
   else if(knopf == "MODE")
     {
      //--- V.39: derselbe Ablauf wie beim Kopfknopf A.
      ModusUmschalten();
     }
   else if(knopf == "PAUSE")
     {
      string frage = (g_pause ? "Pause aufheben und weiterhandeln?"
                              : "Den EA wirklich anhalten?\n\nOffene Positionen bleiben unberuehrt.");
      if(Rueckfrage(Frage_Pause, (g_pause ? "Weiter" : "Pause"), frage))
        {
         if(g_pause)
           {
            g_pause      = false;
            g_pauseGrund = "";
            g_hinweis    = "Pause aufgehoben";
            g_hinweisFarbe = Farbe_Plus;
           }
         else
            Maschine.SetzePause("von Hand angehalten");
         Log.Schreib(g_hinweis);
         Zustand.Speichere();
        }
     }
   else if(knopf == "CLOSE")
     {
      //--- CLOSE nimmt NUR die angezeigte Leiter. Fuer alle zusammen ist
      //--- der Kopfknopf X da.
      Handel.SammleOffene();
      int    anzC  = 0;
      double lotsC = 0.0, flC = 0.0;
      string offC  = LeiterOffenTxt(g_slotAkt, anzC, lotsC, flC);
      if(anzC <= 0)
        {
         g_hinweis      = "keine eigene Position offen";
         g_hinweisFarbe = Farbe_Warnung;
        }
      else if(Rueckfrage(Frage_CloseLeiter, "Leiter schliessen",
           StringConcatenate(
           (SlotsAktiv() > 1
            ? StringConcatenate("Leiter ", IntegerToString(g_slotAnzeige + 1), " von ",
              IntegerToString(SlotsAktiv()), " schliessen?")
            : "Diese Leiter schliessen?"), "\n\n",
           "Symbol:      ", g_sym, "\n",
           "Magic:       ", IntegerToString(g_magicAkt), "\n",
           "Offen:       ", offC, "\n\n",
           "Positionen:  ", IntegerToString(anzC), "\n",
           "Lots:        ", DoubleToString(lotsC, 2), "\n",
           "Schwebend:   ", GeldTxt(flC), "\n\n",
           (SlotsAktiv() > 1
            ? "Die anderen Leitern bleiben offen. Fuer ALLE ist der\nKopfknopf X da.\n\n" : ""),
           NurEigeneTxt(IntegerToString(g_magicAkt)))))
        {
         PivotAufraeumen("Knopf CLOSE");
         LimitLoeschen("Knopf CLOSE");
         int n = Handel.SchliesseAlle("Knopf CLOSE");
         g_hinweis      = StringConcatenate(IntegerToString(n), " Position(en) geschlossen",
                          (SlotsAktiv() > 1 ? " (Leiter " + IntegerToString(g_slotAnzeige + 1) + ")" : ""));
         g_hinweisFarbe = Farbe_Warnung;
        }
     }
   else if(knopf == "TOLOG")
     {
      if(g_aktStufe == g_logischeStufe)
        {
         g_hinweis      = StringConcatenate("Stufe steht bereits auf ",
                          IntegerToString(g_logischeStufe));
         g_hinweisFarbe = Farbe_Wert;
        }
      else if(Rueckfrage(Frage_Logisch, "Stufe zuruecksetzen",
                StringConcatenate("Zurueck auf Stufe ", IntegerToString(g_logischeStufe), "?\n\n",
                InfoLeiter(),
                "Logisch waere:     Stufe ", IntegerToString(g_logischeStufe),
                "  (Risiko ", DoubleToString(Leiter.Betrag(g_logischeStufe), 2), ")\n\n",
                "Das Defizit bleibt offen - nur die Stufe wird umgestellt.")))
        {
         Log.Schreib(StringConcatenate("Stufe von Hand: ", IntegerToString(g_aktStufe),
                     " -> ", IntegerToString(g_logischeStufe), " (Knopf -> ",
                     IntegerToString(g_logischeStufe), ")"));
         g_vorherStufe  = g_aktStufe;
         g_vorherWie    = 2;
         g_aktStufe     = g_logischeStufe;
         g_hinweis      = StringConcatenate("zurueck auf die logische Stufe ",
                          IntegerToString(g_logischeStufe));
         g_hinweisFarbe = Farbe_Plus;
         Zustand.Speichere();
        }
     }
   else if(knopf == "RESET")
     {
      //--- Seit V.30 NUR die angezeigte Leiter. Statistik und Kontowerte
      //--- bleiben - dafuer gibt es RESET ALL.
      if(Rueckfrage(Frage_Reset, "Leiter zuruecksetzen",
           StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), " zuruecksetzen?\n\n",
           InfoLeiter(), "\n",
           "Stufe, Durchgang, Defizit und Zyklen DIESER Leiter\n",
           "werden auf Anfang gestellt. Statistik, Gesamt und Heute\n",
           "bleiben. Offene Positionen bleiben unberuehrt.\n\n",
           "Alles zuruecksetzen: Knopf RESET ALL.")))
        {
         int vorStufe = g_aktStufe;
         PivotAufraeumen("RESET");
         LimitLoeschen("RESET");
         LeiterAufAnfang();
         g_vorherStufe = vorStufe;
         g_vorherWie   = 3;
         Leiter.Baue();
         Zustand.Speichere();
         g_hinweis      = StringConcatenate("Leiter ", IntegerToString(g_slotAkt + 1), " zurueckgesetzt");
         g_hinweisFarbe = Farbe_Plus;
         Log.Schreib(StringConcatenate("RESET Leiter ", IntegerToString(g_slotAkt + 1),
                     " (vorher Stufe ", IntegerToString(vorStufe), ")"));
        }
     }
   else if(knopf == "RSTALL")
     {
      if(Rueckfrage(Frage_ResetAlle, "Alles zuruecksetzen",
           StringConcatenate("ALLE ", IntegerToString(SlotsAktiv()),
           " Leiter(n) UND die Statistik zuruecksetzen?\n\n",
           "Stufe, Durchgang, Defizit und Zyklen aller Leitern,\n",
           "dazu Gesamt, Heute, Trades, Trefferquote und Max-DD\n",
           "werden auf Anfang gestellt.\n",
           "Offene Positionen bleiben unberuehrt.")))
        {
         int merkR = g_slotAkt;
         for(int sr = 0; sr < SlotsAktiv(); sr++)
           {
            SlotWechsel(sr);
            PivotAufraeumen("RESET ALL");
            LimitLoeschen("RESET ALL");
            LeiterAufAnfang();
            Zustand.Loesche();
            Zustand.Speichere();
           }
         SlotWechsel(merkR);

         //--- Kontoweit.
         g_gesamtPL    = 0.0;
         g_tagPL       = 0.0;
         g_pause       = false;
         g_pauseGrund  = "";
         g_anzTrades   = 0; g_anzWins = 0; g_anzLoss = 0;
         g_summeGewinn = 0.0; g_summeVerlust = 0.0;
         g_maxDD       = 0.0; g_maxDDPct = 0.0;
         g_startBalance= AccountBalance();
         g_eaStart     = TimeCurrent();   // V.35: EA-Start beginnt mit RESET ALL neu
         g_peakEquity  = Stats.DDBasis();
         g_histAnz     = 0; g_histKopf = 0;
         g_tagDurchgaenge = 0;

         Leiter.Baue();
         //--- Die kontoweiten Werte stehen im Satz von Leiter 1.
         SlotWechsel(0);
         Zustand.Speichere();
         SlotWechsel(merkR);
         Zustand.Speichere();
         g_hinweis      = "alle Leitern und die Statistik zurueckgesetzt";
         g_hinweisFarbe = Farbe_Plus;
         Log.Schreib("RESET ALL ausgefuehrt");
        }
     }

   Panel.Baue();
   ChartRedraw();
  }
//+------------------------------------------------------------------+
