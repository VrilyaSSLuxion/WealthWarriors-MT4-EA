//+------------------------------------------------------------------+
//|                          -WealthWarriors-EA-V.29-13.09.2026-.mq4 |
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
#property copyright "-VrilyaSS-WealthWarriors-EA-V.29-"
#property version   "29.00"
#property description "-WealthWarriors-EA-V.29-13.09.2026-"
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
   EA_ABPRALLER = 3  // 3-Limit-Order am Pivot: BUYLIMIT am Tief, SELLLIMIT am Hoch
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

//==================================================================
//  EINGABEN
//==================================================================

extern string Note_00 = "===== 01. ALLGEMEIN =====";                  // .
extern int    Magic              = 232351;     // [ALLGEMEIN] Magic Number - nur eigene Trades werden angefasst. 23=W 23=W 5=E 1=A
extern string OrderKommentar     = "WW";       // [ALLGEMEIN] Vorsatz des Order-Kommentars. MT4 laesst nur 31 Zeichen zu, laengeres wird abgeschnitten
extern bool   Kommentar_Version  = true;      // [ALLGEMEIN] Versionsnummer anhaengen? Aus "WW" wird "WW18"
extern bool   Kommentar_Stufe    = true;      // [ALLGEMEIN] Stufe anhaengen? ergibt "-S5"
extern bool   Kommentar_Durchgang= true;      // [ALLGEMEIN] Durchgang anhaengen? ergibt "-D3"
extern bool   Kommentar_Magic    = false;     // [ALLGEMEIN] Magic Number anhaengen? ergibt "-M232351". Steht ohnehin in der Spalte daneben
extern int    Slippage           = 30;         // [ALLGEMEIN] erlaubte Abweichung in Points
extern int    MaxRetries         = 3;          // [ALLGEMEIN] Wiederholungen bei Broker-Fehlern
extern int    RetryWaitMs        = 300;        // [ALLGEMEIN] Wartezeit zwischen zwei Versuchen (ms)

extern string Note_01 = "===== 02. HANDELSMODUS =====";               // .
extern ENUM_TRADE_MODE HandelsModus = TM_MANUELL;   // [MODUS] 1 = MANUELL (Knoepfe frei) | 2 = AUTOMATIK
extern ENUM_AUTO_MODE  AutoModus    = AM_AUSGLEICH; // [MODUS] Wie die Stufe weiterwandert
extern ENUM_STUFEN_FOLGE StufenFolge = SF_DEFIZIT;  // [MODUS] Wie es weitergeht, wenn du die Stufe von Hand verstellt hast
extern int    Max_Stufensprung = 1;          // [MODUS] Sicherheitsnetz: ein groesserer Sprung wird IMMER abgefragt - auch bei Rueckfrage-Modus 1 (nie fragen). Bei Modus 2 ohne Wirkung, dort wird ohnehin jede Abweichung abgefragt. Zugleich der Deckel fuer Stufen-Folge 5

extern string Note_01a = "===== 02a. SLOTS - MEHRERE LEITERN =====";   // .
extern int  Slots_Anzahl       = 1;      // [SLOTS] Wieviele Leitern gleichzeitig laufen duerfen (1 bis 10). Jede bekommt eine eigene Magic: Slot 1 = Magic, Slot 2 = Magic+1 und so weiter
extern bool Slots_KapitalTeilen = true;  // [SLOTS] Das Kapital auf die Slots aufteilen? true = bei 3 Slots je ein Drittel, das GESAMTRISIKO bleibt gleich. false = jeder Slot bekommt die volle Leiter, das Risiko vervielfacht sich
extern ENUM_SLOT_RICHTUNG Slot1_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 1
extern ENUM_SLOT_RICHTUNG Slot2_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 2
extern ENUM_SLOT_RICHTUNG Slot3_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 3
extern ENUM_SLOT_RICHTUNG Slot4_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 4
extern ENUM_SLOT_RICHTUNG Slot5_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 5
extern ENUM_SLOT_RICHTUNG Slot6_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 6
extern ENUM_SLOT_RICHTUNG Slot7_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 7
extern ENUM_SLOT_RICHTUNG Slot8_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 8
extern ENUM_SLOT_RICHTUNG Slot9_Richtung = SR_BEIDE;  // [SLOTS] Richtung von Slot 9
extern ENUM_SLOT_RICHTUNG Slot10_Richtung= SR_BEIDE;  // [SLOTS] Richtung von Slot 10

extern string Note_01b = "===== 02b. AUTOMATIK-EINSTIEG =====";        // .
extern ENUM_RICHTUNG Auto_Richtung    = RI_LONG; // [AUTOMATIK] Richtung der Einstiege. Wirkt NUR bei Handelsmodus 2 (AUTOMATIK)
extern int           Auto_WarteKerzen = 1;       // [AUTOMATIK] Abstand zum vorigen Trade in KERZEN. 0 = sofort wieder rein | 1 = erst bei der naechsten Kerzenoeffnung | 3 = nach drei Kerzen
extern ENUM_ATR_TF   Auto_Kerzen_TF   = ATF_CHART; // [AUTOMATIK] Zeiteinheit dieser Kerzen. 0 = wie der Chart
extern int           Auto_WechselNach = 2;       // [AUTOMATIK] NUR Richtung 5: nach so vielen Verlusten IN FOLGE wird die Seite gewechselt
extern int           Auto_CrossMaxKerzen = 3;   // [AUTOMATIK] NUR Richtung 10: die Kreuzung darf hoechstens so viele Kerzen her sein. 0 = Alter egal
extern int           Auto_PivotKerzen = 20;     // [AUTOMATIK] NUR Richtung 11: ueber so viele Kerzen werden Pivot-Hoch und -Tief gesucht

extern string Note_01c = "===== 02c. EINSTIEG UEBER STOP-ORDERS =====";  // .
extern ENUM_ENTRY_ART   Einstieg_Art    = EA_MARKT;  // [PIVOT] 1 = Marktorder | 2 = AUSBRUCH mit Stop-Orders | 3 = ABPRALLER mit Limit-Orders. Gilt fuer Knoepfe UND Automatik
extern ENUM_PIVOT_SEITE Pivot_Seite     = PS_BEIDE;  // [PIVOT] NUR Automatik: welche Seiten belegt werden. Bei den Knoepfen bestimmt der Knopf die Seite
extern int              Pivot_Kerzen    = 20;        // [PIVOT] Ueber so viele abgeschlossene Kerzen werden Hoch und Tief gesucht
extern ENUM_ATR_TF      Pivot_TF        = ATF_CHART; // [PIVOT] Zeiteinheit dieser Kerzen. 0 = wie der Chart
extern ENUM_PIVOT_LAGE  Pivot_Lage      = PL_HINTER;  // [PIVOT] Wo der Auftrag liegt. 1 = genau | 2 = hinter dem Pivot (Hoch: darueber, Tief: darunter) | 3 = vor dem Pivot
extern double           Pivot_Abstand   = 2.0;       // [PIVOT] Abstand in Pips. Wirkt nur bei Lage 2 und 3, bei Lage 1 wird er nicht beachtet
extern ENUM_PIVOT_AUSL  Pivot_Ausloesung = PA_SCHLUSS; // [PIVOT] 1 = der Auftrag liegt am Pivot und loest beim BERUEHREN aus | 2 = erst wenn eine Kerze jenseits GESCHLOSSEN hat, dann Einstieg zur naechsten Kerze
extern int              Pivot_Durchbrueche = 1;      // [PIVOT] Wieviele Durchbrueche noetig sind. 1 = der erste zaehlt | 2 = erst nach einem Fehlausbruch
extern double           Pivot_DB_MinProzent = 0.0;   // [PIVOT] AB WERK AUS. So viel Prozent der Kerze muessten JENSEITS des Pivots liegen, damit der Durchbruch zaehlt. 0 = aus, es genuegt der Schlusskurs | 100 = die ganze Kerze
extern double           Pivot_DB_MinPips   = 0.0;    // [PIVOT] Zusaetzlich ein Mindestabstand jenseits des Pivots, in Pips. 0 = aus. Faengt winzige Kerzen ab, die prozentual trotzdem durchkommen
extern ENUM_DB_MESSUNG  Pivot_DB_Messung = DB_SCHLUSS; // [PIVOT] Woran ein Durchbruch bzw. Anlauf gemessen wird
extern int              Pivot_GueltigKerzen = 10;    // [PIVOT] Auftrag verfaellt nach so vielen Kerzen ohne Ausloesung. 0 = unbegrenzt
extern bool             Pivot_Nachziehen = true;     // [PIVOT] Auftrag an ein neues Pivot nachziehen, solange er nicht ausgeloest hat?
extern bool             Pivot_LoeschenBeimEnde = true; // [PIVOT] Schwebende Auftraege loeschen, wenn der EA vom Chart genommen wird? Bei Zeiteinheiten-Wechsel bleiben sie stehen
extern bool             Pivot_Linien    = true;      // [PIVOT] Pivot-Hoch und -Tief als Linien im Chart zeichnen?
extern color            Pivot_FarbeHoch = clrLimeGreen; // [PIVOT] Farbe der Linie am Pivot-Hoch
extern color            Pivot_FarbeTief = clrTomato;    // [PIVOT] Farbe der Linie am Pivot-Tief

extern string Note_02 = "===== 03. RISIKO-LEITER =====";              // .
extern ENUM_LADDER_SRC LeiterQuelle = LAD_KAPITAL; // [LEITER] 1 = aus dem Kapital rechnen (wie der Manager) | 2 = aus dem Startbetrag | 3 = jede Stufe von Hand
extern double  Kapital           = 1000.0;     // [LEITER] INITIAL CAPITAL - Gesamtbetrag, den die Leiter riskieren darf. Die Summe ALLER Stufen ergibt genau diesen Wert. Aenderung hier rechnet alle Stufen neu
extern int     StufenAnzahl      = 10;         // [LEITER] TOTAL TRADES - Anzahl der Stufen (2 bis 20). Zugleich MAX LOSS LIMIT: so viele Verluste in Folge loeschen das Kapital
extern ENUM_RR ChanceRisiko      = RR_2_0;     // [LEITER] PAYOUT % - Chance-Risiko-Verhaeltnis. 1:2 entspricht 200% Payout. Setzt Progressionsfaktor UND Take-Profit
extern int     Gewinn_Trades     = 1;          // [LEITER] WIN TRADES - wieviele Treffer eine Session braucht. Multipliziert Win Profit und Min. W/R im ZIEL-Block. Aendert die Leiter selbst NICHT
extern double  Startbetrag       = 8.82;       // [LEITER] NUR Quelle 2: Betrag der Stufe 1. Bei Quelle 1 rechnet der EA ihn selbst aus
extern int     Leiter_Dezimalen  = 2;          // [LEITER] Nachkommastellen der Stufenbetraege (2 = glatte Cent-Betraege)
extern double  Leiter_MaxDriftPct= 5.0;        // [LEITER] Erlaubte Abweichung der gerundeten Leiter von der exakten Rechnung in %. Darueber warnt der EA
extern double  Mindest_Stufe1    = 1.0;        // [LEITER] Kleinster sinnvoller Einsatz auf Stufe 1. Daraus ergibt sich das MINDESTKAPITAL (im Manager die Zahl hinter Initial Capital, z.B. "387.24 min."). 0 = Pruefung aus

extern string Note_02b = "===== 03b. TAGESZIEL (DAILY GOALS) =====";     // .
extern ENUM_UNIT Tagesziel_Art  = UNIT_PROZENT; // [TAGESZIEL] DAILY GOAL FORMAT - Prozent vom Kapital oder fester Betrag
extern double    Tagesziel_Wert = 2.0;          // [TAGESZIEL] PROFIT TARGET - Tagesziel. Daraus rechnet der EA SESSIONS REQUIRED, ACCOUNT GAIN und CAPITAL FINAL

extern string Note_03 = "===== 04. STUFEN EINZELN (0 = automatisch) ====="; // .
extern double Stufe01_Betrag = 0;              // [STUFE 01] eigener Betrag statt der Rechnung
extern double Stufe02_Betrag = 0;              // [STUFE 02] eigener Betrag statt der Rechnung
extern double Stufe03_Betrag = 0;              // [STUFE 03] eigener Betrag statt der Rechnung
extern double Stufe04_Betrag = 0;              // [STUFE 04] eigener Betrag statt der Rechnung
extern double Stufe05_Betrag = 0;              // [STUFE 05] eigener Betrag statt der Rechnung
extern double Stufe06_Betrag = 0;              // [STUFE 06] eigener Betrag statt der Rechnung
extern double Stufe07_Betrag = 0;              // [STUFE 07] eigener Betrag statt der Rechnung
extern double Stufe08_Betrag = 0;              // [STUFE 08] eigener Betrag statt der Rechnung
extern double Stufe09_Betrag = 0;              // [STUFE 09] eigener Betrag statt der Rechnung
extern double Stufe10_Betrag = 0;              // [STUFE 10] eigener Betrag statt der Rechnung
extern double Stufe11_Betrag = 0;              // [STUFE 11] eigener Betrag statt der Rechnung
extern double Stufe12_Betrag = 0;              // [STUFE 12] eigener Betrag statt der Rechnung
extern double Stufe13_Betrag = 0;              // [STUFE 13] eigener Betrag statt der Rechnung
extern double Stufe14_Betrag = 0;              // [STUFE 14] eigener Betrag statt der Rechnung
extern double Stufe15_Betrag = 0;              // [STUFE 15] eigener Betrag statt der Rechnung
extern double Stufe16_Betrag = 0;              // [STUFE 16] eigener Betrag statt der Rechnung
extern double Stufe17_Betrag = 0;              // [STUFE 17] eigener Betrag statt der Rechnung
extern double Stufe18_Betrag = 0;              // [STUFE 18] eigener Betrag statt der Rechnung
extern double Stufe19_Betrag = 0;              // [STUFE 19] eigener Betrag statt der Rechnung
extern double Stufe20_Betrag = 0;              // [STUFE 20] eigener Betrag statt der Rechnung

