#set page(
  paper: "a4",
  margin: (x: 2.5cm, top: 2.2cm, bottom: 2.0cm),
  header: align(right)[
    #text(size: 9pt, fill: luma(100))[Martin Žůrek, 2026]
  ],
)

#set text(
  font: "Times New Roman",
  size: 11pt,
  lang: "cs",
)

#set par(
  justify: true,
  leading: 0.75em,
)

#show figure.caption: set text(size: 9pt)

#align(center)[
  #text(size: 15pt, weight: "bold")[Identifikace bezdrátových zařízení pomocí radiofrekvenčních otisků]

  #v(10pt)

  #text(size: 10pt, fill: luma(80))[Progress report č. 1 – stav k 18. 10. 2026]
]

#v(10pt)

== Co jsem měřil

První měření proběhlo v *bezodrazové komoře* a sloužilo jako *proof of concept* celého záznamového řetězce. Měřil jsem dvě velmi odlišná zařízení: *bezdrátový zvonek* (originální vysílač) a *Flipper Zero* s nahraným kódem zvonku. Chtěl jsem zjistit, jestli se za ideálních podmínek dá originál od kopie rozeznat jen podle signálu, respektive jeho dílčích charakteristik. Signál jsem zachytával pomocí USRP N210 s deskou WBX na 433,92 MHz, se vzorkováním 2,5 MS/s a gainem 30 dB. Použil jsem směrovou anténu z komory, menší anténu jsem pro chybějící SMA adaptéry nemohl nepoužít. Díky rozlišení (0,4 µs na vzorek) jsem zachytil i přechodový děj při zapnutí vysílače (viz obrázek 2).

Ve zkratce: jedno měření tvořilo *8 stisků po 3,5 s* ve vzdálenosti 100 cm (5 záznamů od každého zařízení) a 200 cm (3 záznamy), k tomu čtyři desetisekundové záznamy samotného šumu před měřeními a po nich. Dohromady mám *16 použitelných záznamů* (asi 5 GB) a *128 vysílání*, 64 od zvonku a 64 od Flipperu. Jeden záznam Flipperu byl prázdný, protože jsem nestihl být včas v komoře. Aplikace ho po označení za neplatný správně vyřadila a já meření zopakoval. Hlavně jsem si ale *nacvičil celý postup* a odhalil slabá místa záznamového řetězce. Vyzkoušel jsem automatické nastavení gainu a došel jsem k závěru, že potřebuji *zvukovou signalizaci* před měřením a po něm, abych se v jeho průběhu snadno orientoval i bez vizuální kontroly displeje notebooku. Zapůjčený klíček od auta jsem zatím neměřil. Použiji ho jako originální zdroj kódu pro naprogramování univerzálních klíčků a pro kopii do Flipperu, takže budou k dispozici *tři kategorie*: originální klíček, univerzální klíčky s kopií a Flipper Zero s kopií.

== Naměřená data

#figure(
  image("fig_p01_priznaky.pdf", width: 78%),
  caption: [Zvonek (modře) a Flipper (oranžově): (a) nosná a časování, (b) přechodový děj při zapnutí pulzu, (c) SNR podle vzdálenosti.],
)

Zařízení se liší už délkou vysílání: *zvonek opakuje kód asi 1,6 s* (zhruba 900 pulzů), zatímco *Flipper vysílá jen asi 0,13 s* (zhruba 80 pulzů). Nejvýraznější rozdíl je v *odchylce nosné frekvence (CFO)*, tedy v tom, o kolik se skutečná nosná frekvence vysílače liší od frekvence, na kterou je přijímač naladěn (433,92 MHz). Zvonek leží kolem 3,92 kHz (asi 9 ppm), Flipper kolem 7,12 kHz (asi 16 ppm) a rozptyl uvnitř jednoho zařízení jsou jen desítky Hz, takže se oba shluky vůbec nepřekrývají (viz Obrázek 1). Naměřená hodnota zahrnuje i chybu oscilátoru SDR, ta je ale pro obě zařízení stejná, takže rozdíl pochází z vysílačů. Liší se i časování kódu: krátký pulz trvá u zvonku 344 µs a u Flipperu 329 µs. Flipper je přitom mnohem stabilnější (rozptyl 0,1 µs oproti 2 µs), což pravděpodobně odpovídá digitálně generovanému kódu oproti jednoduššímu oscilátoru zvonku.