extern string Note_04 = "===== 05. PROFIT-WAECHTER =====";            // .
extern ENUM_TP_MODE TPModus        = TPM_TEIL_DECK; // [WAECHTER] Wie der Verlust zurueckgeholt wird
extern ENUM_PUFFER  PufferArt      = PUF_ZIEL;      // [WAECHTER] Woraus der Puffer entsteht. OHNE Puffer endet jeder Durchgang bei genau null!
extern double       PufferWert     = 10.0;          // [WAECHTER] Wert zu Art 1 und 2 (bei Art 3 ohne Wirkung)
extern double       TeilMaxProzent = 50.0;          // [WAECHTER] NUR Modus 3: hoechstens so viel % der Position schliessen
extern ENUM_UNIT    GesamtZielArt  = UNIT_GELD;     // [WAECHTER] NUR Modus 5: Einheit des Gesamtziels
extern double       GesamtZielWert = 100.0;         // [WAECHTER] NUR Modus 5: bei diesem Profit wird alles geschlossen
extern bool Waechter_ZyklusEndeBeiZiel   = true;    // [WAECHTER] Gilt der Durchgang als BEENDET, sobald das Ziel erreicht ist - auch wenn nur ein TEIL geschlossen wurde? Der Rest laeuft als Freilaeufer weiter
extern bool Freilaeufer_ZaehltInsDefizit = false;   // [WAECHTER] Soll das Ergebnis eines Freilaeufers in das Defizit des NEUEN Durchgangs einfliessen? false = zaehlt nur in Gesamt und Statistik
extern ENUM_RESTKLEIN Teil_RestZuKlein = RK_TEIL;   // [WAECHTER] Modus 2 und 3: was tun, wenn nach dem Teil-Schluss weniger als ein Mindest-Lot uebrig bliebe?
extern int  Freilaeufer_MaxOffen         = 3;       // [WAECHTER] Hoechstens so viele Freilaeufer gleichzeitig. Jeder Durchgang kann einen hinterlassen - ohne Grenze summiert sich das Risiko. 0 = unbegrenzt
extern bool Freilaeufer_AeltestenSchliessen = true; // [WAECHTER] Ist die Grenze erreicht: den AELTESTEN Freilaeufer schliessen? false = es wird keiner mehr angelegt, der Rest bleibt Teil der Leiter

extern string Note_05 = "===== 06. ZYKLUS-ENDE =====";                // .
extern ENUM_CYCLE_END ZyklusEnde     = CE_NEUE_RUNDE; // [ZYKLUS] Was nach einem Durchgang passiert
extern int            MaxDurchgaenge = 3;             // [ZYKLUS] NUR Aktion 3: Stopp nach so vielen Durchgaengen
extern ENUM_UNIT      StopGesamtArt  = UNIT_GELD;     // [ZYKLUS] NUR Aktion 4: Einheit
extern double         StopGesamtWert = 500.0;         // [ZYKLUS] NUR Aktion 4: Stopp bei Gesamtprofit groesser gleich X
extern ENUM_UNIT      StopTagArt     = UNIT_GELD;     // [ZYKLUS] NUR Aktion 5: Einheit
extern double         StopTagWert    = 100.0;         // [ZYKLUS] NUR Aktion 5: Stopp bei Tagesprofit groesser gleich X

extern string Note_06 = "===== 07. SCHUTZ =====";                     // .
extern bool      Schutz_KapitalStop_An   = true;        // [SCHUTZ] Bei Rueckgang alles schliessen und pausieren?
extern ENUM_STOP_BASIS Schutz_KapitalStop_Basis = SB_KAPITAL; // [SCHUTZ] Worauf sich der Stop bezieht: 1 = Initial Capital der Leiter (wie im Manager) | 2 = Kontostand beim Start
extern double    Schutz_KapitalStop_Pct  = 20.0;        // [SCHUTZ] Erlaubter Rueckgang in % (Manager: 20)
extern bool      Schutz_TagesVerlust_An  = true;        // [SCHUTZ] Tagesverlust-Grenze aktiv?
extern ENUM_UNIT Schutz_TagesVerlust_Art = UNIT_PROZENT;// [SCHUTZ] Einheit der Tagesverlust-Grenze
extern double    Schutz_TagesVerlust_Wert= 10.0;        // [SCHUTZ] Grenze des Tagesverlusts
extern bool      Schutz_Notbremse_An     = false;       // [SCHUTZ] Nach N Verlusten in Folge zurueck auf Stufe 1?
extern int       Schutz_Notbremse_N      = 5;           // [SCHUTZ] Anzahl der Verluste in Folge

extern string Note_06b = "===== 07b. SPREAD-FILTER =====";           // .
extern ENUM_SPREAD_PRESET Spread_Preset = SPP_AUTO; // [SPREAD] Welcher Satz gilt? 1 = automatisch nach Symbolnamen
extern double        Spread_Eigen         = 30;        // [SPREAD] Preset 2: eigener Hoechstwert
extern ENUM_SPREAD_UNIT Spread_Eigen_Einheit = SPU_PIPS;   // [SPREAD] Einheit dazu
extern double        Spread_BTC           = 1618;      // [SPREAD] Preset 3: Bitcoin
extern ENUM_SPREAD_UNIT Spread_BTC_Einheit   = SPU_POINTS; // [SPREAD] Einheit dazu
extern double        Spread_GBP           = 50;        // [SPREAD] Preset 4: GBPUSD
extern ENUM_SPREAD_UNIT Spread_GBP_Einheit   = SPU_PIPS;   // [SPREAD] Einheit dazu
extern double        Spread_GOLD          = 33;        // [SPREAD] Preset 5: Gold
extern ENUM_SPREAD_UNIT Spread_GOLD_Einheit  = SPU_PIPS;   // [SPREAD] Einheit dazu

extern string Note_06c = "===== 07c. WARTESCHLANGE =====";            // .
extern bool Warte_Spread_An  = true;   // [WARTEN] Order vormerken, wenn NUR der Spread im Weg ist, und eroeffnen sobald er faellt? Sonst wird der Knopfdruck verworfen
extern int  Warte_Spread_Sek = 120;    // [WARTEN] Laengstens so lange warten, in Sekunden. 0 = ohne Grenze. Danach wird die Vormerkung verworfen

extern string Note_07 = "===== 08. ATR =====";                        // .
extern bool        ATR_An      = true;    // [ATR] ATR verwenden? Basis fuer SL, TP und alle Stufen
extern ENUM_ATR_TF ATR_Zeit    = ATF_M5;  // [ATR] Zeiteinheit des ATR - darf vom Chart abweichen
extern int         ATR_Periode = 14;      // [ATR] Periode (Standard 14)
extern int         ATR_Schicht = 1;       // [ATR] 0 = laufende Kerze | 1 = letzte geschlossene (empfohlen)

extern string Note_08 = "===== 09. STOP-LOSS / TAKE-PROFIT =====";    // .
extern ENUM_SL_SRC SL_Quelle       = SLS_ATR; // [SL] Woran der Stop haengt
extern double      SL_Mult         = 1.0;     // [SL] SL-Faktor auf den ATR-Grundwert (1.0 = 1 R). Wirkt nur bei Quelle 1
extern double      SL_Pips         = 200;     // [SL] feste Pips (nur Quelle 2)
extern int         SL_Swing_Kerzen = 10;      // [SL] Quelle 4 und 7: ueber so viele Kerzen wird das Swing-Tief bzw. -Hoch gesucht
extern double      SL_Puffer_Pips  = 2.0;     // [SL] Zusatzabstand hinter Swing, Einstiegs- oder Fremdkerze in Pips
extern ENUM_ATR_TF SL_TF_Kerze     = ATF_M15; // [SL] Quelle 6: Zeiteinheit der Kerze (z.B. M15-Kerze bei M1-Einstieg)
extern int         SL_TF_Kerze_Idx = 1;       // [SL] Quelle 6: 0 = laufende Kerze | 1 = letzte geschlossene
extern bool        TP_An           = true;    // [TP] Take-Profit setzen?
extern ENUM_TP_SRC TP_Quelle       = TPS_RR;  // [TP] Woraus der TP kommt. 1 = aus dem R:R der Leiter, dann stimmt das echte R:R immer
extern double      TP_Mult         = 2.0;     // [TP] TP-Faktor. Bei Quelle 2 auf die SL-Strecke, bei Quelle 3 auf den ATR-Grundwert
extern bool        Warnung_RR_Abweichung = true; // [TP] Melden, wenn das ECHTE Chance-Risiko-Verhaeltnis vom R:R der Leiter abweicht?

extern string Note_09 = "===== 10. KERZEN-SL =====";                  // .
extern ENUM_ATR_TF Kerze_Zeit   = ATF_M5;    // [KERZEN-SL] Zeiteinheit der Kerzen
extern int         Kerze_Anzahl = 1;         // [KERZEN-SL] 1 = naechste Gegenkerze | 2 = die davor
extern ENUM_ANCHOR Kerze_Anker  = ANC_DOCHT; // [KERZEN-SL] Ankerpunkt
extern double      Kerze_Puffer = 0;         // [KERZEN-SL] zusaetzlicher Abstand in Pips

extern string Note_10 = "===== 11. LOT =====";                        // .
extern ENUM_MINLOT MinLotRegel  = ML_WARN;  // [LOT] Verhalten bei Lot unter dem Broker-Minimum
extern double      MaxLotGrenze = 0;        // [LOT] eigene Obergrenze (0 = nur die des Brokers)

extern string Note_11 = "===== 12. OVERSHOOT-SCHUTZ =====";           // .
extern bool   Overshoot_An       = true;  // [OVERSHOOT] Notbremse, wenn der Kurs den SL ueberspringt
extern double Overshoot_ATR_Mult = 1.5;   // [OVERSHOOT] Vielfaches von 1 R, ab dem zwangsgeschlossen wird

extern string Note_12 = "===== 13. DASHBOARD =====";                  // .
extern bool   Dashboard_An        = true;        // [DASHBOARD] anzeigen?
extern int    Dashboard_X         = 20;          // [DASHBOARD] Abstand vom linken Rand
extern int    Dashboard_Y         = 20;          // [DASHBOARD] Abstand vom oberen Rand
extern int    Dashboard_Breite    = 470;         // [DASHBOARD] Breite
extern int    Dashboard_Hoehe     = 730;         // [DASHBOARD] Hoehe
extern int    Dashboard_Zeile     = 13;          // [DASHBOARD] Zeilenhoehe. Der Manager V.241 nutzt 14 (Dashboard_RowHeight)
extern color  Dashboard_BG        = C'10,10,10'; // [DASHBOARD] Hintergrund
extern color  Dashboard_Rahmen    = clrGold;     // [DASHBOARD] Rahmen
extern string Dashboard_Schrift   = "Consolas";  // [DASHBOARD] Schriftart
extern int    Dashboard_Groesse   = 8;           // [DASHBOARD] Schriftgroesse
extern bool   Dashboard_AutoHoehe = true;        // [DASHBOARD] Hoehe aus der Zahl der Zeilen rechnen? false = Dashboard_Hoehe gilt
extern int    Dashboard_WertX     = 105;         // [DASHBOARD] Abstand Beschriftung -> Wert in Spalte 1
extern int    Dashboard_Spalte2X  = 240;         // [DASHBOARD] Beginn der zweiten Spalte
extern int    Dashboard_Wert2X    = 345;         // [DASHBOARD] Abstand Beschriftung -> Wert in Spalte 2
extern int    Dashboard_KnopfH    = 18;          // [DASHBOARD] Hoehe der Knoepfe
extern int    Dashboard_KnopfLuecke = 4;         // [DASHBOARD] Luecke zwischen zwei Knoepfen - gilt WAAGERECHT UND SENKRECHT gleichermassen
extern int    Dashboard_KnopfSpalten= 5;         // [DASHBOARD] Wieviele Stufen-Knoepfe in einer Reihe stehen
extern int    Dashboard_Rand      = 7;           // [DASHBOARD] Innenrand links und rechts. Bestimmt zugleich die Knopfbreite, damit die Reihe MITTIG sitzt
extern int    Dashboard_BlockAbstand = 3;        // [DASHBOARD] Luft ueber UND unter dem Knopfblock, in Pixeln. Beide Seiten gleich - ungefaehr soviel wie zwischen zwei Knoepfen
extern int    Dashboard_FaktorDez = 4;           // [DASHBOARD] Nachkommastellen des Progressionsfaktors. Nullen am Ende fallen weg: 1.5000 wird zu 1.5
extern bool   Dashboard_ImmerVorn = true;        // [DASHBOARD] Panel vorn halten?
extern int    Dashboard_VornSek   = 3;           // [DASHBOARD] Pruefabstand dafuer (Sekunden)

extern string Note_12c = "===== 13c. BESCHRIFTUNGEN =====";            // .
extern string Text_Restoffen = "-Freilaeufer:"; // [TEXT] Beschriftung der Zeile mit den Positionen ausserhalb der Leiter. Alternativ z.B. "-Restoffen:"
extern string Text_Plan      = "-Plan:";       // [TEXT] Was die Stufe bringen bzw. kosten SOLLTE. Hiess bis V.15 "-Soll:"
extern string Text_Ergebnis  = "|-Ergebnis:";  // [TEXT] Was wirklich herauskam, inklusive Spread, Slippage, Kommission und Swap. Hiess bis V.15 "-Ist:"
extern string Text_Abweichung= "-Abweichung:"; // [TEXT] Ergebnis minus Plan. Plus heisst besser als geplant
extern string Text_ModTrenner = "-";            // [TEXT] Zeichen zwischen Modusnummer und Modusname. "-" ergibt 1-MANUELL, " - " ergibt 1 - MANUELL

extern string Note_12b = "===== 13b. EINHEITEN IM DASHBOARD =====";    // .
extern bool   Zeige_Einheit    = true;   // [EINHEIT] Nachsatz hinter Betraegen und Prozentwerten anzeigen?
extern string Einheit_Geld     = "-$";   // [EINHEIT] Nachsatz hinter Geldbetraegen, z.B. -$ oder -EUR. Leer = Kontowaehrung des Kontos
extern string Einheit_Prozent  = "-%";   // [EINHEIT] Nachsatz hinter Prozentwerten
extern string Einheit_Pips     = "-P";   // [EINHEIT] Nachsatz hinter Pip-Werten
extern bool   Zeige_Vorzeichen = true;   // [EINHEIT] Bei ERGEBNISWERTEN ein "+" vor positive Zahlen setzen? Bestaende wie Balance, Equity oder Initial Capital bleiben immer ohne Vorzeichen

extern string Note_12d = "===== 13d. KOPFLEISTE (Knoepfe oben rechts) ====="; // .
extern bool Kopf_Zeigen      = true;   // [KOPF] Knopfleiste oben rechts im Panel anzeigen?
extern int  Kopf_KnopfB      = 33;     // [KOPF] Breite eines Kopf-Knopfes. UNGERADE Werte zentrieren die Beschriftung sauber - MT4 rundet beim Zentrieren ab
extern string Kopf_Text_Min  = "[-]";  // [KOPF] Beschriftung des Einklapp-Knopfes
extern string Kopf_Text_Max  = "[+]";  // [KOPF] Beschriftung im eingeklappten Zustand
extern int  Kopf_KnopfH      = 15;     // [KOPF] Hoehe eines Kopf-Knopfes
extern int  Kopf_RandOben    = 5;      // [KOPF] Abstand der Knoepfe zur oberen Panelkante. Im eingeklappten Zustand sitzen sie damit mittig
extern bool Kopf_Zeige_ON    = true;   // [KOPF] Knopf ON  - Handel scharf/aus
extern bool Kopf_Zeige_X     = true;   // [KOPF] Knopf X   - alles schliessen
extern bool Kopf_Zeige_MIN   = true;   // [KOPF] Knopf [-] - Panel einklappen
extern bool Kopf_Zeige_EMA   = true;   // [KOPF] Knopf EMA - gleitenden Durchschnitt zeichnen
extern bool Kopf_Zeige_S     = true;   // [KOPF] Knopf S   - Kursskala festhalten
extern bool Kopf_Zeige_VW    = true;   // [KOPF] Knopf VW  - VWAP zeichnen