Zajímavý je také *přechodový děj při zapnutí vysílače* (obrázek 2). Zvonek má pomalý náběh obálky (10–90 %) asi *11 µs* a frekvence se při zapnutí přechodně posune o několik kHz (v průměru asi −5 kHz oproti ustálené hodnotě). Flipper nabíhá za asi *1,3 µs* a posun je malý a opačným směrem (asi +2 kHz). Náběh Flipperu už je ale blízko rozlišení měření (jen několik vzorků), proto ho beru spíše orientačně. SNR vyšlo asi *38 dB u zvonku a 30 dB u Flipperu*. Vzdálenost 100 a 200 cm měla na SNR i na příznaky jen malý vliv, což mě překvapilo, protože útlum ve volném prostoru by měl být zhruba 6 dB. Může to souviset s polohou ruky při stisku, ověřím to při dalším měření.

#figure(
  image("fig_p01_nabeh.pdf", width: 70%),
  caption: [Průměrný náběh pulzu (čára) a rozptyl přes všechna vysílání (pás).],
)

== Výsledky predikčních modelů

Zkoušel jsem tři modely: *SVM* (s jádrem RBF) a *Random Forest* nad 12 příznaky popisujícími vysílač a časování kódu a *neuronovou síť* nad surovým náběhem pulzu (amplituda a frekvence). Vyhodnocoval jsem *křížovou validací po celých záznamech*, takže model testuji vždy na záznamech, které při tréninku neviděl, a nemůže si tak zapamatovat konkrétní stisk. *Všechny tři modely dosáhly 100% přesnosti* (128 ze 128 vysílání, 16 ze 16 záznamů). U SVM a Random Forest jsem navíc zkusil trénink na 100 cm a test na 200 cm a naopak. Vyšlo *100 %*, jen SVM natrénovaný na 200 cm a testovaný na 100 cm dal 98,7 %. Přesnost zůstala 100 % i s jediným příznakem, třeba jen CFO.

Takto dobré výsledky nejsou překvapivé: *rozdíl mezi zařízeními je mnohem větší než rozptyl uvnitř jednoho zařízení*, středy tříd jsou u CFO od sebe vzdálené zhruba 55 směrodatných odchylek. Porovnával jsem totiž dvě zcela odlišné konstrukce (jednoduchý zvonek a Flipper s vlastním vysílacím čipem), ne dva kusy stejného modelu. Navíc jsou jen dvě třídy a málo dat z jednoho dne se stejným uspořádáním, takže se modely mohly naučit i podmínky tohoto jednoho měření.

*Z výsledků jsem i přesto nadšený.* Uvědomuji si, že úloha byla snadná, protože zařízení jsou úplně odlišná, komora odstranila šum a jednalo se o binární klasifikaci. Z naměřených dat lze přesto odhadnout, že signály z komory půjde od sebe spolehlivě rozlišit, ale mimo komoru budou rozdíly pravděpodobně menší. Kvůli ceně SDR vybavení se to na osobní segment pravděpodobně aplikovat nepodaří, ale pro *komerční a hlavně průmyslový IoT segment* mají tyto předběžné výsledky potenciál pro další výzkum.

== Omezení a co se bude zkoumat dál

Hlavní omezení je, že *klíčky zatím stále nemám*, takže mám jen dvě zařízení a jednu měřicí session. Rozdíly mezi kusy *stejného modelu* budou nejspíš výrazně menší než mezi zvonkem a Flipperem a právě to je hlavní otázka celé práce. Dále chci zjistit, jak výsledky ovlivní *reálné prostředí* (horší SNR, teplota, napětí baterie, poloha vysílače), jak se chovají klíče od auta z jedné výrobní šarže a jestli Flipper dokáže napodobit i stabilitu oscilátoru.

== Plán na dalších 14 dní

Jako první objednám *univerzální klíčky*. Kvůli času vedoucího a dopravě se ale v následujících 14 dnech do laboratoře nejspíš nedostanu, proto se soustředím na *desktopovou aplikaci v Pythonu* (s využitím CustomTkinter). Dokončím přepis současného jupyter notebooku do jedné platformy pro *měření, vyhodnocení, trénink modelů i správu záloh*. Chci hlavně rozšířit automatická doporučení (např. gain nebo vzdálenost), přidat *zvukové signály, abych mohl měřit sám*, a zlepšit přehlednost rozhraní. Už mám koncept desktopové aplikace a také mám z posledního měření podrobný automatizovaný deník měření s časovými značkami a metadaty záznamů. Tuto funkcionalitu chci zachovat a dále rozvíjet jako další potenciální zdroj dat pro predikční algoritmy.

#pagebreak()

#align(center)[
  #text(size: 10pt, fill: luma(80))[Progress report č. 2 – stav k 1. 11. 2026]
]

#v(10pt)

== Přechod z Jupyter Notebooku na aplikaci v Pythonu