extern string Note_12e = "===== 13e. EMA-LINIE =====";               // .
extern bool   EMA_An        = true;         // [EMA] beim Start eingeschaltet?
extern int    EMA_Periode   = 8;            // [EMA] Periode (Vorbild EMA8-VWAP-Cross-Pro V.25: 8)
extern ENUM_MA_METHOD EMA_Methode = MODE_EMA;      // [EMA] Rechenart
extern ENUM_APPLIED_PRICE EMA_Preis = PRICE_CLOSE; // [EMA] Kursquelle
extern ENUM_ATR_TF EMA_Zeit = ATF_CHART;    // [EMA] Zeiteinheit (0 = wie der Chart)
extern color  EMA_Farbe     = clrWhite;     // [EMA] Farbe, wenn die Faerbung nach Trend aus ist
extern int    EMA_Breite    = 2;            // [EMA] Linienstaerke
extern bool   EMA_TrendFarbe= false;        // [EMA] Farbe nach Trend wechseln? Standard aus - die Linie bleibt weiss
extern color  EMA_FarbeAuf  = clrLimeGreen; // [EMA] Farbe bei steigender Linie
extern color  EMA_FarbeAb   = clrTomato;    // [EMA] Farbe bei fallender Linie

extern string Note_12f = "===== 13f. VWAP-LINIE =====";              // .
extern bool   VWAP_An       = true;             // [VWAP] beim Start eingeschaltet?
extern ENUM_VWAP_RESET VWAP_Reset = VWR_TAG;    // [VWAP] Wann der VWAP neu ansetzt
extern ENUM_VWAP_PREIS VWAP_Preis = VWP_TYPISCH;// [VWAP] Welcher Kurs eingeht
extern int    VWAP_StartStunde = 0;             // [VWAP] Nur Neustart 4: Stunde (Brokerzeit)
extern int    VWAP_RollBars = 1000;             // [VWAP] Nur Neustart 5: wieviele Kerzen rollend
extern color  VWAP_Farbe    = clrDodgerBlue;    // [VWAP] Farbe
extern int    VWAP_Breite   = 2;                // [VWAP] Linienstaerke

extern string Note_12g = "===== 13g. LINIEN ZEICHNEN =====";         // .
extern int    Linien_Kerzen = 300;   // [LINIEN] ueber so viele Kerzen werden EMA und VWAP gezeichnet. Jede Kerze kostet ein Chart-Objekt je Linie
extern bool   EMA_UeberVWAP = true;  // [LINIEN] EMA ueber dem VWAP zeichnen? (Vorbild V.25: ja)

extern string Note_12h = "===== 13h. KNOEPFE EINZELN (0 = gemeinsame Breite/Hoehe, clrNONE = gemeinsame Farbe) ====="; // .
extern int   KB_ON_B    = 0;        // [KNOPF ON] Breite. 0 = Kopf_KnopfB (Handel scharf/aus)
extern int   KB_ON_H    = 0;        // [KNOPF ON] Hoehe. 0 = Kopf_KnopfH
extern color KB_ON_An   = clrNONE;  // [KNOPF ON] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_ON_Aus  = clrNONE;  // [KNOPF ON] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_ON_Txt  = clrNONE;  // [KNOPF ON] Schriftfarbe. clrNONE = weiss
extern color KB_ON_Rah  = clrNONE;  // [KNOPF ON] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_EMA_B    = 0;        // [KNOPF EMA] Breite. 0 = Kopf_KnopfB (EMA-Linie)
extern int   KB_EMA_H    = 0;        // [KNOPF EMA] Hoehe. 0 = Kopf_KnopfH
extern color KB_EMA_An   = clrNONE;  // [KNOPF EMA] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_EMA_Aus  = clrNONE;  // [KNOPF EMA] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_EMA_Txt  = clrNONE;  // [KNOPF EMA] Schriftfarbe. clrNONE = weiss
extern color KB_EMA_Rah  = clrNONE;  // [KNOPF EMA] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_VW_B    = 0;        // [KNOPF VW] Breite. 0 = Kopf_KnopfB (VWAP-Linie)
extern int   KB_VW_H    = 0;        // [KNOPF VW] Hoehe. 0 = Kopf_KnopfH
extern color KB_VW_An   = clrNONE;  // [KNOPF VW] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_VW_Aus  = clrNONE;  // [KNOPF VW] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_VW_Txt  = clrNONE;  // [KNOPF VW] Schriftfarbe. clrNONE = weiss
extern color KB_VW_Rah  = clrNONE;  // [KNOPF VW] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_X_B    = 0;        // [KNOPF X] Breite. 0 = Kopf_KnopfB (alles schliessen)
extern int   KB_X_H    = 0;        // [KNOPF X] Hoehe. 0 = Kopf_KnopfH
extern color KB_X_An   = clrNONE;  // [KNOPF X] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_X_Aus  = clrNONE;  // [KNOPF X] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_X_Txt  = clrNONE;  // [KNOPF X] Schriftfarbe. clrNONE = weiss
extern color KB_X_Rah  = clrNONE;  // [KNOPF X] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_S_B    = 0;        // [KNOPF S] Breite. 0 = Kopf_KnopfB (Kursskala festhalten)
extern int   KB_S_H    = 0;        // [KNOPF S] Hoehe. 0 = Kopf_KnopfH
extern color KB_S_An   = clrNONE;  // [KNOPF S] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_S_Aus  = clrNONE;  // [KNOPF S] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_S_Txt  = clrNONE;  // [KNOPF S] Schriftfarbe. clrNONE = weiss
extern color KB_S_Rah  = clrNONE;  // [KNOPF S] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KB_MIN_B    = 0;        // [KNOPF MIN] Breite. 0 = Kopf_KnopfB (Panel einklappen)
extern int   KB_MIN_H    = 0;        // [KNOPF MIN] Hoehe. 0 = Kopf_KnopfH
extern color KB_MIN_An   = clrNONE;  // [KNOPF MIN] Farbe eingeschaltet. clrNONE = Farbe_KopfKnopfAn
extern color KB_MIN_Aus  = clrNONE;  // [KNOPF MIN] Farbe ausgeschaltet. clrNONE = Farbe_KopfKnopfAus
extern color KB_MIN_Txt  = clrNONE;  // [KNOPF MIN] Schriftfarbe. clrNONE = weiss
extern color KB_MIN_Rah  = clrNONE;  // [KNOPF MIN] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_BUY_B  = 0;        // [KNOPF BUY] Breite. 0 = gemeinsame Breite (Kaufen)
extern int   KA_BUY_H  = 0;        // [KNOPF BUY] Hoehe. 0 = Dashboard_KnopfH
extern color KA_BUY_F  = clrNONE;  // [KNOPF BUY] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_BUY_T  = clrNONE;  // [KNOPF BUY] Schriftfarbe. clrNONE = die bisherige
extern color KA_BUY_R  = clrNONE;  // [KNOPF BUY] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_SELL_B  = 0;        // [KNOPF SELL] Breite. 0 = gemeinsame Breite (Verkaufen)
extern int   KA_SELL_H  = 0;        // [KNOPF SELL] Hoehe. 0 = Dashboard_KnopfH
extern color KA_SELL_F  = clrNONE;  // [KNOPF SELL] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_SELL_T  = clrNONE;  // [KNOPF SELL] Schriftfarbe. clrNONE = die bisherige
extern color KA_SELL_R  = clrNONE;  // [KNOPF SELL] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_MODE_B  = 0;        // [KNOPF MODE] Breite. 0 = gemeinsame Breite (Hand/Automatik)
extern int   KA_MODE_H  = 0;        // [KNOPF MODE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_MODE_F  = clrNONE;  // [KNOPF MODE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_MODE_T  = clrNONE;  // [KNOPF MODE] Schriftfarbe. clrNONE = die bisherige
extern color KA_MODE_R  = clrNONE;  // [KNOPF MODE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_PAUSE_B  = 0;        // [KNOPF PAUSE] Breite. 0 = gemeinsame Breite (Pause/Weiter)
extern int   KA_PAUSE_H  = 0;        // [KNOPF PAUSE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_PAUSE_F  = clrNONE;  // [KNOPF PAUSE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_PAUSE_T  = clrNONE;  // [KNOPF PAUSE] Schriftfarbe. clrNONE = die bisherige
extern color KA_PAUSE_R  = clrNONE;  // [KNOPF PAUSE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_CLOSE_B  = 0;        // [KNOPF CLOSE] Breite. 0 = gemeinsame Breite (alles schliessen)
extern int   KA_CLOSE_H  = 0;        // [KNOPF CLOSE] Hoehe. 0 = Dashboard_KnopfH
extern color KA_CLOSE_F  = clrNONE;  // [KNOPF CLOSE] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_CLOSE_T  = clrNONE;  // [KNOPF CLOSE] Schriftfarbe. clrNONE = die bisherige
extern color KA_CLOSE_R  = clrNONE;  // [KNOPF CLOSE] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_RESET_B  = 0;        // [KNOPF RESET] Breite. 0 = gemeinsame Breite (zuruecksetzen)
extern int   KA_RESET_H  = 0;        // [KNOPF RESET] Hoehe. 0 = Dashboard_KnopfH
extern color KA_RESET_F  = clrNONE;  // [KNOPF RESET] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_RESET_T  = clrNONE;  // [KNOPF RESET] Schriftfarbe. clrNONE = die bisherige
extern color KA_RESET_R  = clrNONE;  // [KNOPF RESET] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen
extern int   KA_TOLOG_B  = 0;        // [KNOPF TOLOG] Breite. 0 = gemeinsame Breite (auf die logische Stufe)
extern int   KA_TOLOG_H  = 0;        // [KNOPF TOLOG] Hoehe. 0 = Dashboard_KnopfH
extern color KA_TOLOG_F  = clrNONE;  // [KNOPF TOLOG] Hintergrundfarbe. clrNONE = die bisherige
extern color KA_TOLOG_T  = clrNONE;  // [KNOPF TOLOG] Schriftfarbe. clrNONE = die bisherige
extern color KA_TOLOG_R  = clrNONE;  // [KNOPF TOLOG] Rahmenfarbe. clrNONE = Farbe_KnopfRahmen

extern string Note_12i = "===== 13i. BLOECKE ZUKLAPPEN =====";         // .
extern bool Block_Kopf_Zu    = false;  // [BLOCK 0] Kopf (Datum, Broker, Balance, Equity, Symbol) beim Start zugeklappt?
extern bool Block_Modi_Zu    = false;  // [BLOCK 1] Modi (Handel, Auto, Waechter, Zyklus-Ende, Richtung, Einstieg)
extern bool Block_Markt_Zu   = false;  // [BLOCK 2] Markt (ATR, SL, TP, R:R)
extern bool Block_Leiter_Zu  = false;  // [BLOCK 3] LEITER
extern bool Block_Session_Zu = false;  // [BLOCK 4] SESSION TARGET
extern bool Block_Tag_Zu     = false;  // [BLOCK 5] DAILY GOALS
extern bool Block_Stufen_Zu  = false;  // [BLOCK 6] die Stufenknoepfe selbst
extern bool Block_Letzt_Zu   = false;  // [BLOCK 7] letzter Trade (Plan, Ergebnis, Abweichung)
extern bool Block_Stat_Zu    = false;  // [BLOCK 8] STATISTIK
extern int  Block_KnopfB     = 22;     // [BLOCK] Breite des Schalters an der Trennlinie. Schmaler als die Kopfknoepfe (33)
extern int  Block_KnopfH     = 11;     // [BLOCK] Hoehe des Schalters an der Trennlinie

extern string Note_13 = "===== 14. FARBEN =====";                     // .
extern color Farbe_Titel    = clrWhite;      // [FARBE] Ueberschrift
extern color Farbe_Label    = clrWhite;      // [FARBE] Beschriftungen (die Werte dahinter bleiben farbig)
extern color Farbe_Wert     = clrWhite;      // [FARBE] Werte
extern color Farbe_Trenner  = C'60,60,60';   // [FARBE] Trennlinien
extern color Farbe_Plus     = clrLimeGreen;  // [FARBE] Gewinn
extern color Farbe_Minus    = clrTomato;     // [FARBE] Verlust
extern color Farbe_Warnung  = clrGold;       // [FARBE] Warnung
extern color Farbe_StufeAn  = C'0,140,70';   // [FARBE] aktive Stufe (Knopf)
extern color Farbe_StufeAus = C'45,45,45';   // [FARBE] inaktive Stufe (Knopf)
extern color Farbe_Buy      = C'0,130,60';   // [FARBE] BUY-Knopf
extern color Farbe_Sell     = C'180,40,40';  // [FARBE] SELL-Knopf
extern color Farbe_Gesperrt = C'35,35,35';   // [FARBE] gesperrter Knopf
extern color Farbe_KnopfRahmen = clrGold;    // [FARBE] Rahmen der Knoepfe. Getrennt vom Panel-Rahmen einstellbar
extern color Farbe_KopfKnopfAn  = C'0,140,70';  // [FARBE] Kopfleisten-Knopf eingeschaltet
extern color Farbe_KopfKnopfAus = C'55,55,55';  // [FARBE] Kopfleisten-Knopf ausgeschaltet

extern string Note_14 = "===== 15. RUECKFRAGEN =====";                // .
extern bool Frage_Buy      = true;   // [RUECKFRAGE] vor dem Kauf nachfragen?
extern bool Frage_Sell     = true;   // [RUECKFRAGE] vor dem Verkauf nachfragen?
extern ENUM_FRAGE_STUFE Frage_Stufe = FS_IMMER; // [RUECKFRAGE] wann beim Stufenwechsel nachgefragt wird
extern bool Frage_Reset    = true;   // [RUECKFRAGE] vor dem Zuruecksetzen nachfragen?
extern bool Frage_CloseAll = true;   // [RUECKFRAGE] vor dem Schliessen aller Trades nachfragen?
extern bool Frage_Pause    = false;  // [RUECKFRAGE] vor PAUSE / WEITER nachfragen? Ab Werk aus - der Knopf soll schnell gehen
extern bool Frage_Kopf_ON  = true;   // [RUECKFRAGE] Kopfknopf ON  - Handel scharf/aus
extern bool Frage_Kopf_EMA = true;   // [RUECKFRAGE] Kopfknopf EMA - Linie ein/aus
extern bool Frage_Kopf_VW  = true;   // [RUECKFRAGE] Kopfknopf VW  - VWAP ein/aus
extern bool Frage_Kopf_S   = true;   // [RUECKFRAGE] Kopfknopf S   - Kursskala festhalten
extern bool Frage_Modus    = true;   // [RUECKFRAGE] vor dem Umschalten Hand/Automatik nachfragen?