Od minulého reportu jsem celý měřicí postup převedl z Jupyter Notebooku do desktopové aplikace v Pythonu s rozhraním v CustomTkinter. Aplikace je rozdělená do tří vrstev: *jádro bez GUI* (nastavení, ovládání SDR, záznam, plán měření, ukládání, zpracování signálu a zálohy), *analýza* (příznaky, přehledy, grafy, export) a *modely* (klasifikátory), nad tím je samotné rozhraní se záložkami. Při přepisu jsem zachoval stejné klíče metadat jako v notebooku, takže *data z prvního měření v komoře lze načíst a analyzovat společně s novými*. Bez připojeného USRP běží aplikace v testovacím režimu se simulátorem, takže ji mohu vyvíjet a ladit na notebooku (screenshoty níže jsou právě z něj).

== Jak funguje celý řetězec

1. *Příprava* – aplikace sama najde a ověří funkcionalitu USRP krátkým testovacím příjmem. Poté změří každé zařízení a z naměřeného SNR a špičky ADC *spočítá doporučený gain* (viz obrázek 3).

#figure(
  image("fig_p02_priprava.png", width: 70%),
  caption: [Záložka Příprava: postup, kontrola spektra a zařízení a hodnoty měření.],
)

2. *Měření* – záznam se řídí *plánem měření*, který hlídá, co už je hotovo a kolik zbývá času a místa na disku. Stisky se řídí odpočtem a *zvukovými signály*, takže mohu měřit sám bez pohledu na displej (viz obrázek 4). Záznam lze ihned zneplatnit nebo přijmout a doplnit poznámkou.

#figure(
  image("fig_p02_mereni.png", width: 70%),
  caption: [Záložka Měření: plán po blocích a průběh záznamu s odpočtem stisků.],
)


3. *Ukládání* – záznam se zapisuje na disk ve formátu SigMF (IQ vzorky a JSON metadata) *ještě před analýzou*, takže chyba ve zpracování ani v grafech o záznam nepřipraví. Zároveň se vede automatický deník měření a každý záznam dostane automatizovaný verdikt kvality.
4. *Příznaky a Data* – z každého záznamu se vyhodnotí vysílání (nosná a CFO, časování pulzů, přechodový děj, SNR), vytvoří se přehledy a grafy, lze porovnávat více session (např. laboratoř a komora) a exportovat tabulky s kontrolními součty. Součástí je i záloha celé session.
5. *Modely* – natrénuje a vyhodnotí SVM, Random Forest a neuronovou síť *křížovou validací po celých záznamech*, jako u prvního měření. Navíc lze rozpoznat uložený záznam nebo provést *živý test*, kdy zařízení stisknu a aplikace rovnou ukáže pravděpodobnost pro každou třídu (viz obrázek 5).

#figure(
  image("fig_p02_modely.png", width: 70%),
  caption: [Záložka Modely: trénink, rozpoznání uloženého záznamu a živý test (simulovaná data).],
)

== Plán na dalších 14 dní

Pokud vše půjde podle plánu, klíčky by měly přijít 6. 11., takže v příštím týdnu by mělo proběhnout první reálné měření s novou aplikací. Ověřím při něm její funkčnost a získám první představu o charakteristikách signálů jednotlivých klíčků. Podle nich dále upřesním cíl práce: zda budu klasifikovat pouze kategorie zařízení (flipper vs. klíčky), nebo rozeznávat i jednotlivé kusy mezi sebou.

#pagebreak()

#align(center)[
  #text(size: 10pt, fill: luma(80))[Progress report č. 3 – stav k 24. 11. 2026]
]

#v(6pt)

== Změny v aplikaci

- *Přijímače:* každý přijímač má vlastní předvolbu a data z různých přijímačů se nemíchají.
- *Datová integrita:* záznam se ukládá jako SigMF se SHA-256, nikdy se nemaže, jen se označí; zálohy jsou ZIP s kontrolním součtem a každý běh uloží otisk zdrojových kódů, dat a nastavení.
- *Plán měření a session:* zamčená konfigurace příjmu, plán s kotvami (slouží pro definování míry driftu - v mém případě je nejpřesnější zařízení Flipper) a střídáním pořadí bloků mezi session, automatický verdikt kvality každého záznamu.
- *Příznaky:* výchozí je kompaktní sada 12 skalárních příznaků (hrany, stabilita, nosná, časování); profily náběhu, kmitočtu a doběhu jsou vypnuté.
- *Modely:* dvanáct modelů M1–M12. Každý model vyhodnotí stisk jako DŮVĚRYHODNÉ (splní přísný práh), PODOBNÉ (jen volný práh, nelze garantovat) nebo NEDŮVĚRYHODNÉ; práh se kalibruje i na simulovaných neznámých zařízeních. *M4–M6 jsem vypnul* (SVM, jednotřídní SVM a MiniRocket), zbylých devět je aktivních.
- *Vyhodnocení:* T1 (trénink na jiných session než test), zmrazení konfigurace před každou novou session a deník experimentů. Živé testy hodnotí zmrazený model, který je neviděl („prospektivně“).