extern string Note_15 = "===== 16. PROTOKOLL =====";                  // .
extern bool Log_An       = true;   // [PROTOKOLL] ins Journal schreiben?
extern bool Log_Datei    = true;   // [PROTOKOLL] zusaetzlich in eine CSV-Datei?
extern bool Log_Detail   = false;  // [PROTOKOLL] ausfuehrlich (jede Pruefung)?
extern bool Report_Monat = true;   // [PROTOKOLL] Monatsbericht beim Beenden ausgeben?

extern string Note_16 = "===== 17. STATISTIK =====";                  // .
extern ENUM_DD_BEZUG DD_Bezug = DDB_LEITER;  // [STATISTIK] Worauf sich MAX DD bezieht. 1 = nur die eigene Leiter, Prozent dann vom LEITERKAPITAL (empfohlen) | 2 = das ganze Konto, Prozent vom Kontostand
extern bool Warnung_Sitzung = true;          // [STATISTIK] Melden, wenn die letzte Sitzung nicht sauber beendet wurde (Absturz, Stromausfall)?

extern string Note_17 = "===== 18. STARTFENSTER =====";               // .
extern bool   Popup_1_Zeigen = true;                   // [FENSTER 1] Versionsfenster beim Start zeigen? Erscheint als ERSTES
extern ENUM_POPUP_STYLE Popup_1_Stil = POPUP_MODAL;    // [FENSTER 1] Stil. 1 = blockierend, muss weggeklickt werden
extern bool   Popup_2_Zeigen = true;                   // [FENSTER 2] Uebersicht der EIGENEN Einstellungen zeigen? Erscheint als ZWEITES
extern ENUM_POPUP_STYLE Popup_2_Stil = POPUP_ALERT;    // [FENSTER 2] Stil. 2 = Alert, blockiert nicht
extern bool   Popup_3_Zeigen = true;                   // [FENSTER 3] Erklaerung der Modi zeigen? Erscheint als DRITTES
extern ENUM_POPUP_STYLE Popup_3_Stil = POPUP_ALERT;    // [FENSTER 3] Stil
extern bool   Popup_BeiTFWechsel = false;              // [FENSTER] Auch bei einem Wechsel der Zeiteinheit oder des Symbols erneut zeigen?
extern int    Popup_SperreMin    = 0;                  // [FENSTER] Innerhalb so vieler Minuten nicht erneut zeigen. 0 = jedes Mal
extern string Popup_Umbruch      = "|";                // [FENSTER] Zeichen im Text, das zu einem Zeilenumbruch wird

//==================================================================
//  KONSTANTEN UND GLOBALE ZUSTAENDE
//==================================================================
#define WW_MAX_STUFEN   20
#define WW_MAX_SLOTS    10
#define WW_PRE          "WW_"      // Namensraum aller Chart-Objekte
#define WW_MAX_HIST     512        // Ringpuffer fuer die Trade-Historie
#define WW_VERSION      "V.29"
#define WW_DATUM        "13.09.2026"
//--- Nur die Ziffern, fuer das enge Kommentarfeld: "18" statt "V.18".
#define WW_VNR          "29"
#define WW_TITEL        "-WEALTH-WARRIORS-EA-V.29-"
//--- Nummer des Zustandsformats. Steigt, sobald Felder dazukommen.
//--- Passt die gespeicherte Nummer nicht, wird die Statistik sauber neu
//--- begonnen statt halb geerbt - sonst stehen Geldwerte aus einer
//--- aelteren Fassung neben Zaehlern, die bei Null anfangen.
#define WW_STATEVER     29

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
   double   letztLots;
   double   letztSoll;
   double   letztIst;
   bool     letztGewonnen;
   int      freilaeufer;
   int      warteTyp;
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
double g_rWert       = 2.0;     // R aus dem Dropdown

//--- Laufender Zustand
int    g_aktStufe    = 1;       // aktive Stufe
int    g_letzteStufe = 0;       // zuletzt gehandelte Stufe
int    g_durchgang   = 1;       // laufender Durchgang
int    g_durchgAbg   = 0;       // abgeschlossene Durchgaenge
double g_defizit     = 0.0;     // offener Verlust des Durchgangs (positiv = Schuld)
double g_zyklusPL    = 0.0;     // realisiertes Ergebnis im laufenden Durchgang
double g_gesamtPL    = 0.0;     // realisiertes Ergebnis seit Start
double g_tagPL       = 0.0;     // realisiertes Ergebnis heute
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
double g_letztLots   = 0.0;
double g_letztSoll   = 0.0;
double g_letztIst    = 0.0;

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