== Data a způsob testování

Mám *pět session* (S01–S05, byt, NESDR 2,4 MS/s, 100 cm, obě ruce, 12 zařízení, 192 stisků na session) a *97 prospektivních živých testů* (S02 12, S03 12, S04 37, S05 36). *V reportu uvádím jen prospektivní výsledky:* každou session testuji živými testy modelu, který byl zmrazen před ní a natrénován jen na dřívějších session. S02 testuje model ze S01, S03 model ze S01–S02, S04 ze S01–S03 a *S05 ze S01–S04*. Správné ID počítám jen tehdy, když je stisk vyhodnocen jako DŮVĚRYHODNÉ a model trefil zařízení. Modely natrénované i na testované session (optimistické výsledky) neuvádím. Všech 12 zařízení bylo v tréninku, žádné nebylo neregistrované.

== Výsledky 12 modelů na pěti session

#figure(
  image("fig_p03_zmrazene.pdf", width: 100%),
  caption: [(a) Správné ID s verdiktem DŮVĚRYHODNÉ u živých testů každé session; v závorce session použité k tréninku zmrazeného modelu (modře aktivní modely, šedě vypnuté M4–M6). (b) Rozhodnutí modelů v S05 (36 testů) s 95% intervalem Clopper–Pearson.],
) <fig-zmrazene>

*V S05 vychází nejlépe M12 (34 z 36, 94 %), za ním M9 a M10 (33 z 36, 92 %), M3 a M7 (32 z 36, 89 %), M2 (86 %) a nejhůře M1, M8 a M11 (29 z 36, 81 %)*, kde náhoda dává 8 % (@fig-zmrazene). M4–M6 byly při zmrazení vypnuté, proto v S05 nemají výsledek. Jiné zařízení jako DŮVĚRYHODNÉ určil jediný test u M1, M7, M8 a M11, všechny ostatní chyby jsou NEDŮVĚRYHODNÉ (nebo PODOBNÉ) vlastní zařízení. Intervaly jsou široké (±10–15 bodů).

*Dlouhodobý trend s přibývajícími daty:* z jedné session (S02) jsou všechny modely pod 50 %, při čtyřech session (S05) 81–94 %. Nejrychleji rostou boosting M2 (50 → 58 → 76 → 86 %) a M7 (42 → 58 → 81 → 89 %), stromové modely M3, M10 a M12 se drží kolem 90 % (M12 89 → 94 %). Mahalanobisovy modely M1, M8 a M11 jsou od S04 ploché na 70–81 % (M8 skočil v S03 na 92 % a pak kolísal). *M9 jako jediný mírně klesá (100 → 97 → 92 %)*, v rámci intervalů. Vypnuté M4–M6 zůstaly ploché a nízké (59, 43 a 30 % v S04). Přírůstek ze čtvrté session je menší než ze třetí.

#figure(
  image("fig_p03_souhrn.pdf", width: 94%),
  caption: [Souhrn prospektivních výsledků S03–S05 podle modelů: kosočtverec je souhrn s 95% intervalem, značky jsou výsledky jednotlivých session (M11 a M12 od S04, vypnuté M4–M6 jen S03–S04).],
) <fig-souhrn>

Po sečtení S03–S05 (85 testů) je *M9 nejlepší s 95 % (81 z 85, interval 88–99 %)*, M12 92 %, M10 89 %, M3 88 %, M7 81 %, M2, M8 a M11 78 % a M1 76 %; vypnuté M4 59 %, M5 45 % a M6 29 % (@fig-souhrn). M9 je prokazatelně lepší než M1, M2, M8 a M11, od M3, M10 a M12 se neliší.

#let tc(x) = text(size: 8pt)[#x]
#figure(
  table(
    columns: (auto, 1fr, auto, auto, auto, auto, auto, auto, auto),
    align: (left, left, center, center, center, center, center, center, center),
    inset: 3.5pt,
    stroke: 0.4pt + luma(160),
    tc[*Model*], tc[*Typ*], tc[*Stav*], tc[*S03*], tc[*S04*], tc[*S05*], tc[*souhrn S03–S05*], tc[*T1 ID*], tc[*neznámé není DŮVĚR.*],
    tc[M1], tc[Mahalanobis], tc[aktivní], tc[75 %], tc[73 %], tc[81 %], tc[76 %], tc[86 %], tc[65 %],
    tc[M2], tc[boosting], tc[aktivní], tc[58 %], tc[76 %], tc[86 %], tc[78 %], tc[77 %], tc[89 %],
    tc[M3], tc[Extra Trees], tc[aktivní], tc[83 %], tc[89 %], tc[89 %], tc[88 %], tc[90 %], tc[96 %],
    tc[M4], tc[SVM (RBF)], tc[neaktivní], tc[58 %], tc[59 %], tc[–], tc[59 %\*], tc[49 %\*], tc[87 %\*],
    tc[M5], tc[jednotřídní SVM], tc[neaktivní], tc[50 %], tc[43 %], tc[–], tc[45 %\*], tc[57 %\*], tc[76 %\*],
    tc[M6], tc[MiniRocket + ridge], tc[neaktivní], tc[25 %], tc[30 %], tc[–], tc[29 %\*], tc[30 %\*], tc[77 %\*],
    tc[M7], tc[řetězec boosting], tc[aktivní], tc[58 %], tc[81 %], tc[89 %], tc[81 %], tc[78 %], tc[81 %],
    tc[M8], tc[Mahalanobis → SVM], tc[aktivní], tc[92 %], tc[70 %], tc[81 %], tc[78 %], tc[87 %], tc[64 %],
    tc[M9], tc[Extra Trees + LDA], tc[aktivní], tc[100 %], tc[97 %], tc[92 %], tc[95 %], tc[89 %], tc[91 %],
    tc[M10], tc[Random Forest], tc[aktivní], tc[83 %], tc[89 %], tc[92 %], tc[89 %], tc[88 %], tc[87 %],
    tc[M11], tc[Mahalanobis → Extra Trees], tc[aktivní], tc[–], tc[76 %], tc[81 %], tc[78 %], tc[90 %], tc[59 %],
    tc[M12], tc[řetězec Extra Trees], tc[aktivní], tc[–], tc[89 %], tc[94 %], tc[92 %], tc[91 %], tc[91 %],
  ),
  caption: [Přehled modelů. S03–S05 jsou prospektivní výsledky zmrazeného modelu (správné ID a DŮVĚRYHODNÉ), T1 ID je ID open-set v T1 (S01–S04), „neznámé není DŮVĚR.“ je podíl testů zařízení vynechaného z tréninku, které není DŮVĚRYHODNÉ. M11 a M12 vznikly až před S04, hvězdička u M4–M6 značí výsledky původního nastavení (S01–S04), kdy byly ještě zapnuté.],
)

== Vývoj s přibývajícími daty

#figure(
  image("fig_p03_pred_po.pdf", width: 100%),
  caption: [Vývoj T1 s počtem session v tréninku (zmrazení před S03, S04, po S04 a před S05 s upraveným nastavením modelů): (a) ID open-set, (b) FRR, (c) podíl testů vynechaného zařízení, které není DŮVĚRYHODNÉ.],
) <fig-pred-po>

S každou session roste i T1 (@fig-pred-po): M9 73 → 86 → 90 %, M3 74 → 84 → 92 %, M1 36 → 72 → 86 % a M2 44 → 58 → 70 %. FRR klesá současně (M9 26 → 13 → 9 %, M1 61 → 27 → 14 %) a podíl neznámých zařízení, která nejsou DŮVĚRYHODNÉ, vzrostl u M9 z 58 na 91 %. Poslední bod je stejná data, ale upravené nastavení modelů: *boosting M2 a M7 se zlepšil o 7 bodů* (70 → 77 %, 71 → 78 %) a FRR klesl o 7 bodů, M3, M9 a M12 jsou o 1–2 body níž a M1 a M8 beze změny. Úpravu nelze číst izolovaně: v S05 se M1 a M8 (stejné nastavení) zlepšily z 73 a 70 % na 81 %, takže S05 byla zřejmě snazší nebo je to vliv jedné další session, ne parametrů.

#figure(
  image("fig_p03_zarizeni.pdf", width: 92%),
  caption: [S05: podíl testů se správným ID a verdiktem DŮVĚRYHODNÉ podle zařízení a modelu (3 testy na zařízení); M4–M6 byly vypnuté.],
) <fig-zarizeni-s05>

Podle zařízení (@fig-zarizeni-s05): D00 (originál) a D11 (Flipper) poznaly všechny modely, D07, D08 a D10 také. Chyby jsou soustředěné u univerzálních klíčků D04, D06 a D09: D04 mají všechny modely na 67 %, u D06 M3 jen na 33 % a M7 na 100 % (ostatní 67 %), u D09 jen M12 na 100 %. Boosting M2 a M7 selhává navíc u D02 a D03 a Mahalanobisovy modely M1, M8 a M11 i u D01 a D05.

== Neznámé zařízení a příznaky

#figure(
  image("fig_p03_odmitani.pdf", width: 94%),
  caption: [(a) Prospektivní ID S03–S05 a podíl testů vynechaného zařízení, které není DŮVĚRYHODNÉ (75 živých testů; M4–M6 původní nastavení). (b) Změna T1 ID a tohoto podílu po úpravě nastavení modelů, trénink S01–S04.],
) <fig-odmitani>