//--- Zugeklappte Bloecke. 0 bis 8, siehe die Eingaben in Abschnitt 13i.
#define WW_BLOECKE 9
bool g_zuBlock[WW_BLOECKE];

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
int SlotRichtung(int i)
  {
   switch(i)
     {
      case 0: return (int)Slot1_Richtung;
      case 1: return (int)Slot2_Richtung;
      case 2: return (int)Slot3_Richtung;
      case 3: return (int)Slot4_Richtung;
      case 4: return (int)Slot5_Richtung;
      case 5: return (int)Slot6_Richtung;
      case 6: return (int)Slot7_Richtung;
      case 7: return (int)Slot8_Richtung;
      case 8: return (int)Slot9_Richtung;
      case 9: return (int)Slot10_Richtung;
     }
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
   g_slot[i].letztLots     = g_letztLots;
   g_slot[i].letztSoll     = g_letztSoll;
   g_slot[i].letztIst      = g_letztIst;
   g_slot[i].letztGewonnen = g_letztGewonnen;
   g_slot[i].freilaeufer   = g_freilaeufer;
   g_slot[i].warteTyp      = g_warteTyp;
   g_slot[i].warteSeit     = g_warteSeit;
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
   g_letztLots     = g_slot[i].letztLots;
   g_letztSoll     = g_slot[i].letztSoll;
   g_letztIst      = g_slot[i].letztIst;
   g_letztGewonnen = g_slot[i].letztGewonnen;
   g_freilaeufer   = g_slot[i].freilaeufer;
   g_warteTyp      = g_slot[i].warteTyp;
   g_warteSeit     = g_slot[i].warteSeit;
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
int      g_offeneTickets[64];
int      g_offeneAnz    = 0;

//==================================================================
//  TICKET-MERKDATEN
//  Stehen bewusst VOR den Klassen: CHandel braucht die Freilaeufer-
//  Pruefung, ist aber frueher deklariert als die Leiter-Maschine.
//  Alles laeuft ueber GlobalVariables des Terminals und ueberlebt
//  damit einen Neustart von MT4.
//==================================================================
string WW_TKey(int ticket, string was)
  {
   return "WW_" + IntegerToString(Magic) + "_T" + IntegerToString(ticket) + "_" + was;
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
         a1 = (G > 0.0 ? Kapital / G : 0.0);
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
      if(LeiterQuelle == LAD_KAPITAL && Kapital > 0.0)
        {
         if(!Slots_KapitalTeilen) return Kapital;
         int n = SlotsAktiv();
         return Kapital / (double)n;
        }
      return Summe();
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
      return "WW_" + IntegerToString(SlotMagic(g_slotAkt)) + "_" + g_sym + "_" + was;
     }
public:
   //--- Dieselbe Namensbildung fuer Herzschlag und Sauber-Kennzeichen,
   //--- die ausserhalb der Klasse gesetzt werden.
   string KeyP(string was) { return Key(was); }
   void Speichere()
     {
      GlobalVariableSet(Key("STUFE"),    (double)g_aktStufe);
      GlobalVariableSet(Key("LETZTST"),  (double)g_letzteStufe);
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
      g_aktStufe     = (int)Lies("STUFE",    1);
      g_letzteStufe  = (int)Lies("LETZTST",  0);
      g_durchgang    = (int)Lies("DURCHG",   1);
      g_durchgAbg    = (int)Lies("DURCHGAB", 0);
      g_defizit      =      Lies("DEFIZIT",  0.0);
      g_zyklusPL     =      Lies("ZYKPL",    0.0);
      g_gesamtPL     =      Lies("GESPL",    0.0);
      g_tagPL        =      Lies("TAGPL",    0.0);
      g_tagStempel   = (datetime)(long)Lies("TAGSTMP", 0);
      g_verlusteSerie= (int)Lies("SERIE",    0);
      g_zyklusHatteVerlust = (Lies("HATVRL", 0.0) > 0.5);
      g_zyklusTrades  = (int)Lies("ZYKTRD", 0);
      g_logischeStufe = (int)Lies("LOGST", (double)g_aktStufe);
      g_emaAn     = (Lies("EMA",  (EMA_An  ? 1.0 : 0.0)) > 0.5);
      g_vwapAn    = (Lies("VWAP", (VWAP_An ? 1.0 : 0.0)) > 0.5);
      g_minimiert = (Lies("MINI", 0.0) > 0.5);
      g_handelAn  = (Lies("HANDAN", 1.0) > 0.5);
      g_anzTrades    = (int)Lies("ANZTR", 0);
      g_anzWins      = (int)Lies("ANZW",  0);
      g_anzLoss      = (int)Lies("ANZL",  0);
      g_summeGewinn  =      Lies("SUMG",  0.0);
      g_summeVerlust =      Lies("SUMV",  0.0);
      g_letztTicket  = (int)Lies("LTICK", 0);
      g_letztSoll    =      Lies("LSOLL", 0.0);
      g_letztIst     =      Lies("LIST",  0.0);
      g_letztLots    =      Lies("LLOTS", 0.0);
      g_letztGewonnen=     (Lies("LGEW",  0.0) > 0.5);
      if(g_logischeStufe < 1 || g_logischeStufe > g_stufenN) g_logischeStufe = g_aktStufe;
      g_pause        =      (Lies("PAUSE",   0.0) > 0.5);
      g_startBalance =      Lies("STARTBAL", 0.0);
      g_peakEquity   =      Lies("PEAK",     0.0);
      g_maxDD        =      Lies("MAXDD",    0.0);
      g_maxDDPct     =      Lies("MAXDDPCT", 0.0);
      g_eaStart      = (datetime)(long)Lies("EASTART", 0.0);
      g_letzteRichtung = (int)Lies("LRICHT", (double)OP_BUY);
      //--- Gespeicherte Aufteilung uebernehmen, falls vorhanden.
      //--- Ohne gespeicherten Wert gelten die Eingaben, die OnInit
      //--- vorher gesetzt hat.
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
      if(g_letzteRichtung != OP_BUY && g_letzteRichtung != OP_SELL)
         g_letzteRichtung = OP_BUY;

      //--- Alles Folgende ist KONTOWEIT und gilt fuer alle Slots
      //--- gemeinsam. Es wird deshalb nur beim ersten Slot ausgewertet.
      if(g_slotAkt != 0) return;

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
      string namen[32] =
        {
         "STUFE","LETZTST","DURCHG","DURCHGAB","DEFIZIT","ZYKPL","GESPL",
         "TAGPL","TAGSTMP","SERIE","PAUSE","STARTBAL","PEAK","MAXDD","MAXDDPCT","MODUS",
         "HATVRL", "ZYKTRD", "LOGST", "EMA", "VWAP", "MINI", "HANDAN",
         "ANZTR", "ANZW", "ANZL", "SUMG", "SUMV",
         "LTICK", "LSOLL", "LIST", "LLOTS", "LGEW"
        };
      for(int i = 0; i < 32; i++)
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
      double v = iATR(g_sym, TF(ATR_Zeit), per, sh);
      if(v <= 0.0) return 0.0;
      return v;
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
      if(Kommentar_Stufe)     k = k + "-S" + IntegerToString(stufe);
      if(Kommentar_Durchgang) k = k + "-D" + IntegerToString(g_durchgang);
      if(Kommentar_Magic)     k = k + "-M" + IntegerToString(Magic);
      if(StringLen(k) > 31) k = StringSubstr(k, 0, 31);
      return k;
     }

   int Eroeffne(int typ, double lots, double slDist, double tpDist, int stufe)
     {
      if(lots <= 0.0) return 0;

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
         color  frb = (typ == OP_BUY ? Farbe_Buy : Farbe_Sell);

         ticket = OrderSend(g_sym, typ, lots, preis, Slippage, sl, tp, kom, g_magicAkt, 0, frb);
         if(ticket > 0) return ticket;

         int fehler = GetLastError();
         Log.Schreib(StringConcatenate("OrderSend Fehler ", IntegerToString(fehler),
                     " (Versuch ", IntegerToString(versuch + 1), ")"));

         //--- Setzt der Broker SL/TP nicht mit der Order (ECN), dann
         //--- ohne beides senden und gleich danach nachtragen.
         if(fehler == ERR_INVALID_STOPS)
           {
            ticket = OrderSend(g_sym, typ, lots, preis, Slippage, 0, 0, kom, g_magicAkt, 0, frb);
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
      for(int v = 0; v < MathMax(1, MaxRetries); v++)
        {
         if(OrderModify(ticket, open, sl, tp, 0, clrNONE)) return true;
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
      color  frb = (kauf ? Farbe_Buy : Farbe_Sell);
      int    ticket = 0;

      for(int versuch = 0; versuch < MathMax(1, MaxRetries); versuch++)
        {
         RefreshRates();
         ticket = OrderSend(g_sym, typ, lots, preis, Slippage, sl, tp,
                            kom, g_magicAkt, 0, frb);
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
         if(OrderClose(ticket, lots, preis, Slippage, clrOrange)) return true;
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
      string felder[5] = {"ST", "SO", "L0", "DG", "FR"};
      for(int i = 0; i < 5; i++)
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
            //--- Solange noch etwas offensteht, geht es eine Stufe hoch.
            if(g_defizit > 0.0) g_aktStufe++;
            else                zyklusFertig = true;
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
      if(!zyklusFertig && g_defizit > 0.0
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

      g_durchgang++;
      g_aktStufe   = 1;
      g_defizit    = 0.0;
      g_zyklusPL   = 0.0;
      g_verlusteSerie = 0;
      g_zyklusHatteVerlust = false;
      g_zyklusTrades = 0;
      g_logischeStufe = 1;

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
            double grenze = (StopTagArt == UNIT_PROZENT
                             ? g_startBalance * StopTagWert / 100.0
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

//--- Merkliste der zuletzt gesehenen offenen Tickets.
int  g_bekannt[64];
int  g_bekanntAnz = 0;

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
           }
         Maschine.MerkeTicket(tk, stufe, soll, lots);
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
            g_letzteStufe = st;
            g_letztLots   = OrderLots();
            g_letztSoll   = soll;
            g_letztIst    = pl;
            g_letztGewonnen = (pl >= 0.0);

            Log.Schreib(StringConcatenate(
               "GESCHLOSSEN T", IntegerToString(tk),
               " | Stufe ", IntegerToString(st),
               " | Lots ", DoubleToString(OrderLots(), 2),
               " | Soll ", DoubleToString(-soll, 2),
               " | Ist ", DoubleToString(pl, 2),
               " | Abweichung ", DoubleToString(pl + soll, 2),
               " | Defizit ", DoubleToString(g_defizit, 2)));

            summe += pl;
            etwas  = true;
           }

         Maschine.VergissTicket(tk);
        }

      if(etwas) warGewinn = (summe >= 0.0);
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
      //--- ein offenes Defizit.
      if(Handel.LeiterAnzahl() <= 0) return;
      if(g_defizit <= 0.0) return;

      double ziel = Maschine.ZielBetrag();
      if(ziel <= 0.0 || floating < ziel) return;

      //--- MODUS 1 - wie der Manager: alles zu, Durchgang fertig.
      if(TPModus == TPM_ALLES_DECK)
        {
         Log.Schreib(StringConcatenate("Waechter Modus 1: Defizit ",
                     DoubleToString(g_defizit, 2), " + Puffer = Ziel ",
                     DoubleToString(ziel, 2), " erreicht bei ",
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

   //--- Notbremse, wenn der Kurs den Stop ueberspringt (Gap, Spike).
   void OvershootSchutz()
     {
      if(!Overshoot_An || g_offeneAnz <= 0) return;

      for(int i = 0; i < g_offeneAnz; i++)
        {
         int tk = g_offeneTickets[i];
         if(!OrderSelect(tk, SELECT_BY_TICKET)) continue;
         if(OrderStopLoss() == 0.0) continue;

         double open  = OrderOpenPrice();
         double sl    = OrderStopLoss();
         double dist  = MathAbs(open - sl);
         if(dist <= 0.0) continue;

         double grenze = dist * Overshoot_ATR_Mult;
         double kurs   = (OrderType() == OP_BUY ? MarketInfo(g_sym, MODE_BID)
                                                : MarketInfo(g_sym, MODE_ASK));
         double weg    = (OrderType() == OP_BUY ? (open - kurs) : (kurs - open));

         if(weg > grenze)
           {
            Log.Schreib(StringConcatenate("OVERSHOOT: T", IntegerToString(tk),
                        " liegt ", DoubleToString(weg / Sym.PipSize(), 1),
                        " Pips gegen den Einstieg (Grenze ",
                        DoubleToString(grenze / Sym.PipSize(), 1),
                        ") - Zwangsschluss"));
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
         //--- Eine Pause, die nur am Tagesverlust hing, wird aufgehoben.
         if(g_pause && StringFind(g_pauseGrund, "Tagesverlust") >= 0)
           {
            g_pause = false;
            g_pauseGrund = "";
            Log.Schreib("Tages-Pause aufgehoben");
           }
        }
      g_tagStempel = heute;
      g_tagPL      = 0.0;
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
   if(Handel.LeiterAnzahl() > 0)      { grund = "es laeuft bereits eine Leiter-Position"; return false; }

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
   g_letzteStufe    = g_aktStufe;
   g_letzteRichtung = typ;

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

   g_hinweis      = StringConcatenate("Stufe ", IntegerToString(g_aktStufe),
                                      " eroeffnet, ", DoubleToString(lots, 2), " Lot");
   g_hinweisFarbe = Farbe_Plus;
   Zustand.Speichere();
   return true;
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
         ObjectCreate(0, nm, OBJ_TREND, 0, t1, yAlt, t2, yNeu);
      ObjectSetInteger(0, nm, OBJPROP_TIME1,  (long)t1);
      ObjectSetDouble (0, nm, OBJPROP_PRICE1, yAlt);
      ObjectSetInteger(0, nm, OBJPROP_TIME2,  (long)t2);
      ObjectSetDouble (0, nm, OBJPROP_PRICE2, yNeu);
      ObjectSetInteger(0, nm, OBJPROP_COLOR,      c);
      ObjectSetInteger(0, nm, OBJPROP_WIDTH,      breite);
      ObjectSetInteger(0, nm, OBJPROP_STYLE,      STYLE_SOLID);
      ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT,  false);
      ObjectSetInteger(0, nm, OBJPROP_RAY_LEFT,   false);
      ObjectSetInteger(0, nm, OBJPROP_BACK,       true);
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
      if(EMA_UeberVWAP) { ZeichneVWAP(); ZeichneEMA();  }
      else              { ZeichneEMA();  ZeichneVWAP(); }
      RaeumeAb("VWP_", m_anz - 1);
      RaeumeAb("EMA_", m_anz - 1);

      //--- Das Panel soll ueber den frisch gezeichneten Linien bleiben.
      g_letzteObjAnz = ObjectsTotal(0, -1, -1);
     }

   void ZeichneVWAP()
     {
      if(!g_vwapAn) return;
      for(int i = 0; i < m_anz - 1; i++)
         if(m_vwap[i] > 0.0 && m_vwap[i + 1] > 0.0)
            Segment("VWP_", i, m_vwap[i + 1], m_vwap[i], VWAP_Farbe, VWAP_Breite);
     }
   void ZeichneEMA()
     {
      if(!g_emaAn) return;
      for(int i = 0; i < m_anz - 1; i++)
        {
         if(m_ema[i] <= 0.0 || m_ema[i + 1] <= 0.0) continue;
         color c = EMA_Farbe;
         if(EMA_TrendFarbe)
            c = (m_ema[i] >= m_ema[i + 1] ? EMA_FarbeAuf : EMA_FarbeAb);
         Segment("EMA_", i, m_ema[i + 1], m_ema[i], c, EMA_Breite);
        }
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

//--- Ist dieser Slot frei fuer einen neuen Einstieg?
//--- Voraussetzung: der richtige Stand muss geladen sein.
bool SlotIstFrei()
  {
   Handel.SammleOffene();
   if(Handel.LeiterAnzahl() > 0) return false;
   if(PivotLaeuft())             return false;
   if(g_warteTyp >= 0)           return false;
   if(g_pvWunsch >= 0)           return false;
   return true;
  }

//--- Welcher Slot bekommt einen Einstieg?
//--- Zuerst der angezeigte, wenn er frei ist und die Richtung erlaubt.
//--- Sonst der naechste freie, der sie erlaubt. -1 = keiner frei.
int SlotFuerEinstieg(int typ)
  {
   int anz  = SlotsAktiv();
   int merk = g_slotAkt;
   int treffer = -1;

   //--- ANZ+1 Durchgaenge: erst der angezeigte, dann alle der Reihe
   //--- nach. Mit nur anz Durchgaengen fiele der letzte Slot heraus,
   //--- weil der angezeigte einen Platz belegt.
   for(int j = 0; j <= anz; j++)
     {
      int s = (j == 0 ? g_slotAnzeige : j - 1);
      if(s < 0 || s >= anz) continue;
      if(j > 0 && s == g_slotAnzeige) continue;
      if(!SlotDarf(s, typ)) continue;
      SlotWechsel(s);
      if(SlotIstFrei()) { treffer = s; break; }
     }
   SlotWechsel(merk);
   //--- SlotIstFrei() hat die Ticketliste des GEPRUEFTEN Slots
   //--- gefuellt. Sie muss wieder zum geladenen passen.
   Handel.SammleOffene();
   return treffer;
  }

//--- Eine Vormerkung zuruecknehmen.
void WarteAbbrechen(string warum)
  {
   if(g_warteTyp < 0) return;
   Log.Schreib(StringConcatenate("Vormerkung ",
               (g_warteTyp == OP_BUY ? "BUY" : "SELL"), " verworfen: ", warum));
   g_warteTyp  = -1;
   g_warteSeit = 0;
   g_hinweis   = "Vormerkung verworfen: " + warum;
   g_hinweisFarbe = Farbe_Warnung;
  }

//--- Bei jedem Takt: ist der Spread wieder in Ordnung?
void PruefeWarteschlange()
  {
   if(g_warteTyp < 0) return;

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
   g_warteTyp  = -1;
   g_warteSeit = 0;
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

//--- Zusatzbedingung einiger Richtungen. Ohne sie wuerde Modus 10 bei
//--- jedem faelligen Takt einsteigen, auch wenn die Kreuzung Stunden
//--- her ist, und Modus 11 auch ohne jeden Ausbruch.
bool AutoSignalOK(string &grund)
  {
   grund = "";

   if(Auto_Richtung == RI_CROSS && Auto_CrossMaxKerzen > 0)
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

   if(Auto_Richtung == RI_PIVOT)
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
   return true;
  }

//--- Welche Seite ist als naechstes dran?
int NaechsteRichtung()
  {
   int gegen = (g_letzteRichtung == OP_BUY ? OP_SELL : OP_BUY);
   int tf    = Markt.TF(Auto_Kerzen_TF);

   switch(Auto_Richtung)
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
   if(KerzenOffen() > 0)       return;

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
      EinstiegAnfordern(NaechsteRichtung(), "Automatik");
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
  { return (Einstieg_Art == EA_AUSBRUCH || Einstieg_Art == EA_ABPRALLER); }

//--- Abpraller statt Ausbruch? Dann werden LIMIT-Auftraege gelegt, und
//--- zwar ueber Kreuz: die Kaufseite ans TIEF, die Verkaufsseite ans
//--- HOCH. Beim Ausbruch ist es andersherum.
bool PivotAbpraller() { return (Einstieg_Art == EA_ABPRALLER); }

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

   //--- WEG 2: nach Kerzenschluss. Dann liegt gar kein Auftrag im
   //--- Markt - der EA wartet, bis eine Kerze jenseits geschlossen hat,
   //--- und kauft dann zur naechsten Kerze zum Marktpreis.
   if(Pivot_Ausloesung == PA_SCHLUSS)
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
         Handel.ZieheStopNach(g_pvBuy, pKauf, slTmp, tpDist);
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
         Handel.ZieheStopNach(g_pvSell, pVerk, slTmp, tpDist);
     }
   else if(g_pvSell > 0) { Handel.LoescheStop(g_pvSell); g_pvSell = 0; }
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
      return y;
     }

   //--- Ein Textfeld anlegen oder auffrischen.
   void Lab(string name, int x, int y, string text, color farbe, int groesse = 0)
     {
      string n = WW_PRE + name;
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
   color WahlF(color eigen, color vorgabe) { return (eigen != clrNONE ? eigen : vorgabe); }

   //--- Ein Knopf.
   void Btn(string name, int x, int y, int b, int h, string text,
            color hg, color schrift, color rahmen = clrNONE)
     {
      string n = WW_PRE + name;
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
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE,    Dashboard_Groesse);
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

      int laenge = (block >= 0 ? 55 : 58);
      string s = "";
      if(text == "")
        {
         while(StringLen(s) < laenge) s = s + "-";
        }
      else
        {
         s = "---- " + text + " ";
         while(StringLen(s) < laenge) s = s + "-";
        }
      Lab(name, X(), Y(zeile), s, Farbe_Trenner);

      if(block >= 0 && block < WW_BLOECKE)
        {
         int bw = Block_KnopfB; if(bw < 10) bw = 10;
         int bh = Block_KnopfH; if(bh < 8)  bh = 8;
         bool zu = g_zuBlock[block];
         Btn("Z" + IntegerToString(block),
             X() + Dashboard_Breite - 2 * RandI() - bw,
             Y(zeile) - 1, bw, bh, (zu ? "+" : "-"),
             (zu ? Farbe_Warnung : C'45,45,45'),
             (zu ? clrBlack : clrWhite));
        }
      m_sichtbar = merk;
     }

   //--- Zwei Beschriftung/Wert-Paare in einer Zeile.
   void Paar(string n1, string lab1, string wert1, color f1,
             string n2, string lab2, string wert2, color f2, int zeile)
     {
      int y = Y(zeile);
      Lab(n1 + "L", X(),                      y, lab1,  Farbe_Label);
      Lab(n1 + "V", X() + Dashboard_WertX,    y, wert1, f1);
      if(lab2 != "")
        {
         Lab(n2 + "L", X() + Dashboard_Spalte2X, y, lab2,  Farbe_Label);
         Lab(n2 + "V", X() + Dashboard_Wert2X,   y, wert2, f2);
        }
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

   //--- WAS gerade hinterlegt ist oder hinterlegt wuerde. Bis V.20 sah
   //--- man nur, DASS gewartet wird - nicht, mit welchen Kursen.
   string TxtAuftrag()
     {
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
                Text_ModTrenner, "vorgemerkt");

      //--- 3. Der Durchbruchszaehler laeuft noch.
      if(PivotModus() && g_pvWunsch >= 0)
        {
         int noetig = (Pivot_Ausloesung == PA_SCHLUSS
                       ? Pivot_Durchbrueche : Pivot_Durchbrueche - 1);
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
      int tk = (g_pvBuy > 0 ? g_pvBuy : g_pvSell);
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
      if(Einstieg_Art == EA_MARKT) return ModTxt(1, "Markt");
      int nr = (int)Einstieg_Art;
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
      string r = "beide";
      switch(SlotRichtung(g_slotAnzeige))
        {
         case SR_LONG:  r = "nur Long";  break;
         case SR_SHORT: r = "nur Short"; break;
        }
      return StringConcatenate(IntegerToString(g_slotAnzeige + 1), "/",
             IntegerToString(SlotsAktiv()), Text_ModTrenner, r);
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
      switch(Auto_Richtung)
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
   string TxtSpread()
     {
      string t = IntegerToString(Sym.Spread());
      if(Zeige_Einheit) t = t + Einheit_Pips;
      double g = Sym.SpreadGrenze();
      if(g <= 0.0) return t + " / frei";
      return t + " / " + DoubleToString(g, 0);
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
         case PUF_ZIEL:    return ModTxt(3, "Ziel " + Geld(Leiter.Zielgewinn()));
        }
      return "?";
     }
   //--- Woraus der TP kommt.
   string TxtTPQuelle()
     {
      if(!TP_An) return ModTxt(0, "aus");
      switch(TP_Quelle)
        {
         case TPS_RR:  return ModTxt(1, "aus R:R");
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
   CDashboard() { m_stufenZeilen = 0; m_zStufen = 41; m_zAktion = 60; m_sichtbar = true; }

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
      int e[6];
      e[0]=KB_ON_H; e[1]=KB_EMA_H; e[2]=KB_VW_H;
      e[3]=KB_X_H;  e[4]=KB_S_H;   e[5]=KB_MIN_H;
      for(int i = 0; i < 6; i++) if(e[i] > h) h = e[i];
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
      ObjectSetInteger(0, bg, OBJPROP_XSIZE,       Dashboard_Breite);
      ObjectSetInteger(0, bg, OBJPROP_YSIZE,       PanelHoehe());
      ObjectSetInteger(0, bg, OBJPROP_BGCOLOR,     Dashboard_BG);
      ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bg, OBJPROP_COLOR,       Dashboard_Rahmen);
      ObjectSetInteger(0, bg, OBJPROP_WIDTH,       1);
      ObjectSetInteger(0, bg, OBJPROP_BACK,        false);
      ObjectSetInteger(0, bg, OBJPROP_SELECTABLE,  false);
      ObjectSetInteger(0, bg, OBJPROP_HIDDEN,      true);

      m_stufenZeilen = StufenZeilen();

      if(g_minimiert)
        {
         Lab("TITLE", X(), Y(0), WW_TITEL,
             Farbe_Titel, Dashboard_Groesse + 2);
         RaeumeInhalt();
         BaueKopf();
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

      //--- Reihenfolge von links nach rechts:
      //--- ON | EMA | VW | X | S | [-]
      string namen[6];  bool  zeig[6];  bool  anAus[6];  string txt[6];
      namen[0] = "K_ON";  zeig[0] = Kopf_Zeige_ON;  anAus[0] = g_handelAn;   txt[0] = "ON";
      namen[1] = "K_EMA"; zeig[1] = Kopf_Zeige_EMA; anAus[1] = g_emaAn;      txt[1] = "EMA";
      namen[2] = "K_VW";  zeig[2] = Kopf_Zeige_VW;  anAus[2] = g_vwapAn;     txt[2] = "VW";
      namen[3] = "K_X";   zeig[3] = Kopf_Zeige_X;   anAus[3] = false;        txt[3] = "X";
      namen[4] = "K_S";   zeig[4] = Kopf_Zeige_S;   anAus[4] = g_skalaFix;   txt[4] = "S";
      namen[5] = "K_MIN"; zeig[5] = Kopf_Zeige_MIN; anAus[5] = g_minimiert;
      txt[5] = (g_minimiert ? Kopf_Text_Max : Kopf_Text_Min);

      //--- Einzelmasse und -farben je Knopf. 0 bzw. clrNONE = Vorgabe.
      int   eb[6];
      int   eh[6];
      color ean[6];
      color eaus[6];
      color etx[6];
      color erah[6];
      eb[0]=KB_ON_B;  eh[0]=KB_ON_H;  ean[0]=KB_ON_An;  eaus[0]=KB_ON_Aus;  etx[0]=KB_ON_Txt;  erah[0]=KB_ON_Rah;
      eb[1]=KB_EMA_B; eh[1]=KB_EMA_H; ean[1]=KB_EMA_An; eaus[1]=KB_EMA_Aus; etx[1]=KB_EMA_Txt; erah[1]=KB_EMA_Rah;
      eb[2]=KB_VW_B;  eh[2]=KB_VW_H;  ean[2]=KB_VW_An;  eaus[2]=KB_VW_Aus;  etx[2]=KB_VW_Txt;  erah[2]=KB_VW_Rah;
      eb[3]=KB_X_B;   eh[3]=KB_X_H;   ean[3]=KB_X_An;   eaus[3]=KB_X_Aus;   etx[3]=KB_X_Txt;   erah[3]=KB_X_Rah;
      eb[4]=KB_S_B;   eh[4]=KB_S_H;   ean[4]=KB_S_An;   eaus[4]=KB_S_Aus;   etx[4]=KB_S_Txt;   erah[4]=KB_S_Rah;
      eb[5]=KB_MIN_B; eh[5]=KB_MIN_H; ean[5]=KB_MIN_An; eaus[5]=KB_MIN_Aus; etx[5]=KB_MIN_Txt; erah[5]=KB_MIN_Rah;

      int bw = Kopf_KnopfB; if(bw < 16) bw = 16;
      int bh = Kopf_KnopfH; if(bh < 10) bh = 10;

      //--- Gesamtbreite aus den EINZELNEN Breiten, damit die Leiste
      //--- auch bei abweichenden Massen rechts sauber abschliesst.
      int anz = 0, gesamt = 0;
      for(int k = 0; k < 6; k++)
        {
         if(!zeig[k]) continue;
         anz++;
         gesamt += Wahl(eb[k], bw) + 2;
        }

      //--- Rechte Kante der Kopfleiste genau dort, wo auch der
      //--- CLOSE-Knopf endet. Bis V.11 waren es drei verschiedene
      //--- Kanten: Kopfleiste 470, Stufenknoepfe 461, Rahmen 484.
      int rechts = X() + Dashboard_Breite - 2 * RandI();
      int x = rechts - gesamt;
      //--- Von der PANELKANTE aus messen, nicht vom Zeilenraster. Bis
      //--- V.10 klebten die Knoepfe 1 px unter dem oberen Rand.
      int rand = Kopf_RandOben; if(rand < 0) rand = 0;
      int y = PanelOben() + rand;

      for(int i = 0; i < 6; i++)
        {
         if(!zeig[i]) { ObjectDelete(0, WW_PRE + namen[i]); continue; }
         color hg = (anAus[i] ? WahlF(ean[i], Farbe_KopfKnopfAn)
                              : WahlF(eaus[i], Farbe_KopfKnopfAus));
         if(namen[i] == "K_X" && eaus[i] == clrNONE && ean[i] == clrNONE) hg = C'120,40,40';
         int ib = Wahl(eb[i], bw);
         Btn(namen[i], x, y, ib, Wahl(eh[i], bh), txt[i],
             hg, WahlF(etx[i], clrWhite), erah[i]);
         x += ib + 2;
        }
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
         if(rest == "BG" || rest == "TITLE")   continue;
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

      //--- Zugeklappt werden die Stufenknoepfe ausgeblendet, nicht
      //--- geloescht - beim Aufklappen stehen sie sofort wieder da.
      bool merkS = m_sichtbar;
      m_sichtbar = !g_zuBlock[6];

      for(int i = 1; i <= WW_MAX_STUFEN; i++)
        {
         string n = "ST" + IntegerToString(i);
         if(i > g_stufenN) { ObjectDelete(0, WW_PRE + n); continue; }

         int reihe = (i - 1) / sp;
         int spalte= (i - 1) % sp;
         int x = x0 + spalte * (bw + lu);
         int y = y0 + reihe * (bh + lu);

         color hg = (i == g_aktStufe ? Farbe_StufeAn : Farbe_StufeAus);
         if(HandelsModus == TM_AUTO) hg = Farbe_Gesperrt;

         Btn(n, x, y, bw, bh,
             StringConcatenate(IntegerToString(i), ": ",
                               DoubleToString(Leiter.Betrag(i), 2)),
             hg, Farbe_Wert);
        }

      m_sichtbar = merkS;
      BaueAktionen(bw, bh, lu, x0);
     }

   //--- Die beiden unteren Knopfreihen. Jeder Knopf darf eigene Masse
   //--- tragen, deshalb laeuft x aufsummierend statt ueber i * Breite.
   void BaueAktionen(int bw, int bh, int lu, int x0)
     {
      bool frei   = (HandelsModus == TM_MANUELL && !g_pause);
      bool weicht = (g_aktStufe != g_logischeStufe);

      string nm[8];
      string tx[8];
      color  hg[8];
      color  tf[8];
      int    eb[8];
      int    eh[8];
      color  er[8];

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
      nm[7] = "SLOT";
      tx[7] = StringConcatenate("S", IntegerToString(g_slotAnzeige + 1),
              "/", IntegerToString(SlotsAktiv()));
      hg[7] = (SlotsAktiv() > 1 ? C'60,60,60' : Farbe_Gesperrt);
      tf[7] = clrWhite;
      eb[7] = 0; eh[7] = 0; er[7] = clrNONE;

      //--- Erste Reihe: BUY bis CLOSE, mittig wie die Stufenknoepfe.
      int i;
      int breit = 0;
      for(i = 0; i < 5; i++) breit += Wahl(eb[i], bw);
      breit += 4 * lu;
      int x  = ReiheStartX(breit);
      //--- Derselbe Abstand wie ueber und unter dem Stufenblock.
      //--- Mit dem festen -3 aus V.11 sass die Statuszeile 1 px in
      //--- den Knoepfen, sobald die Zeilen darueber enger wurden.
      int ya = Y(ZeileAktionen()) + BlockAbstand();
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
      int bis = (SlotsAktiv() > 1 ? 8 : 7);
      if(SlotsAktiv() <= 1) ObjectDelete(0, WW_PRE + "SLOT");
      for(i = 5; i < bis; i++)
        {
         int ib = Wahl(eb[i], bw);
         Btn(nm[i], x, y2, ib, Wahl(eh[i], bh), tx[i], hg[i], tf[i], er[i]);
         x += ib + lu;
        }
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
      int b  = (Dashboard_Breite - 2 * RandI() - (sp - 1) * KnopfLuecke()) / sp;
      if(b < 20) b = 20;
      return b;
     }
   //--- Eine Knopfreihe mittig setzen. Uebergeben wird ihre Gesamtbreite.
   int ReiheStartX(int reihenBreite)
     {
      int rest = Dashboard_Breite - reihenBreite;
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
   int BlockHoehe()
     {
      //--- Zugeklappt braucht der Block gar keine Hoehe. BlockZeilen()
      //--- liefert dann eine Zeile fuer die Luft, mehr nicht.
      if(g_zuBlock[6]) return 0;
      int r = StufenZeilen();
      if(r < 1) r = 1;
      return r * KnopfH() + (r - 1) * KnopfLuecke();
     }
   //--- Wieviele Textzeilen der Block belegt, aufgerundet.
   int BlockZeilen()
     {
      int noetig = BlockHoehe() + 2 * BlockAbstand();
      int lh = LH();
      return (noetig + lh - 1) / lh;
     }
   //--- Der Ueberschuss der Aufrundung. Er wird unten weggenommen.
   int Versatz() { return BlockZeilen() * LH() - (BlockHoehe() + 2 * BlockAbstand()); }
   //--- Unterkante des letzten Knopfes. Basis der automatischen Hoehe.
   int UnterKante()
     {
      return Y(ZeileAktionen()) + BlockAbstand() + KnopfAbstand() + KnopfH();
     }
   int PanelHoehe()
     {
      //--- Eingeklappt bleibt nur die Titelzeile mit der Kopfleiste.
      //--- Eingeklappt: Knopfhoehe plus oben und unten derselbe Rand.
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
      if(g_minimiert)  { BaueKopf(); return; }

      int z = 0;
      m_sichtbar = true;
      double atrP  = Markt.ATR_Pips();
      double slD   = Markt.SL_Distanz(OP_BUY);
      double tpD   = Markt.TP_Distanz(slD);
      double pip   = Sym.PipSize();
      double floating = Handel.FloatingPL_Leiter();

      //--- Kopf. Danach so weit nach unten, dass die Kopfknoepfe
      //--- frei stehen - sonst liegt der Schalter der ersten
      //--- Trennlinie unter dem Einklapp-Knopf.
      Lab("TITLE", X(), Y(z), WW_TITEL, Farbe_Titel, Dashboard_Groesse + 2);
      z = ZeileNachKopf();
      m_sichtbar = true;
      Sep("SEP0", z, "", 0); z++;
      m_sichtbar = !g_zuBlock[0];

      Paar("DATE", "-Date:", TimeToString(TimeCurrent(), TIME_DATE), Farbe_Wert,
           "TIME", "|-Time:", TimeToString(TimeCurrent(), TIME_MINUTES), Farbe_Wert, z); Vor(z);
      Paar("BRK", "-Broker:", AccountCompany(), Farbe_Wert,
           "CUR", "|-Currency:", AccountCurrency(), Farbe_Wert, z); Vor(z);
      Paar("BAL", "-Balance:", Geld(AccountBalance()), Farbe_Wert,
           "LEV", "|-Leverage:", "1:" + IntegerToString(AccountLeverage()), Farbe_Wert, z); Vor(z);
      Paar("EQU", "-Equity:", Geld(AccountEquity()), Farbe_Wert,
           "FRE", "|-Free:", Geld(AccountFreeMargin()), Farbe_Wert, z); Vor(z);
      //--- Symbol und Magic gehoeren in den Kopf, nicht zwischen die Modi.
      Paar("SYM", "-Symbol:", g_sym, Farbe_Wert,
           "MAG", "|-Magic:", IntegerToString(g_magicAkt), Farbe_Wert, z); Vor(z);
      //--- Welche Leiter gezeigt wird und wie alle stehen.
      Paar("SLT", "-Slot:", TxtSlot(),
           (SlotsAktiv() > 1 ? Farbe_Warnung : Farbe_Wert),
           "SLA", "|-Leitern:", TxtSlotAlle(), Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP1", z, "", 1); z++;
      m_sichtbar = !g_zuBlock[1];

      //--- Einstellungen, jede mit ihrer Nummer
      Paar("MOD", "-Handel:", StringConcatenate(TxtHandel(),
                              (g_handelAn ? "" : Text_ModTrenner + "[AUS]")),
           (!g_handelAn ? Farbe_Minus
                        : (HandelsModus == TM_MANUELL ? Farbe_Plus : Farbe_Warnung)),
           "SPR", "|-Spread:", TxtSpread(), SpreadFarbe(), z); Vor(z);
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
      //--- Was hinterlegt ist oder hinterlegt wuerde, mit KURSEN.
      Paar("AUF", "-Auftrag:", TxtAuftrag(), FarbeAuftrag(),
           "AST", "|-SL/TP:", TxtAuftragSLTP(), Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP2", z, "", 2); z++;
      m_sichtbar = !g_zuBlock[2];

      //--- ATR und Stops
      string atrTxt = (ATR_An
         ? StringConcatenate(Pips(atrP), Text_ModTrenner, "(",
                             TxtTF(Markt.TF(ATR_Zeit)), ",",
                             IntegerToString(ATR_Periode), ")")
         : "aus");
      Paar("ATR", "-ATR:", atrTxt, (atrP > 0.0 ? Farbe_Wert : Farbe_Minus),
           "CHT", "|-Chart:", TxtTF(Period()), Farbe_Wert, z); Vor(z);
      Paar("SLD", "-SL:", StringConcatenate(Markt.SL_QuellText(), " ",
                          Pips(slD / pip)), Farbe_Wert,
           "TPD", "|-TP:", Pips(tpD / pip), Farbe_Wert, z); Vor(z);
      Paar("RRV", "-R:R:", Leiter.RText(ChanceRisiko), Farbe_Wert,
           "FAK", "|-Faktor:", ZahlKurz(g_faktor, Dashboard_FaktorDez), Farbe_Wert, z); Vor(z);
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
      Sep("SEP3", z, "LEITER", 3); z++;
      m_sichtbar = !g_zuBlock[3];

      //--- Leiter
      Paar("LQ", "-Quelle:", TxtLeiterQuelle(), Farbe_Wert,
           "KAP", "|-Init.Cap.:", Geld(Leiter.KapitalBasis()),
           (Leiter.KapitalReicht() ? Farbe_Wert : Farbe_Minus), z); Vor(z);
      //--- Mindestkapital: die Zahl, die im Manager hinter Initial
      //--- Capital steht. Faellt Stufe 1 darunter, wird beides rot.
      Paar("MIN", "-Min.Kapital:", Geld(Leiter.MindestKapital()),
           (Leiter.KapitalReicht() ? Farbe_Wert : Farbe_Minus),
           "ST1", "|-Stufe 1:", Geld(Leiter.Betrag(1)),
           (Leiter.KapitalReicht() ? Farbe_Wert : Farbe_Minus), z); Vor(z);
      Paar("STN", "-Total Trades:", IntegerToString(g_stufenN), Farbe_Wert,
           "SUM", "|-Summe:", Geld(Leiter.Summe()), Farbe_Wert, z); Vor(z);
      //--- WIN TRADES und die daraus folgende Mindest-Trefferquote,
      //--- genau wie im Blatt: 1 Treffer auf 10 Stufen = 10 % W/R.
      Paar("WTR", "-Win Trades:", IntegerToString((int)Leiter.WinTrades()), Farbe_Wert,
           "MWR", "|-Min. W/R:", Proz(Leiter.MinWinratePct()), Farbe_Wert, z); Vor(z);
      //--- Bis V.13 standen hier drei feste Leerzeichen. Bei
      //--- zweistelligen Durchgaengen rutschte die Klammer dadurch
      //--- immer weiter nach rechts. Jetzt derselbe Trenner wie
      //--- ueberall sonst: 5-(2 Stufen durch), 10-(9 Stufen durch).
      Paar("DGA", "-Durchgang:", StringConcatenate(IntegerToString(g_durchgang),
                              Text_ModTrenner, "(", IntegerToString(g_zyklusTrades),
                              " Stufen durch)"),
           Farbe_Wert,
           "DGF", "|-fertig:", IntegerToString(g_durchgAbg), Farbe_Wert, z); Vor(z);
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
      Paar("FLG", "-Folge:", TxtFolge(), Farbe_Wert,
           "FRS", "|-Rueckfrage:", TxtFrageStufe(), Farbe_Wert, z); Vor(z);
      Paar("DEF", "-Defizit:", GeldV(-g_defizit),
           (g_defizit > 0.0 ? Farbe_Minus : Farbe_Wert),
           "ZIE", "|-Ziel:", GeldV(Maschine.ZielBetrag()), Farbe_Warnung, z); Vor(z);
      //--- Lots und Geld zusammen: 0.01/-50.00-$
      Paar("FLO", "-Schwebend:", StringConcatenate(
                  DoubleToString(Handel.OffeneLots(), 2), "/", GeldV(floating)),
           GeldFarbe(floating),
           "ZPL", "|-Zyklus:", GeldV(g_zyklusPL), GeldFarbe(g_zyklusPL), z); Vor(z);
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

      //--- Die Kennzahlen aus dem Manager-Sheet. Sie sagen, was ein
      //--- erfolgreicher Durchgang bringt - unabhaengig davon, auf
      //--- welcher Stufe der Treffer faellt.
      m_sichtbar = true;
      Sep("SEPZ", z, "SESSION TARGET", 4); z++;
      m_sichtbar = !g_zuBlock[4];
      Paar("CFI", "-Capital Final:", Geld(Leiter.CapitalFinal()), Farbe_Wert,
           "SLV", "|-Stop Loss:", StringConcatenate(Geld(Leiter.StopLossNiveau()),
                  Text_ModTrenner, "(", Proz(Schutz_KapitalStop_Pct, 0), ")"), Farbe_Minus, z); Vor(z);
      //--- Win Profit traegt den Prozentwert gleich mit. Account Gain
      //--- war bis V.11 dieselbe Zahl in einer eigenen Zeile.
      Paar("WPR", "-Win Profit:",
           StringConcatenate(GeldV(Leiter.SessionGewinn()), Text_ModTrenner,
                             "(", ProzV(Leiter.AccountGainPct()), ")"), Farbe_Plus,
           "MLL", "|-Max Loss:", IntegerToString(g_stufenN), Farbe_Minus, z); Vor(z);

      //--- DAILY GOALS aus dem Blatt. Dort steht "est." - der Account
      //--- Gain ist schlicht das Ziel selbst, nicht Sessions mal
      //--- Session-Gewinn. Genauso gerechnet, damit es uebereinstimmt.
      m_sichtbar = true;
      Sep("SEPT", z, "DAILY GOALS", 5); z++;
      m_sichtbar = !g_zuBlock[5];
      string zielTxt = (Tagesziel_Art == UNIT_PROZENT
                        ? ProzV(Tagesziel_Wert) : GeldV(Tagesziel_Wert));
      int sess = Leiter.TagesSessions();
      Paar("TZW", "-Profit Target:", zielTxt, Farbe_Wert,
           "TZS", "|-Sessions:", (sess > 0 ? IntegerToString(sess) : "-"),
           (sess > 0 ? Farbe_Warnung : Farbe_Wert), z); Vor(z);
      Paar("TZG", "-Account Gain:", ProzV(Leiter.TagesGainPct()), Farbe_Plus,
           "TZC", "|-Capital Final:", Geld(Leiter.TagesCapitalFinal()),
           Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP4", z, "", 6); z++;
      m_sichtbar = !g_zuBlock[6];

      //--- HIER beginnt der Knopfblock. Die Zeilennummer wird
      //--- gemerkt, statt sie fest einzutragen.
      m_zStufen = z;
      z = ZeileNachStufen();
      m_sichtbar = true;
      Sep("SEP5", z, "", 7); z++;
      m_sichtbar = !g_zuBlock[7];

      //--- Letzter Trade: Soll gegen Ist
      //--- "GEWONNEN/VERLOREN" darf erst stehen, wenn wirklich ein
      //--- Trade geschlossen wurde. g_letzteStufe wird schon beim
      //--- EROEFFNEN gesetzt - daran haengt es also nicht.
      bool hatErgebnis = (g_letztTicket > 0);
      string letzteTxt = "-";
      color  letzteFrb = Farbe_Wert;
      if(g_letzteStufe > 0)
        {
         letzteTxt = IntegerToString(g_letzteStufe);
         if(hatErgebnis)
           {
            letzteTxt = StringConcatenate(letzteTxt, Text_ModTrenner,
                        (g_letztGewonnen ? "GEWONNEN" : "VERLOREN"));
            letzteFrb = (g_letztGewonnen ? Farbe_Plus : Farbe_Minus);
           }
         else
            letzteTxt = StringConcatenate(letzteTxt, Text_ModTrenner, "laeuft");
        }
      Paar("LST", "-Letzte St.:", letzteTxt, letzteFrb,
           "LLT", "|-Lot:", DoubleToString(g_letztLots, 2), Farbe_Wert, z); Vor(z);
      //--- PLAN gegen ERGEBNIS.
      //---
      //--- Der Plan haengt davon ab, wie der Trade ausging:
      //---   Verlust -> die Stufe DARF g_letztSoll kosten, also -8.82
      //---   Gewinn  -> sie SOLL g_letztSoll * R bringen, also +17.64
      //---
      //--- Bis V.15 wurde auch ein Gewinn gegen den geplanten VERLUST
      //--- gerechnet. Dann stand bei einem glatten Treffer
      //--- "Abweichung +26.46" - eine Zahl, die nichts aussagt.
      //---
      //--- Wozu das gut ist: das Defizit wird in ECHTEM Geld gefuehrt.
      //--- Kostet ein Stop mehr als gerechnet, verschiebt das die
      //--- naechste Stufe. Hier sieht man, ob der Broker die Leiter
      //--- teurer macht, als sie geplant war.
      double soll = (g_letztGewonnen ? g_letztSoll * g_rWert : -g_letztSoll);
      Paar("LSO", Text_Plan, (hatErgebnis ? GeldV(soll) : "-"), Farbe_Wert,
           "LIS", Text_Ergebnis, (hatErgebnis ? GeldV(g_letztIst) : "-"),
           GeldFarbe(g_letztIst), z); Vor(z);
      double abw = g_letztIst - soll;
      Paar("ABW", Text_Abweichung, (hatErgebnis ? GeldV(abw) : "-"),
           GeldFarbe(abw), "", "", "", Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP6", z, "STATISTIK", 8); z++;
      m_sichtbar = !g_zuBlock[8];

      //--- Statistik
      Paar("TRD", "-Trades:", IntegerToString(g_anzTrades), Farbe_Wert,
           "WL", "|-W/L:", StringConcatenate(IntegerToString(g_anzWins), " / ",
                           IntegerToString(g_anzLoss)), Farbe_Wert, z); Vor(z);
      //--- SESSION PERFORMANCE aus dem Blatt: Treffer und Fehlschlaege
      //--- mit ihrem Anteil. Ohne Trades stehen dort Striche.
      double evG = 0.0, evV = 0.0;
      if(g_anzTrades > 0)
        {
         evG = g_anzWins * 100.0 / (double)g_anzTrades;
         evV = g_anzLoss * 100.0 / (double)g_anzTrades;
        }
      Paar("EVW", "-Events Won:", (g_anzTrades > 0
                  ? StringConcatenate(IntegerToString(g_anzWins), Text_ModTrenner, "(", Proz(evG, 0), ")")
                  : "-"), Farbe_Plus,
           "EVL", "|-Events Lost:", (g_anzTrades > 0
                  ? StringConcatenate(IntegerToString(g_anzLoss), Text_ModTrenner, "(", Proz(evV, 0), ")")
                  : "-"), Farbe_Minus, z); Vor(z);
      Paar("WR", "-Winrate:", Proz(Stats.Winrate()), Farbe_Wert,
           "PF", "|-P-Factor:", DoubleToString(Stats.ProfitFactor(), 2),
           (Stats.ProfitFactor() >= 1.0 ? Farbe_Plus : Farbe_Minus), z); Vor(z);
      Paar("DD", "-Max DD:", StringConcatenate(GeldV(-g_maxDD), Text_ModTrenner,
                             ProzV(-g_maxDDPct, 2)),
           (g_maxDD > 0.0 ? Farbe_Minus : Farbe_Wert),
           "SHP", "|-Sharpe:", DoubleToString(Stats.Sharpe(), 2), Farbe_Wert, z); Vor(z);
      //--- Der Rueckgang GERADE JETZT. Max DD sagt nur, wie schlimm es
      //--- einmal war - nicht, wie es im Moment steht.
      double ddJ = Stats.AktDrawdown();
      Paar("DDA", "-Akt. DD:", StringConcatenate(GeldV(-ddJ), Text_ModTrenner,
                              ProzV(-Stats.AktDrawdownPct(), 2)),
           (ddJ > 0.0 ? Farbe_Minus : Farbe_Wert),
           "PEK", "|-Hoechststand:", Geld(g_peakEquity), Farbe_Wert, z); Vor(z);
      Paar("TAG", "-Heute:", GeldV(g_tagPL), GeldFarbe(g_tagPL),
           "GES", "|-Gesamt:", GeldV(g_gesamtPL), GeldFarbe(g_gesamtPL), z); Vor(z);
      //--- Zeiten und Zaehler. On-Time ist die Laufzeit DIESER Sitzung.
      long lauf = (long)(TimeCurrent() - g_sitzStart);
      if(lauf < 0) lauf = 0;
      string laufTxt = StringConcatenate(IntegerToString((int)(lauf / 3600)), "h ",
                       IntegerToString((int)((lauf % 3600) / 60)), "m");
      Paar("EAS", "-EA-Start:", (g_eaStart > 0
                  ? TimeToString(g_eaStart, TIME_DATE | TIME_MINUTES) : "-"), Farbe_Wert,
           "ONT", "|-On-Time:", laufTxt, Farbe_Wert, z); Vor(z);
      Paar("SIP", "-Sitzung:", GeldV(g_sitzPL), GeldFarbe(g_sitzPL),
           "SIL", "|-Leitern:", StringConcatenate(IntegerToString(g_durchgAbg - g_leiternBeiStart),
                  " / ", IntegerToString(g_durchgAbg)), Farbe_Wert, z); Vor(z);
      m_sichtbar = true;
      Sep("SEP7", z); z++;

      //--- Statuszeile
      string st;
      color  stf;
      if(!Leiter.KapitalReicht())
        {
         //--- V.11 schrieb das so lang, dass "noetig" hinten abfiel.
         st = StringConcatenate("ACHTUNG: Stufe 1 = ", Geld(Leiter.Betrag(1)),
              ", mind. ", Geld(Leiter.MindestKapital()), " Kapital");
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
      Lab("HINT", X(), Y(z), "> " + st, stf); z++;

      //--- Ab hier die Aktionsknoepfe. Auch diese Zeile wird gemessen.
      m_zAktion = z;

      //--- Knoepfe auffrischen (Farbe der aktiven Stufe kann wechseln).
      //--- Erst JETZT, denn erst jetzt stehen beide Zeilennummern fest.
      BaueKnoepfe();

      //--- Und die Panelhoehe nachfuehren. Baue() setzt sie, bevor
      //--- Zeichne() gemessen hat - ohne diese Zeile bliebe der Rahmen
      //--- zu kurz, sobald unten eine Zeile dazukommt.
      string bgn = WW_PRE + "BG";
      if(ObjectFind(0, bgn) >= 0)
         ObjectSetInteger(0, bgn, OBJPROP_YSIZE, PanelHoehe());
     }

   //--- Panel wieder nach vorn holen, wenn Indikatoren daruebermalen.
   void HalteVorn()
     {
      if(!Dashboard_An || !Dashboard_ImmerVorn) return;
      if(TimeCurrent() - g_letzteVorn < Dashboard_VornSek) return;
      g_letzteVorn = TimeCurrent();

      int anz = ObjectsTotal(0, -1, -1);
      if(anz == g_letzteObjAnz) return;
      g_letzteObjAnz = anz;
      Baue();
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
   s = s + PZeile("Faktor", ZahlKurz(g_faktor, Dashboard_FaktorDez));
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
   s = s + PZeile("Waechter", Panel.TxtTPP());
   s = s + PZeile("Zyklus-Ende", Panel.TxtZyklusP());
   s = s + PZeile("Stufen-Folge", Panel.TxtFolgeP());
   s = s + PZeile("Stop-Loss", Panel.TxtSLP());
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
   s = s + "Slot 1 traegt die eingestellte, Slot 2 die naechsthoehere.|";
   s = s + "Slots_KapitalTeilen = true teilt das Kapital auf, das|";
   s = s + "GESAMTRISIKO bleibt damit gleich. Auf false bekommt JEDE|";
   s = s + "Leiter die volle Summe - bei drei Slots das Dreifache.|";
   s = s + "Mit SlotN_Richtung laesst sich eine Leiter auf eine Seite|";
   s = s + "festlegen: Slot 1 nur Long, Slot 2 nur Short. BUY und SELL|";
   s = s + "suchen dann von selbst den passenden freien Slot.|";
   s = s + "Der Knopf S1/2 unten schaltet um, welche Leiter das|";
   s = s + "Dashboard im Einzelnen zeigt.|";
   s = s + "|FREILAEUFER|";
   s = s + "Was nach dem Teil-Schluss stehen bleibt. Es zaehlt in Gesamt,|";
   s = s + "Tag und Statistik, aber NICHT in das Defizit des neuen|";
   s = s + "Durchgangs - sonst wuerde ein alter Rest die Leiter verfaelschen.|";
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
   if(Popup_2_Zeigen)
      ZeigePopup(titel + "Einstellungen-",
                 HilfeEinstellungen() + HilfeWarnungen(), (int)Popup_2_Stil);
   if(Popup_3_Zeigen)
      ZeigePopup(titel + "Modi-", HilfeModi(), (int)Popup_3_Stil);
  }

//==================================================================
//  RUECKFRAGEN
//==================================================================
bool Rueckfrage(bool an, string titel, string text)
  {
   if(!an) return true;
   //--- Im Tester und in der Optimierung gibt es keine Dialoge.
   if(IsTesting() || IsOptimization() || IsVisualMode()) return true;
   int a = MessageBox(text, titel, MB_YESNO | MB_ICONQUESTION);
   return (a == IDYES);
  }

//==================================================================
//  EREIGNISSE
//==================================================================
int OnInit()
  {
   g_sym    = Symbol();
   g_digits = (int)MarketInfo(g_sym, MODE_DIGITS);
   g_pip    = Sym.PipSize();

   if(StufenAnzahl < 2 || StufenAnzahl > WW_MAX_STUFEN)
      Print("[WW] Stufenzahl ausserhalb 2..", WW_MAX_STUFEN, " - wird begrenzt.");

   Leiter.Baue();
   Log.Oeffne();

   //--- Alle Slots auf Anfang, bevor gelesen wird.
   for(int sl = 0; sl < WW_MAX_SLOTS; sl++) SlotLeeren(sl);
   SlotLaden(0);

   //--- Vorgaben setzen, bevor der gespeicherte Stand sie ueberschreibt.
   g_emaAn  = EMA_An;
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

   Panel.Baue();
   EventSetTimer(1);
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
      PivotAufraeumen("EA wird vom Chart genommen");
   Zustand.Speichere();
   //--- Kennzeichen fuer die saubere Beendigung. Fehlt es beim naechsten
   //--- Start, gab es einen Abbruch - dann meldet der EA das.
   GlobalVariableSet(Zustand.KeyP("SAUBER"), 1.0);
   Indi.Raeume();
   Stats.MonatsBericht();
   Log.Schreib("WealthWarriors EA beendet (Grund " + IntegerToString(reason) + ")");
   Log.Schliesse();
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

   Indi.Zeichne();        // zeichnet nur bei neuer Kerze oder Umschalten
   Panel.Zeichne();
   Panel.HalteVorn();
   ChartRedraw();
  }

//--- Ein Takt fuer die GERADE GELADENE Leiter. Der Inhalt ist
//--- unveraendert der aus V.28 - er weiss nichts von Slots und muss es
//--- auch nicht: vor dem Aufruf liegt der richtige Stand in den
//--- globalen Variablen, danach wird er wieder weggesichert.
void TickSlot()
  {
   Handel.SammleOffene();
   Waechter.UebernimmNeue();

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
      else if(Waechter_ZyklusEndeBeiZiel && g_zyklusHatteVerlust && g_defizit <= 0.0)
        {
         //--- TEIL-SCHLUSS-FALL: Das Defizit ist gedeckt, es haengt aber
         //--- noch ein Rest im Markt. Der Durchgang ist damit gelaufen -
         //--- der Rest laeuft als Freilaeufer weiter.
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
      Zustand.Speichere();
     }

   g_freilaeufer = g_offeneAnz - Handel.LeiterAnzahl();
   Waechter.MerkeStand();
   Waechter.OvershootSchutz();
   Waechter.Profitwaechter();
   Waechter.SchutzGrenzen();

   //--- Ganz zum Schluss: vorgemerkte Order und selbsttaetiger
   //--- Einstieg. Erst muessen Buchhaltung und Schutzgrenzen durch
   //--- sein, sonst koennte der EA in eine gerade gezogene Notbremse
   //--- hinein eine neue Position eroeffnen.
   PruefeWarteschlange();
   PruefeAutomatik();
   PivotPflege();
  }

void OnTick()
  {
   if(!g_initOK) return;

   //--- Kontoweite Dinge einmal, nicht je Slot.
   Waechter.PruefeTagesWechsel();
   Stats.PflegeDrawdown();

   //--- Jede Leiter der Reihe nach. SlotWechsel sichert den alten
   //--- Stand weg und holt den neuen herein.
   int anz = SlotsAktiv();
   for(int s = 0; s < anz; s++)
     {
      SlotWechsel(s);
      TickSlot();
     }

   //--- Zum Schluss den Slot laden, den das Dashboard zeigt.
   if(g_slotAnzeige >= anz) g_slotAnzeige = 0;
   SlotWechsel(g_slotAnzeige);
  }

//==================================================================
//  KNOPFDRUCK
//==================================================================
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK) return;
   if(StringFind(sparam, WW_PRE) != 0) return;

   //--- Der Knopf darf nicht gedrueckt stehenbleiben.
   ObjectSetInteger(0, sparam, OBJPROP_STATE, false);

   string knopf = StringSubstr(sparam, StringLen(WW_PRE));

   //--- Schalter an den Trennlinien: Z0 bis Z8. Genau zwei Zeichen,
   //--- damit ZYK, ZIE und ZPL nicht mit hineinfallen.
   if(StringLen(knopf) == 2 && StringSubstr(knopf, 0, 1) == "Z")
     {
      int blk = (int)StringToInteger(StringSubstr(knopf, 1));
      if(blk >= 0 && blk < WW_BLOECKE)
        {
         g_zuBlock[blk] = !g_zuBlock[blk];
         Zustand.Speichere();
         //--- Neu aufbauen, damit der Rahmen mitwaechst oder schrumpft.
         Panel.Baue();
         ChartRedraw();
         return;
        }
     }

   //--- Umschalter der angezeigten Leiter.
   if(knopf == "SLOT")
     {
      int anzS = SlotsAktiv();
      if(anzS > 1)
        {
         g_slotAnzeige = (g_slotAnzeige + 1) % anzS;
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
            string letzte = (g_letzteStufe > 0
               ? StringConcatenate(IntegerToString(g_letzteStufe), "  (",
                 (g_letztGewonnen ? "gewonnen" : "verloren"), ", ",
                 DoubleToString(g_letztIst, 2), ")")
               : "noch keine");
            string vielfach = "";
            if(risLog > 0.0 && risNeu > risLog)
               vielfach = StringConcatenate("\n\nDas ist ",
                          DoubleToString(risNeu / risLog, 1),
                          "x mehr Risiko als die logische Stufe.");

            string text = StringConcatenate(
               "Stufe ", IntegerToString(nr), " aktivieren?\n\n",
               "Letzte Stufe:   ", letzte, "\n",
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

      //--- Welcher Slot nimmt den Einstieg? Erst danach wird gerechnet,
      //--- denn Stufe und Defizit gehoeren zu DIESEM Slot.
      if(HandelsModus == TM_MANUELL && !g_pause &&
         g_warteTyp < 0 && !PivotLaeuft() && g_pvWunsch < 0)
        {
         int ziel = SlotFuerEinstieg(kauf ? OP_BUY : OP_SELL);
         if(ziel < 0)
           {
            g_hinweis      = StringConcatenate("kein freier Slot fuer ",
                             (kauf ? "Long" : "Short"));
            g_hinweisFarbe = Farbe_Warnung;
            Panel.Zeichne(); ChartRedraw();
            return;
           }
         SlotWechsel(ziel);
         g_slotAnzeige = ziel;
        }

      if(g_warteTyp >= 0)
        {
         //--- Es liegt schon eine Vormerkung. Ein zweiter Druck nimmt
         //--- sie zurueck, statt eine zweite daraufzusetzen.
         WarteAbbrechen("von Hand zurueckgenommen");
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

         string text = StringConcatenate(
            (kauf ? "KAUFEN" : "VERKAUFEN"), " auf ", g_sym, "?\n\n",
            "Stufe:   ", IntegerToString(g_aktStufe), " / ", IntegerToString(g_stufenN), "\n",
            "Risiko:  ", DoubleToString(betrag, 2), " ", AccountCurrency(), "\n",
            "Lots:    ", DoubleToString(lots, 2), "\n",
            "SL:      ", DoubleToString(slTmp / Sym.PipSize(), 1), " Pips\n",
            "TP:      ", DoubleToString(Markt.TP_Distanz(slTmp) / Sym.PipSize(), 1), " Pips\n",
            "Defizit: ", DoubleToString(g_defizit, 2));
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

         if(Rueckfrage((kauf ? Frage_Buy : Frage_Sell),
                       (kauf ? "Kauf bestaetigen" : "Verkauf bestaetigen"), text))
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
      if(knopf == "K_ON")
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
         Handel.SammleOffene();
         if(g_offeneAnz <= 0)
           {
            g_hinweis      = "keine eigene Position offen";
            g_hinweisFarbe = Farbe_Warnung;
           }
         else if(Rueckfrage(Frage_CloseAll, "Alles schliessen",
              StringConcatenate("Alle ", IntegerToString(g_offeneAnz),
              " Position(en) dieses EA schliessen?\n\nLots gesamt: ",
              DoubleToString(Handel.OffeneLots(), 2), "\nSchwebend:   ",
              DoubleToString(Handel.FloatingPL(), 2), " ", AccountCurrency())))
           {
            int nx = Handel.SchliesseAlle("Kopfknopf X");
            g_hinweis      = StringConcatenate(IntegerToString(nx), " Position(en) geschlossen");
            g_hinweisFarbe = Farbe_Warnung;
           }
        }
      else if(knopf == "K_MIN")
        {
         g_minimiert = !g_minimiert;
         if(g_minimiert) Panel.RaeumeInhalt();
        }
      else if(knopf == "K_EMA")
        {
         if(Rueckfrage(Frage_Kopf_EMA, "EMA-Linie",
              (g_emaAn ? "EMA-Linie ausblenden?" : "EMA-Linie einblenden?")))
           {
            g_emaAn = !g_emaAn;
            Indi.Zeichne(true);
            g_hinweis = (g_emaAn ? "EMA-Linie an" : "EMA-Linie aus");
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
            g_hinweis = (g_vwapAn ? "VWAP-Linie an" : "VWAP-Linie aus");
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
      string neu = (HandelsModus == TM_MANUELL ? ModTxt(2, "AUTOMATIK") : ModTxt(1, "MANUELL"));
      if(Rueckfrage(Frage_Modus, "Handelsmodus",
           "Handelsmodus umschalten auf:\n" + neu + " ?"))
        {
         HandelsModus = (HandelsModus == TM_MANUELL ? TM_AUTO : TM_MANUELL);
         //--- Frisch auf AUTOMATIK: nicht mitten in der laufenden Kerze
         //--- sofort einsteigen, sondern die Sperre neu anlaufen lassen.
         if(HandelsModus == TM_AUTO) SetzeKerzenSperre();
         g_hinweis      = "Handelsmodus: " + neu;
         g_hinweisFarbe = Farbe_Warnung;
         Log.Schreib(g_hinweis);
         Zustand.Speichere();
        }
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
      Handel.SammleOffene();
      if(g_offeneAnz <= 0)
        {
         g_hinweis      = "keine eigene Position offen";
         g_hinweisFarbe = Farbe_Warnung;
        }
      else if(Rueckfrage(Frage_CloseAll, "Alles schliessen",
           StringConcatenate("Alle ", IntegerToString(g_offeneAnz),
           " Position(en) dieses EA schliessen?\n\nLots gesamt: ",
           DoubleToString(Handel.OffeneLots(), 2), "\nSchwebend:   ",
           DoubleToString(Handel.FloatingPL(), 2), " ", AccountCurrency())))
        {
         PivotAufraeumen("Knopf CLOSE");
         int n = Handel.SchliesseAlle("Knopf CLOSE");
         g_hinweis      = StringConcatenate(IntegerToString(n), " Position(en) geschlossen");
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
      else
        {
         Log.Schreib(StringConcatenate("Stufe von Hand zurueckgesetzt: ",
                     IntegerToString(g_aktStufe), " -> ", IntegerToString(g_logischeStufe)));
         g_aktStufe     = g_logischeStufe;
         g_hinweis      = StringConcatenate("zurueck auf die logische Stufe ",
                          IntegerToString(g_logischeStufe));
         g_hinweisFarbe = Farbe_Plus;
         Zustand.Speichere();
        }
     }
   else if(knopf == "RESET")
     {
      if(Rueckfrage(Frage_Reset, "Zuruecksetzen",
           "Leiter komplett zuruecksetzen?\n\n"
           "Stufe, Durchgang, Defizit und Statistik\n"
           "werden auf Anfang gestellt.\n"
           "Offene Positionen bleiben unberuehrt."))
        {
         g_aktStufe    = 1;
         g_letzteStufe = 0;
         g_durchgang   = 1;
         g_durchgAbg   = 0;
         g_defizit     = 0.0;
         g_zyklusPL    = 0.0;
         g_gesamtPL    = 0.0;
         g_tagPL       = 0.0;
         g_verlusteSerie = 0;
         g_zyklusHatteVerlust = false;
         g_zyklusTrades = 0;
         g_logischeStufe = 1;
         g_pause       = false;
         g_pauseGrund  = "";
         g_anzTrades   = 0; g_anzWins = 0; g_anzLoss = 0;
         g_summeGewinn = 0.0; g_summeVerlust = 0.0;
         g_maxDD       = 0.0; g_maxDDPct = 0.0;
         g_startBalance= AccountBalance();
         g_peakEquity  = Stats.DDBasis();
         g_histAnz     = 0; g_histKopf = 0;
         g_letztSoll   = 0.0; g_letztIst = 0.0; g_letztLots = 0.0;
         g_letztTicket = 0;   g_letztGewonnen = false;
         g_warteTyp    = -1;  g_warteSeit = 0;
         PivotAufraeumen("RESET");
         //--- Auch die anderen Leitern zuruecksetzen.
         int merkR = g_slotAkt;
         for(int sr = 0; sr < SlotsAktiv(); sr++)
           {
            if(sr == merkR) continue;
            SlotWechsel(sr);
            PivotAufraeumen("RESET");
            SlotLeeren(sr);
           }
         SlotWechsel(merkR);
         g_letzteRichtung = OP_BUY;
         g_autoAbKerze = 0;

         Zustand.Loesche();
         Leiter.Baue();
         Zustand.Speichere();
         g_hinweis      = "zurueckgesetzt";
         g_hinweisFarbe = Farbe_Plus;
         Log.Schreib("RESET ausgefuehrt");
        }
     }

   Panel.Baue();
   ChartRedraw();
  }
//+------------------------------------------------------------------+