*Žádné zařízení jsem zatím neoznačil jako neregistrované*, neznámé zařízení jsem proto simuloval výpočtem: model se natrénuje bez jednoho zařízení a jeho živý test nemá být DŮVĚRYHODNÝ. Jako DŮVĚRYHODNÉ se nepřijme *96 % u M3, 91 % u M9 a M12, 89 % u M2, 87 % u M10 a 81 % u M7*, ale jen 59–65 % u Mahalanobisových modelů M1, M8 a M11 (@fig-odmitani a). Po úpravě nastavení (b) vzrostlo toto číslo u M2 z 67 na 89 % a u M3 z 85 na 96 %, u M7 kleslo z 91 na 81 %.

#figure(
  image("fig_p03_sady_priznaku.pdf", width: 68%),
  caption: [T1: ID open-set podle sady příznaků, průměr devíti aktivních modelů, původní a nové nastavení modelů.],
) <fig-sady-priznaku>

Závěr o příznacích se nezměnil (@fig-sady-priznaku): *nosná a časování jsou nepostradatelné* (bez nosné −15 bodů, bez časování −9), *náběh, kmitočet i doběh škodí* (všech 67 příznaků 73 % proti 86 %) a *stabilita nic nepřidává* (87 % bez ní). Nosná je ověřená jen na jednom přijímači.

== Omezení

Tak dobré výsledky jsou dojista dosaženy i díky *fixní vzdálenosti 100 cm* a díky tomu, že *všech 12 zařízení bylo v tréninku registrováno*. Ostatní podmínky jsou realistické (byt, střídání rukou, levnější NESDR, 12 zařízení se stejným kódem). Trend je dobrý, ale 36 testů na session dává intervaly ±10–15 bodů a vše je z jednoho přijímače, takže jsou výsledky nadějné, ale také pouze orientační a bude potřeba zahrnout v další fázi více vzdáleností a test neregistrování jednoho zařízení pro skutečné ověření kvality modelů. V tomto případě očekávám větší rozptyl přesnosni a celkové snížení kvality predikcí.

== Plán na dalších 14 dní

- *Aspoň jedno měření na N210 v laboratoři*, abych na stejné sadě zařízení porovnal kvalitu dat proti NESDR.
- *Další session s NESDR (S06) po zmrazení modelů ze S01–S05*: víc vzdáleností a *neregistrace jednoho zařízení*, aby se ukázalo, jak modely reagují na zařízení stejného druhu, které nikdy neviděly.
- *Parametry modelů* (práh, listy stromů) upravit jednou podle výsledku S05, bez změn kódu.

#pagebreak()

#align(center)[
  #text(size: 10pt, fill: luma(80))[Progress report č. 4 – stav k 8. 12. 2026]
]

#v(6pt)

== Změny od minule

- *Měření na N210 v laboratoři neproběhlo* z osobních důvodů vedoucího práce a *pravděpodobně už neproběhne*. Všechna data jsou proto z NESDR v bytě a srovnání přijímačů zůstane v práci jako omezení.
- Místo laboratoře jsem naměřil *S06 a S07 na 100, 200 a 300 cm* (obě ruce, 3 živé testy na zařízení a vzdálenost).
- *Automatický gain jsem podle předběžných výsledků neimplementoval* a nejspíš nebudu: gain je v session zamčený a příznaky (časy a kmitočty) na něm nezávisí.
- *Vyhodnocení je nově open-set ověření* a metriky jsem výrazně zjednodušil a sjednotil. Model vidí jen registrovaná zařízení a má přijmout (DŮVĚRYHODNÉ) jen je. Metriky TAR (přijatá vlastní), FAR (přijatá cizí) a HTER = (FRR + FAR) / 2. Registruje se *1, N/2 a N − 1* z 11 klíčků (D00–D10), Flipper je vždy útočník.
- *Modely:* místo plánované jedné úpravy parametrů proběhlo sedm přestaveb sady modelů. Stromové modely a boosting z reportu 3 (včetně tehdy nejlepšího Extra Trees + LDA) v open-set ověření selhaly (HTER 19–31 %), smazal jsem je a kvůli délce běhu i neuronové sítě. Zůstalo *8 výzkumných a 4 srovnávací* (Random Forest, SVM, kNN, Isolation Forest). Číslování se změnilo (např. M3 je nyní Random Forest, M9 PLDA).

== Naměřená data

#figure(
  image("fig_p04_data.pdf", width: 100%),
  caption: [Data podle session a vzdálenosti: (a) stisky v tréninku, (b) živé testy, (c) vyřazené záznamy (verdikt kvality nebo zneplatnění), které jsem opakoval.],
) <fig-p4-data>

Mám *7 session, 2 098 stisků a 327 živých testů* (minule 960 stisků a 111 živých testů, z toho 97 prospektivních). S06 a S07 mají každá třikrát víc dat než dřívější session (@fig-p4-data). *Nejtěžší je 300 cm*: tam jsem musel opakovat 26 záznamů v S06 a 15 v S07, na 100 cm jen 5–7.

== Vývoj modelů od minula

#figure(
  image("fig_p04_vyvoj.pdf", width: 100%),
  caption: [Nejlepší model každého běhu na signálech S01–S07 (bez chybného běhu s prahem EVT a dílčího běhu): HTER s vynechanou session, prospektivně a na živých testech. Mezi běhy se měnily i příznaky a protokol (počty registrovaných, výpočet FAR), křivka je proto orientační.],
) <fig-p4-vyvoj>

Na stejných signálech klesl nejlepší *HTER ze 4,8 na 1,3 %, prospektivní z 10,2 na 4,3 % a na živých testech ze 4,2 na 0,7 %* (@fig-p4-vyvoj). Dva skoky 2. 12.: ráno Parzenův model M23, večer nové příznaky časování (perioda bitu, jitter, synchronizační mezera) spolu se změnou registrace na 1, 5 a 10 klíčků, část zlepšení je tedy změna metodiky. *Od 2. 12. se HTER mění o méně než 1 bod* (prospektivní 3,7 → 4,3 % po změnách 7. 12., kdy se Flipper přestal počítat do FAR), *modely proto dál neoptimalizuji* a ponechám je, jak jsou. Ladění probíhalo na stejných session, na kterých se testuje, proto je souhrn optimistický a rozhodne až nová testovací session. Cílem pro ni je prospektivní HTER < 4 % (nyní nejlépe 4,3 %).

== Výsledky modelů

#figure(
  image("fig_p04_prospektivne.pdf", width: 100%),
  caption: [(a) Prospektivní HTER: model učený jen z dřívějších session (modře výzkumné, šedě srovnávací). (b) Souhrn S01–S07: HTER s vynechanou session (95% interval), prospektivně a živě.],
) <fig-p4-prosp>

*Výzkumné modely mají HTER 1,3–3,4 %, srovnávací 6,3–46 %* (@fig-p4-prosp). Nejlepší jsou *Parzenovy modely M23 a M40* (1,3 %), za nimi PLDA M9 (1,7 %). Prospektivně výsledek kolísá, horší jsou S04 a S06: S06 jako první obsahuje 200 a 300 cm, které model dosud neviděl. *V S07 učené z S01–S06 mají M40 1,7 % a M23 2,0 %.* Flipper (Read) při vynechané session ani v živých testech žádný výzkumný model nepřijal, prospektivně ale přijmou 0,3–1,5 % jeho stisků (nejvíc M18).

#figure(
  image("fig_p04_registrace.pdf", width: 100%),
  caption: [Tři režimy registrace (1, 5 a 10 registrovaných z 11 klíčků): (a) HTER, (b) TAR, (c) FAR neregistrovaných klíčků; čárkovaně cíl FAR 1 %, šedě srovnávací modely.],
) <fig-p4-registrace>

Výzkumné modely drží HTER ≈ 1–3 % ve všech třech režimech, jen M22 má při 1 zařízení 4,7 % (@fig-p4-registrace). *Srovnávací modely selhávají s počtem registrovaných:* Random Forest a SVM s jediným zařízením nejdou natrénovat a kNN s Isolation Forest při 5 a 10 registrovaných přijímají 12–29 % cizích klíčků. Horní mez FAR ≤ 1 % ve všech režimech splňuje šest modelů (M23, M40, M9, M10, M18, M38).

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center, center, center, center),
    inset: 3.5pt,
    stroke: 0.4pt + luma(160),
    tc[*Model*], tc[*HTER*], tc[*prospektivně*], tc[*živě*], tc[*FAR*], tc[*FAR Flipper*], tc[*1 zař.*], tc[*N/2*], tc[*N − 1*],
    tc[M23 Parzen PNN], tc[1,3], tc[4,3], tc[0,7], tc[0,1], tc[0], tc[2,0], tc[*0,6*], tc[1,1],
    tc[M40 adapt. Parzen], tc[1,3], tc[4,8], tc[0,9], tc[0,4], tc[0], tc[2,1], tc[0,8], tc[*1,0*],
    tc[M9 PLDA], tc[1,7], tc[4,6], tc[1,2], tc[0,3], tc[0], tc[2,2], tc[1,2], tc[1,6],
    tc[M19 hier. PLDA], tc[1,9], tc[4,8], tc[1,5], tc[0,5], tc[0], tc[2,4], tc[1,7], tc[1,5],
    tc[M10 RDA], tc[1,9], tc[6,2], tc[1,4], tc[0,3], tc[0], tc[*2,0*], tc[2,0], tc[1,8],
    tc[M18 t-RDA], tc[2,1], tc[7,0], tc[1,6], tc[0,5], tc[0], tc[2,7], tc[1,7], tc[1,7],
    tc[M38 bagging RDA], tc[2,4], tc[6,5], tc[1,8], tc[0,2], tc[0], tc[2,8], tc[2,4], tc[1,9],
    tc[M22 GMM-UBM], tc[3,4], tc[8,9], tc[2,8], tc[1,4], tc[0], tc[4,7], tc[2,5], tc[2,8],
    tc[M5 kNN], tc[6,3], tc[8,7], tc[5,9], tc[9,3], tc[0], tc[2,0], tc[8,7], tc[8,2],
    tc[M7 Isolation Forest], tc[13,2], tc[20,1], tc[13,6], tc[19,1], tc[0,2], tc[6,7], tc[13,6], tc[19,3],
    tc[M3 Random Forest], tc[27,4], tc[28,2], tc[26,3], tc[9,9], tc[0,3], tc[50], tc[17,4], tc[14,7],
    tc[M4 SVM RBF], tc[46,2], tc[46,9], tc[46,0], tc[26,9], tc[9,1], tc[50], tc[49,8], tc[38,9],
  ),
  caption: [Souhrn S01–S07 v %: HTER s vynechanou session, prospektivní a živé HTER, FAR neregistrovaných klíčků a Flipperu (Read) s vynechanou session a HTER podle počtu registrovaných; tučně nejlepší v režimu. Výběr je dodatečný (na stejných datech).],
)

== Vliv vzdálenosti

#figure(
  image("fig_p04_vzdalenost.pdf", width: 86%),
  caption: [(a) HTER podle vzdálenosti, S01–S07. (b) HTER výzkumných modelů v S06 a S07 podle vzdálenosti.],
) <fig-p4-vzdalenost>

*100 a 200 cm jsou rovnocenné (HTER ≈ 1 %), na 300 cm se modely zhoršují* (@fig-p4-vzdalenost): Parzenovy modely jen na 2,5–2,9 %, PLDA na 4,5–4,7 % a modely s Mahalanobisovou vzdáleností (M10, M18, M38) na 6–7 %. Zhoršení je hlavně v S07 na 300 cm (M10 11 %, M23 4,3 %): nižší SNR a v bloku A300 (pravá ruka) mají univerzální klíčky pulzy o 11–30 µs kratší. FAR zůstává na 300 cm pod 1 % (kromě M22 s 1,4 %), modely tedy *spíš odmítnou vlastní klíček, než přijmou cizí*.

== Další zjištění

- *Obava z reportu 3 se potvrdila jen částečně:* neregistrované klíčky výzkumné modely odmítají (FAR ≤ 0,5 %, M22 1,4 %), zhoršení přináší jen 300 cm a nízké SNR.
- *SNR je hlavní limit:* pod 15 dB má HTER 7–20 % (M40 7 %, M23 9 %, M10 18 %), nad 30 dB 0,7–1,9 %.
- *Ruka:* pravá je horší jen u Mahalanobisových modelů (M10 2,7 % proti 1,1 %) kvůli bloku A300, Parzenův M40 je na obou 1,3 %.
- *Zařízení:* nejčastěji se zaměňují D02 → D06 a D03 → D09, nejnižší TAR má originál D00 (95–96 %). Minule byly problémové D04, D06 a D09.
- *Příznaky:* závěr z reportu 3 platí, výzkumné modely používají nosnou a časování (M22 jen časování). Profily náběhu a doběhu ani nové skupiny (šum plateau, spektrum) automatický výběr nezapnul.

== Omezení

- Jeden přijímač (NESDR) a jedna místnost (byt); N210 a laboratoř chybí.
- Souhrn je zčásti optimistický: příznaky i modely jsem vybíral na S01–S07.
- *Chybí Flipper RAW (D12)*, na který jsem zapomněl. Vysílá záznam originálu i s jeho nosnou a časováním, je to tedy nejsilnější levný útok; FAR Flipperu 0 % zatím platí jen pro Read a právě zde čekám největší zhoršení modelů.

== Plán na poslední týden

- *Testovací session S08 jen se živými testy* na 100, 200 a 300 cm, včetně *Flipperu RAW*.
- *Ověření a statistika na S08:* tři režimy registrace (1 zařízení, N/2 smíšená registrace, N − 1 více zařízení), FAR Flipperu RAW, bootstrap a Clopper–Pearson, párové porovnání modelů. Výsledkem budou *3 doporučené modely*, jeden pro každý režim nasazení. Předběžně M10 nebo M23 pro 1 zařízení, M23 pro N/2 a M40 pro N − 1.
- *Dopsání textu práce* a její odevzdání.
