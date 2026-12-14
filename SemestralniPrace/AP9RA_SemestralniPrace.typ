#import "sablona.typ": *

#show: zaklad

#titulni-strana(
  ("Identifikace bezdrátových zařízení", "pomocí radiofrekvenčních otisků"),
  [Martin Žůrek],
  [2026],
  [AP9RA],
)

#set page(footer: cislovani-stran())

#nadpis-bez-cisla[Abstrakt]

Práce se zabývá identifikací bezdrátových ovladačů v pásmu 433~MHz pomocí radiofrekvenčních otisků, tedy měřitelných nedokonalostí jejich vysílačů. Pro tento účel byla vytvořena desktopová aplikace, která pokrývá celý řetězec od záznamu signálu přes výpočet příznaků až po trénování modelů a jejich statistické testování. V osmi měřicích sessions na vzdálenostech 100, 200 a 300~cm bylo zaznamenáno celkem 13 zdrojů signálu. Práce vyhodnocuje stálost jednotlivých příznaků v čase, vliv vzdálenosti a držení ovladače a porovnává deset modelů v úloze ověření zařízení v otevřené množině, ve které musí model odmítnout i vysílač neznámý z tréninku. Vítězný model pro jeden registrovaný klíček bez příznaků časování dosáhl v testovací session na klíčcích neznámých z tréninku FRR 7,2~% a max FAR 3,7~%.

#v(1em)
#par(first-line-indent: 0pt)[*Klíčová slova:* radiofrekvenční otisk, softwarově definované rádio, přístupové systémy, Flipper Zero]

#pagebreak()
#obsah()

#seznam-figur([Seznam obrázků], image, [Obr.])

#seznam-figur([Seznam tabulek], table, [Tab.])

#zkratky((
  ([CFO], [Carrier Frequency Offset, kmitočtový ofset nosné]),
  ([FAR], [False Acceptance Rate, podíl přijatých cizích stisků]),
  ([FRR], [False Rejection Rate, podíl odmítnutých vlastních stisků]),
  ([IQ], [In phase and Quadrature, soufázová a kvadraturní složka signálu]),
  ([kNN], [k Nearest Neighbors, metoda nejbližších sousedů]),
  ([LDA], [Linear Discriminant Analysis, lineární diskriminační analýza]),
  ([OOK], [On Off Keying, klíčování zapínáním a vypínáním nosné vlny]),
  ([PLDA], [Probabilistic LDA, pravděpodobnostní diskriminační analýza]),
  ([PNN], [Probabilistic Neural Network, pravděpodobnostní neuronová síť]),
  ([RFFP], [Radio Frequency Fingerprinting, i název vytvořené aplikace]),
  ([SDR], [Software Defined Radio, softwarově definované rádio]),
  ([SNR], [Signal to Noise Ratio, poměr signálu k šumu]),
  ([SVM], [Support Vector Machine, metoda podpůrných vektorů]),
))

#nadpis-bez-cisla(obsah: true)[Úvod]

Levné bezdrátové ovladače bran, vrat nebo závor v pásmu 433,92~MHz s pevným kódem ověřují pouze správnost přijatého kódu. Nejčastěji používají modulaci OOK, při které se nosná vlna zapíná a vypíná. Kód se šíří volným prostorem a mezi stisky se nemění. Lze jej proto jednou zachytit a později libovolně přehrávat. Přijímač v takovém případě nerozliší původní klíček od naprogramované kopie nebo od zařízení Flipper Zero.

Vysílaný signál však kromě dat nese i stopy nedokonalostí součástek, z nichž je vysílač sestaven. Jednotlivé vysílače se vlivem výrobních tolerancí liší kmitočtem oscilátoru, chováním zesilovače i časováním. Soubor těchto měřitelných odchylek se označuje jako radiofrekvenční otisk [1] a lze jej zaznamenat pomocí softwarově definovaného rádia (SDR).

Semestrální projekt se zabývá využitím radiofrekvenčních otisků jako doplňkového mechanismu ověření v přístupových a IoT systémech. Cílem je navrhnout a experimentálně ověřit řetězec od záznamu signálu přes výpočet příznaků až po rozhodnutí, zda stisk patří registrovanému zařízení. Základní úlohou je odlišit originální klíček od emulovaného vysílání útočníka, náročnější úlohou pak rozlišit jednotlivé klíčky a odmítnout ty, které systém nikdy neviděl. Součástí práce je i vyhodnocení praktických limitů metody, zejména vlivu vzdálenosti, šumu a času.

Oproti původní anotaci došlo ke třem změnám. Místo USRP N210 byl použit přijímač NESDR SMArTee, měření probíhalo v bytě namísto bezodrazové komory a binární klasifikaci nahradilo ověření v otevřené množině, které počítá i s neznámými vysílači. Úloha je tím náročnější, ale současně bližší reálným podmínkám.

#cast("A", "Teoretická část")

#kapitola([Teoretický úvod], nova: false)

Jednoduché ovladače vysílají v pásmu 433,92~MHz krátké rámce s modulací OOK. Nosná vlna se zapíná a vypíná a o hodnotě bitu rozhoduje poměr délky pulzu a mezery. Softwarově definované rádio takový signál převede na komplexní vzorky IQ, z nichž lze v každém okamžiku určit amplitudu i kmitočet.

Otisk vzniká z výrobních tolerancí součástek, a proto se liší i mezi kusy stejného typu~\[1\]. Nejvíce se projevuje ve třech částech vysílače. Oscilátor určuje nosný kmitočet a jeho stálost, zesilovač tvar náběhu a průběh amplitudy a kodér časování pulzů. Nejčastěji sledovaným příznakem je kmitočtový ofset nosné (CFO), tedy rozdíl mezi skutečným a jmenovitým kmitočtem. Na 433,92~MHz odpovídá jedna miliontina (1~ppm) asi 434~Hz. Měřenou hodnotu ale ovlivňuje i chyba přijímače, teplota a napájení.

S otiskem lze pracovat dvěma způsoby. Příznaky se buď navrhnou ručně na základě znalosti vysílače a vyhodnotí běžným klasifikátorem, nebo se neuronová síť učí přímo ze surových vzorků IQ~\[1\]. Druhá cesta dokáže najít i rozdíly, které by člověk přehlédl, potřebuje ale mnoho dat. Záleží také na tom, kterou část signálu sledujeme. Přechodový děj při zapnutí vysílače je pro zařízení velmi charakteristický, trvá však jen krátce a vyžaduje rychlé vzorkování. Ustálená část signálu je delší a snáze se měří, a proto z ní tato práce vychází především.

Při ověřování systém nejprve zaregistruje vlastní zařízení z několika stisků a u každého dalšího rozhodne, zda mu odpovídá. Na rozdíl od klasifikace, která vždy vybere některé ze známých zařízení, musí ověření v otevřené množině umět odmítnout i vysílač, který nikdy nevidělo. Rozhoduje se podle prahu. Přísnější práh pustí méně cizích zařízení, ale častěji odmítne i majitele. Věrným napodobením signálu však lze otisk obejít~\[2\], proto se hodí spíše jako doplňkový faktor než jako jediná ochrana.

Úspěšnost ověření se popisuje dvojicí chyb. FRR udává podíl stisků majitele, které systém odmítl, a FAR podíl cizích stisků, které přijal. Obě hodnoty jdou proti sobě, protože posunutím prahu se jedna snižuje na úkor druhé. V přístupovém systému je závažnější chybné přijetí, které může otevřít dveře cizímu člověku, zatímco odmítnutý majitel pouze stiskne tlačítko znovu. Model je navíc potřeba testovat na datech z jiného měření, než na jakém se učil.

#cast("B", "Praktická část")

#kapitola([Aplikace RFFP], nova: false)

Aplikaci jsem napsal v Pythonu s rozhraním v CustomTkinter. Vznikla postupným přepisem měřicího notebooku z Jupyteru a dnes v jednom okně pokrývá celý záznamový řetězec společně s vyhodnocením. Signál zpracovává jako komplexní vzorky IQ, z nichž počítá okamžitou amplitudu a kmitočet. Rozhraní tvoří čtyři záložky (@tab-zalozky).

#tab([Záložky aplikace],
  columns: (2.6cm, 1fr),
  [Záložka], [K čemu slouží],
  [Nastavení], [seznam zařízení a jejich kategorií, plán měření (bloky, vzdálenosti, ruce), parametry přijímače a datová složka],
  [Měření], [ověření rádia a příprava, záznam krok za krokem podle plánu s odpočtem a zvukovými signály, okamžitá kontrola záznamu],
  [Data], [seznam záznamů s jejich kvalitou, přehledové tabulky a grafy, zálohování a obnova],
  [Modely], [vyhodnocení modelů na vývojových datech, jejich zmrazení, zaslepený test a uložené modely pro ukázku],
) <tab-zalozky>

Před měřením zvolím přijímač a aplikace ověří, že signál není přebuzený ani utopený v šumu. Potom už jen mačkám tlačítko ovladače podle odpočtu (@fig-mereni). Zvukové signály a klávesové zkratky jsem přidal proto, abych mohl měřit sám a nemusel sledovat displej.

#snimek("mereni.png", [Záložka Měření během záznamu], sirka: 64%) <fig-mereni>

Mezi nejdůležitější pravidla, která jsem během vývoje zavedl, patří zachování surových dat. Nepovedený záznam se nemaže, pouze se označí a přesune stranou. Díky tomu mohu sledovat, kolik záznamů bylo chybných. O použití stisku rozhodují pevná kritéria, například přebuzení, odstup od šumu pod 10~dB nebo nečitelný kód.

Další pravidla brání tomu, abych výsledky testu nechtěně ovlivnil. Modely se před testem zmrazí, při testovacím měření aplikace neukazuje, jak by je model vyhodnotil, a Flipper se do tréninku nikdy nedostane. Skrytí výsledků se v poslední session ukázalo jako důležité. Neviděl jsem, jak by model stisk vyhodnotil, a neopakoval jsem tedy stisky podle toho, jak by v testu dopadly.

V záložce Modely poté spustím vyhodnocení, vybranou sadu zmrazím a nakonec nad novou session provedu test (@fig-modely).

#snimek("modely.png", [Záložka Modely]) <fig-modely>

#kapitola[Data a jejich analýza]

== Co jsem měřil

Slovem session označuji jedno souvislé měření podle plánu. Celkem jsem pracoval s 13 zdroji signálu: s originálním klíčkem (D00), s deseti univerzálními klíčky z jedné šarže, do kterých jsem kód originálu nahrál (D01 až D10), a s Flipperem Zero ve dvou režimech. D11 je emulace dekódovaného kódu (Read a Emulate) a D12 přehrání surového záznamu (Read RAW). D12 jsem změřil jen v testovací session. Fyzických zařízení je tedy dvanáct. Všechna vysílají stejný kód, takže podle obsahu je rozlišit nelze, a to byl záměr.

Jako přijímač sloužil NESDR SMArTee se vzorkováním 2,4~MSPS a teleskopickou anténou. Ladil jsem ho na 433,72~MHz, tedy úmyslně mimo nosnou, aby signál nerušila stejnosměrná složka přijímače, a zisk jsem pevně nastavil na 7,7~dB. Přehled měření uvádí @tab-session. Na S01 až S05 jsem na 100~cm postupně ladil metodiku měření, S06 a S07 přidaly vzdálenosti 200 a 300~cm a S08 sloužila jako testovací se samostatnými stisky. Ty napodobují reálné podmínky, kdy má systém k dispozici jediný stisk uživatele a musí rozhodnout, zda patří registrovanému zařízení.

#tab([Přehled měřicích sessions],
  columns: (auto, 1fr, auto, 1fr, 1fr, 1fr, 1fr),
  align: center + horizon,
  [Session], [Datum], [Teplota], [Vzdálenost \[cm\]], [Uznané stisky], [Neuznané stisky], [Vyřazené záznamy],
  [S01], [20.~a~21.~11.], [22,0~°C], [100], [206], [1], [4],
  [S02], [22.~11.], [22,0~°C], [100], [220], [8], [20],
  [S03], [23.~11.], [22,0~°C], [100], [220], [0], [11],
  [S04], [23.~11.], [21,5~°C], [100], [245], [0], [12],
  [S05], [24.~11.], [21,5~°C], [100], [243], [1], [10],
  [S06], [28.~11.], [21,5~°C], [100, 200, 300], [752], [107], [32],
  [S07], [29.~11.], [22,5~°C], [100, 200, 300], [714], [73], [19],
  [S08], [13.~12.], [22,6~°C], [100, 200, 300], [390], [0], [16],
  [*Celkem*], [], [], [], [*2 990*], [*190*], [*124*],
) <tab-session>

V tabulce rozlišuji dvě věci, které se snadno pletou. Vyřazené záznamy jsou celé nahrávky, které jsem zneplatnil a změřil znovu, kdežto neuznané stisky jsou jednotlivá vysílání, která neprošla pravidly kvality.

Z každého uznaného stisku aplikace spočítá osm příznaků (@tab-priznaky). Prvních šest popisuje samotný vysílač a říkám jim sada RF. Poslední dva popisují časování kódu, a pokud je přidám k předchozím, vznikne sada RF+čas. Dělím je záměrně, protože časování lze v principu zkopírovat softwarem, kdežto chování oscilátoru mnohem hůře.

#tab([Příznaky jednoho stisku],
  columns: (5.2cm, 1fr, 1.6cm),
  [Příznak], [Co popisuje], [Sada],
  [CFO], [o kolik se vysílač liší od 433,92~MHz], [RF],
  [rozptyl CFO mezi pulzy], [stálost oscilátoru od pulzu k pulzu], [RF],
  [ustálení kmitočtu], [rozdíl mezi prvními pulzy a zbytkem vysílání], [RF],
  [posun kmitočtu v pulzu], [změna kmitočtu během pulzu delšího než 200~µs], [RF],
  [rozdíl CFO krátký/dlouhý pulz], [závislost kmitočtu na délce zapnutí], [RF],
  [pokles amplitudy v pulzu], [chování zesilovače a napájení], [RF],
  [bitový interval], [hodiny kodéru], [čas],
  [krátký pulz], [hodiny kodéru a tvar hran], [čas],
) <tab-priznaky>

== Čím se zařízení liší

Základní přehled o datech dává @fig-mapa. Každý řádek je jedno zařízení, bod označuje medián a vodorovný pruh rozpětí mezi 5. a 95. percentilem přes všechny sessions. Vlevo je CFO, tedy kmitočtový ofset nosné vůči 433,92~MHz, vpravo bitový interval. Univerzální klíčky jsem seřadil podle CFO, takže zařízení s podobnou hodnotou leží pod sebou.

#obr("obrazky/mapa.svg", [CFO a bitový interval jednotlivých zařízení, S01 až S08]) <fig-mapa>

I když jde o klíčky stejného typu ze stejné šarže, liší se v CFO o desítky kHz. Medián sahá od asi −87~kHz (D05) po +48~kHz (D09), originál leží na +63~kHz. To je mnohonásobně víc, než kolik kolísá krystalem řízený Flipper. V bitovém intervalu se klíčky liší až o dvacet mikrosekund a většina kusů má svou vlastní úzkou hodnotu. Flipper v režimu Read (D11) má CFO uvnitř rozsahu klíčků, od všech se ale liší bitovým intervalem. Flipper má nosnou i časování odvozené od krystalu, a jeho bitový interval se proto ve všech sessions shoduje na setiny mikrosekundy. Široký pruh u D12 vznikl tím, že část stisků vyšla s jiným bitovým intervalem.

Obrázek zároveň ukazuje problém. Pruhy u CFO jsou dlouhé, CFO jednoho klíčku tedy není stálý a sousední zařízení se v něm překrývají. Dvojici D02 a D04 od sebe ještě jasně oddělí bitový interval, u dvojice D01 a D09 se ale překrývá i ten.

== Stálost a drift

Uvnitř jedné session kolísá CFO univerzálních klíčků typicky o 7 až 15~kHz (rozpětí mezi 5. a 95. percentilem), u originálu dokonce o 22~kHz, zatímco Flipper se vejde do 1~kHz. Originál se v jednotlivých stiscích pohyboval mezi 36 a 71~kHz a nízké hodnoty přicházely v celých blocích, nejčastěji když jsem ho držel v levé ruce. Vykládám si to tím, že ruka ovlivňuje anténu.

Ještě zajímavější je, co se děje mezi sessions. @fig-drift ukazuje pro každé zařízení, o kolik se medián CFO posunul proti S01. Všechny panely mají stejné měřítko, tečkovaná čára odděluje testovací S08 a číslo udává posun v S07.

#obr("obrazky/drift.svg", [Posun mediánu CFO jednotlivých zařízení proti S01]) <fig-drift>

Mezi S01 a S07 se CFO většiny univerzálních klíčků pomalu snižoval, u D07 až o 21,5~kHz, a v S08 se po dvou týdnech zčásti vrátil. Originál tento trend nesledoval a proti S01 ležel většinou o několik kHz výše. Flipper zůstal prakticky beze změny. Protože všechno měřil stejný přijímač, drift rádia nepovažuji za pravděpodobné vysvětlení. Příčinu hledám spíše na straně klíčků nebo ve způsobu měření, dokázat ji však neumím. Lze předpokládat, že se na posunu podílí napětí baterií, toto tvrzení ale nemám jak podložit daty. U Flipperu se naopak vliv baterie neprojevil. Během sessions se její nabití pohybovalo mezi 20 a 100~% a CFO se přitom nezměnil o víc než 0,1~kHz. Teplota se držela mezi 21,5 a 22,6~°C, takže vliv teploty z těchto dat vyhodnotit nelze. Domnívám se ale, že v tak úzkém rozsahu bude zanedbatelný.

Přínos jednotlivých příznaků pro rozpoznání ukazuje @fig-priznaky, který porovnává, kolikrát je rozdíl mezi klíčky D01 až D10 větší než kolísání jednoho z nich. Čím dále vpravo bod leží, tím lépe příznak kusy rozlišuje. Hodnota pod 1 znamená, že se rozdíly mezi kusy v kolísání ztrácejí.

#obr("obrazky/priznaky.svg", [Rozlišovací schopnost příznaků u univerzálních klíčků]) <fig-priznaky>

Z grafu vychází nejlépe bitový interval a CFO, za nimi posun kmitočtu v pulzu, pokles amplitudy a délka krátkého pulzu. Ustálení kmitočtu, rozdíl mezi krátkým a dlouhým pulzem a rozptyl CFO mezi pulzy samy téměř nerozlišují a pomáhají jen v kombinaci s ostatními.

== Vzdálenost a ruce

Vzdálenost se podle očekávání projevila hlavně na síle signálu. Medián SNR klesl mezi 100 a 300~cm o zhruba 15~dB a s pravou rukou byl signál slabší než s levou, zejména na 100~cm (@fig-podminky). Přičítám to tomu, že každou rukou držím ovladač trochu jinak. V levé části grafu je bodem vyznačen medián a pruhem rozpětí mezi 5. a 95. percentilem.

#obr("obrazky/podminky.svg", [Vliv vzdálenosti a ruky v S06 až S08]) <fig-podminky>

Se vzdáleností se mění i důvody, proč stisk neprošel. Na 100~cm šlo nejčastěji o přebuzení (21 stisků), na 200~cm se neuznané stisky téměř neobjevovaly a na 300~cm převládlo nízké SNR (75 stisků) a nedetekované vysílání (56). Nejlépe se tedy měřilo na 200~cm a pevný zisk beru jako kompromis mezi blízkou a vzdálenou polohou.

V jedné fázi jsem zkoušel nastavovat zisk automaticky, to se ale neosvědčilo. Během jediného stisku je nastavení zisku velmi obtížné a jeho změny se navíc propisovaly do otisku vysílače. Úplně tu myšlenku ale nezavrhuji, protože právě v širším rozsahu použitelných vzdáleností vidím spolu s lepšími modely největší prostor pro posun.

Na samotných příznacích se vzdálenost projevila jen málo. Bitový interval se v mediánu lišil o desetiny mikrosekundy, posun kmitočtu v pulzu o desítky Hz a CFO o zhruba 1,4~kHz, což je méně než jeho běžné kolísání. S rukama je to podobné. CFO se mezi nimi lišil v mediánu o 2,2~kHz, ale bez jednotného směru. Jak se to promítne do rozhodování modelu, rozebírám v kapitole o vývoji.

== Flipper proti originálu

Pro útok je nejdůležitější, co z originálu Flipper skutečně převezme. @tab-flipper srovnává originál a oba režimy Flipperu v testovací session.

#tab([Originál a Flipper Zero v S08 (mediány)],
  columns: (1fr, auto, auto, auto),
  align: (left, center, center, center),
  [Vlastnost], [D00 originál], [D11 Read], [D12 Read RAW],
  [CFO vůči 433,92~MHz], [63,2~kHz], [6,9~kHz], [6,9~kHz],
  [bitový interval], [1 532,8~µs], [1 515,6~µs], [1 532,8~µs],
  [krátký pulz], [342~µs], [395~µs], [329~µs],
  [posun kmitočtu v pulzu], [−0,36~kHz], [0,00~kHz], [0,00~kHz],
  [pokles amplitudy v pulzu], [0,020], [0,000], [0,000],
  [náběh pulzu (modely ho nepoužívají)], [7,4~µs], [0,5~µs], [0,5~µs],
) <tab-flipper>

Režim Read posílá dekódovaný kód s vlastním ideálním časováním, takže se liší prakticky ve všem. Read RAW je věrnější, jeho typický bitový interval odpovídá originálu na setiny mikrosekundy. Není to ale dokonalá kopie, protože u 16 z 60 stisků vyšel interval asi o 17~µs jinak a krátký pulz je v mediánu o 13~µs kratší. Hlavně však Flipper vysílal na své výchozí nosné, asi 56~kHz vedle originálu, takže útok se shodnou nosnou v datech chybí. Na výchozí nosné se od originálu liší i posunem kmitočtu a poklesem amplitudy během pulzu. Zda by ale tyto rozdíly po doladění stačily, z dat nevyplývá.

Domnívám se, že ještě nebezpečnější než Read RAW by bylo přehrání signálu pomocí SDR, na což upozorňují i Danev a kol.~\[2\]. SDR dokáže vyslat zaznamenaný průběh na přesném kmitočtu a s věrnějším tvarem signálu, takže by mohlo napodobit i to, čím se Flipper prozradil. Další SDR schopné vysílat jsem ale k dispozici v průběhu vypracovávání neměl, a tento útok jsem proto ověřit nemohl. Z pohledu bezpečnosti si ale zaslouží další výzkum.

#kapitola[Modely a výsledky]

== Jaké modely jsem porovnával

V posledním běhu je deset modelů (@tab-modely). Čtyři jsou srovnávací, tedy běžně používané metody, a šest dalších jsem pro tuto úlohu vybral, upravil nebo zkombinoval. Neuronové sítě s trénovanými vahami, které jsem zkoušel v prvních pokusech, jsem odstranil kvůli délce běhu a nedostatečným výsledkům. Zaslouží si však další zkoumání a v další práci se k nim chci vrátit. Testovaný Parzen PNN má sice neuronovou síť v názvu, žádné váhy se v něm ale netrénují a jde v podstatě o jádrový odhad hustoty.

#tab([Porovnávané modely],
  columns: (3.6cm, 2.3cm, 1fr),
  [Model], [Skupina], [Jak rozhoduje],
  [Random Forest], [srovnávací], [mnoho rozhodovacích stromů hlasuje, zda jde o vlastní zařízení, nebo o některé referenční],
  [kNN], [srovnávací], [vzdálenost k nejbližším vlastním stiskům z tréninku],
  [SVM (RBF)], [srovnávací], [zakřivená hranice mezi vlastním zařízením a referenčními],
  [Isolation Forest], [srovnávací], [jak snadno lze stisk oddělit od vlastních dat],
  [Parzen PNN], [hustotní], [odhad hustoty vlastních stisků z jednotlivých bodů proti hustotě všech známých klíčků~\[3\]],
  [PLDA], [hustotní], [statistický model rozdílů mezi zařízeními a kolísání uvnitř nich~\[4\]],
  [LDA + kosinus], [projekce], [natočí příznaky tak, aby se zařízení co nejvíc lišila, a porovná směr],
  [Extra Trees + LDA], [stromový], [náhodné stromy nad příznaky doplněnými o projekci LDA],
  [fúze PLDA + Parzen], [fúze], [průměr sjednocených skóre obou modelů],
  [fúze Parzen + LDA úhel], [fúze], [Parzen s vahou 0,75 a úhel v prostoru LDA s vahou 0,25],
) <tab-modely>

Modely využívají knihovnu sklearn~\[5\] (Parzen, PLDA a tím i fúze jsou z velké části vlastní implementace) a pro každé registrované zařízení se učí zvlášť. Většina z nich potřebuje vedle vlastních stisků také referenční stisky. To jsou záznamy z jiných, neregistrovaných klíčků, na kterých se model učí, jak vypadá cizí zařízení. Klíčky, které při testu vystupují jako neznámí útočníci, mezi nimi nejsou. V praxi by stačilo, aby firma, která systém nasazuje, jednou nahrála referenční stisky z několika cizích klíčků přes stejný přijímač. Uživatel by pak registroval už jen svůj klíček. Takové řešení dává smysl, protože systém nemusí skutečného útočníka předem znát. Práh přijetí se nastavuje z tréninkových dat tak, aby byl majitel odmítnut zhruba v 5~% případů.

== Jak jsem je hodnotil

Hledal jsem model pro dva scénáře: jeden registrovaný klíček (N = 1, typicky jeden uživatel) a tři registrované klíčky (N = 3, například domácnost). Oba jsem vyhodnotil se sadou RF i RF+čas. Registrace se postupně vystřídala na všech univerzálních klíčcích a originálu, aby výsledek nezávisel na volbě konkrétního kusu.

Testoval jsem ve dvou konfiguracích. V rotaci slouží polovina neregistrovaných klíčků jako reference a druhá polovina je pro model úplně neznámá, což je nejtěžší případ. Poté se obě poloviny vymění. V nasazení model zná všechny klíčky a neznámý je jen Flipper.

Sleduji tři metriky. FRR (False Rejection Rate) udává, kolik vlastních stisků model odmítl, a FAR (False Acceptance Rate), kolik cizích stisků přijal. Útočníky dělím do skupin (klíčky, originál, Flipper). Nejvyšší FAR z nich označuji jako max FAR a uvádím k němu i horní mez, kam až by skutečná hodnota mohla s 95% jistotou sahat~\[6\].

Vývoj probíhal na S01 až S07 tak, že se model vždy učil jen z dřívějších sessions. Vítězem se stal model s nejnižším max FAR mezi těmi, u kterých FRR uznaných stisků nepřekročilo 10~%. Stisky vyřazené pravidly kvality se do tohoto FRR nepočítají. Teprve potom jsem modely zmrazil a otestoval na S08.

== Výsledky testovací session

Rotaci na S08, tedy chování vůči klíčkům, které model neviděl, ukazují @fig-vysledky a @tab-vysledky. V grafu jsou modely seřazeny podle max FAR při jednom registrovaném klíčku, a čím blíže k nule bod leží, tím méně chyb model udělal.

#obr("obrazky/vysledky.svg", [S08, sada RF, rotace: max FAR a FRR deseti modelů]) <fig-vysledky>

#tab([S08, rotace: FRR a max FAR všech modelů v %],
  columns: (1fr, auto, auto, auto, auto, auto),
  align: (left, center, center, center, center, center),
  [Model], [FRR \ N = 1, RF], [max FAR \ N = 1, RF], [max FAR \ N = 1, RF+čas], [max FAR \ N = 3, RF], [max FAR \ N = 3, RF+čas],
  [Parzen PNN], [7,0], [*3,4*], [*1,2*], [9,0], [2,8],
  [fúze Parzen + LDA úhel], [7,2], [3,7], [*1,2*], [*8,9*], [*2,3*],
  [fúze PLDA + Parzen], [7,1], [5,1], [1,4], [10,1], [4,0],
  [PLDA], [4,7], [8,7], [1,5], [16,5], [6,0],
  [kNN], [5,3], [14,0], [3,9], [38,9], [12,4],
  [Extra Trees + LDA], [3,9], [14,2], [2,1], [55,8], [7,0],
  [Random Forest], [4,8], [20,0], [5,6], [62,5], [18,9],
  [SVM (RBF)], [4,3], [21,2], [20,0], [49,7], [50,0],
  [LDA + kosinus], [5,1], [25,6], [5,3], [56,4], [18,3],
  [Isolation Forest], [4,2], [49,4], [18,4], [76,3], [37,3],
) <tab-vysledky>

Bez časování jasně vedou hustotní modely. U jednoho registrovaného klíčku mají Parzen a obě fúze max FAR 3,4 až 5,1~% a PLDA 8,7~%, zatímco ostatní 14 až 49~%. U tří klíčků je rozdíl ještě větší, 9 až 17~% proti 39 až 76~%. S časováním se rozdíly zmenšují a například Extra Trees + LDA se dostává blízko k PLDA. Parzen a obě fúze za svůj výsledek platí o něco vyšším FRR (při N = 1 bez časování asi 7~% proti 4 až 5~% u ostatních), takže majitel bude mačkat znovu o trochu častěji.

Uvnitř vedoucí skupiny jsou rozdíly malé. Vítězná fúze Parzen + LDA úhel byla vybrána na vývojových datech, kde měla max FAR 11,4~% proti 12,0~% u samotného Parzenu. Na S08 má ale samotný Parzen 3,4~% a fúze 3,7~%. Nedá se tedy říct, že by vítěz byl prokazatelně lepší. Podle mě vyhrává spíše celý Parzenův princip. Fúze si drží mírnou výhodu u tří klíčků a s časováním.

Časování kódu pomáhá výrazně. U fúze Parzen + LDA úhel klesl max FAR z 3,7 na 1,2~% (N = 1) a z 8,9 na 2,3~% (N = 3). Pro N = 1 s časováním ale vývoj vybral fúzi PLDA + Parzen (1,4~%). Protože útočník může časování zkopírovat, uvádím obě sady. Výsledky vítězných modelů shrnuje @tab-vitezove.

#tab([Vítězné modely na S08, hodnoty v % (v závorce horní mez max FAR)],
  columns: (auto, auto, 1fr, auto, auto, auto, auto),
  align: (center, center, left, center, center, center, center),
  [N], [Sada], [Model], [Rotace FRR], [Rotace max FAR], [Nasazení FRR], [Nasazení max FAR],
  [1], [RF], [fúze Parzen + LDA úhel], [7,2], [3,7 (10,3)], [8,2], [0,0 (3,0)],
  [1], [RF+čas], [fúze PLDA + Parzen], [6,3], [1,4 (6,9)], [5,7], [0,0 (3,0)],
  [3], [RF], [fúze Parzen + LDA úhel], [6,1], [8,9 (18,5)], [7,4], [0,0 (3,0)],
  [3], [RF+čas], [fúze Parzen + LDA úhel], [6,6], [2,3 (9,4)], [5,6], [0,0 (3,0)],
) <tab-vitezove>

Aplikace považuje model za použitelný jako druhý faktor, pokud má FRR nejvýše 10~% a horní mez max FAR nejvýše 5~%. V nasazení tuto podmínku splnili všichni vítězové, v rotaci žádný. Proti Flipperu na výchozí nosné tedy model obstál. Na tvrzení, že spolehlivě odmítne i cizí klíček ze stejné šarže, však zatím nemám dost jistoty.

== Vývoj s přibývajícími daty

Jak se chybovost měnila s počtem sessions v tréninku, ukazuje @fig-vyvoj. Horní řádek patří třem hustotním modelům, dolní třem srovnávacím a číslo v panelu udává max FAR na S08. Body S04 až S07 jsou z vývoje a S08, oddělená tečkovanou čárou, je test modelu učeného ze všech sedmi sessions.

#obr("obrazky/vyvoj.svg", [Vývoj max FAR a FRR šesti modelů, N = 1, sada RF, rotace]) <fig-vyvoj>

Největší skok udělaly hustotní modely mezi S04 a S05, kdy k trénovacím třem sessions přibyla čtvrtá a max FAR Parzenu spadl z 29 na 7~%. Od té doby se jeho max FAR drží mezi 3 a 8~%. Srovnávací modely podobně jasný trend nemají, například Isolation Forest zůstává mezi 33 a 51~%. Vykládám si to tak, že víc dat pomáhá hlavně tam, kde model dokáže popsat, jak moc se jeho zařízení v čase mění. Opatrnost je ale na místě, protože se každý bod testuje na jiné session a některá mohla být prostě snazší.

FRR má výraznou špičku v S06. To byla první session se vzdálenostmi 200 a 300~cm, které model do té doby neznal. Zhoršil se v ní ale i výsledek na 100~cm (11~%). Během vývoje (S04 až S07) rostlo FRR vítězné fúze se vzdáleností ze 6~% na 100~cm přes 13~% na 200~cm až na 20~% na 300~cm. V S08, kde už model vzdálenosti z tréninku znal, se pohybovalo mezi 6 a 8~% bez zjevného trendu. Ruka neměla jednotný vliv: ve vývoji dopadla hůře levá (13~% proti 5~%), v testu pravá (11~% proti 3~%).

== Útok Flipperem a záměny klíčků

V nasazení s jedním registrovaným klíčkem neprošel Flipper u modelů PLDA, Parzen ani obou fúzí v žádném režimu a s žádnou sadou. Bez časování přijaly Extra Trees a LDA s kosinem asi 9~% jeho stisků a SVM 18~%. S časováním zůstalo nad nulou jen SVM (7 až 9~%). V rotaci se třemi klíčky bez časování prošlo u hustotních modelů asi 4 až 6~% jeho stisků. Flipper ovšem nevysílal na nosné originálu.

Skutečnou slabinou jsou podobné klíčky, což u vítězného modelu ukazuje @fig-zameny. Řádek je registrovaný klíček a sloupec ten, který vysílal. Šedá úhlopříčka udává, jak často prošel majitel, modrá políčka, jak často cizí klíček.

#obr("obrazky/zameny.svg", [Podíl přijatých stisků v %, N = 1, sada RF, rotace, S08], sirka: 72%) <fig-zameny>

Většina dvojic se neplete vůbec. Menší záměny má například D06, za který projde část stisků D04 (33~%) a D02 (28~%). Nejhůře dopadly dvojice D01 a D09 (přijetí 78 a 67~%) a D02 a D04 (72 a 50~%). V S08 mají tyto dvojice téměř stejný CFO (49 a 53~kHz, respektive −18,2 a −17,9~kHz). D02 a D04 se přitom liší bitovým intervalem (1 526 a 1 546~µs) a se sadou RF+čas jejich záměna klesla na nulu. D01 a D09 mají podobné i časování (1 537 a 1 536~µs), a ani s ním je proto oddělit nešlo (61 a 67~%).

#kapitola[Omezení]

Výsledky je potřeba číst s několika omezeními. Deset univerzálních klíčků pochází z jedné šarže, jiné šarže a značky tedy ověřeny nejsou a ze stejné šarže jsou i referenční klíčky, které modely potřebují. K dispozici byl jediný originál a všechna zařízení vysílala stejný kód. Flipper Read RAW je zastoupen jen 60 stisky v testovací session a Flipper v žádném režimu nevysílal na nosné originálu. Přehrání signálu pomocí SDR jsem netestoval.

Měřil jsem jedním přijímačem v jedné místnosti, s pevným držením, při teplotě 21,5 až 22,6~°C a bez sledování napětí baterií klíčků. CFO obsahuje i chybu přijímače, kterou bez referenčního vysílače nelze odstranit. Podle specifikace má však NESDR SMArTee oscilátor s přesností 0,5~ppm, tedy asi 0,2~kHz~\[7\], a Flipper použitý od S02 jako kontrolní kotva na začátku a konci sessions ukázal, že se měřený CFO v čase prakticky nemění. Chyba přijímače by tak měla být proti rozdílům mezi klíčky zanedbatelná. Náběh a doběh pulzu jsou při použitém vzorkování na hraně rozlišení a ovlivněné filtrem přijímače. S01 až S05 proběhly jen na 100~cm, trénink je tedy převážně z krátké vzdálenosti. V S01 až S07 jsem zařízení střídal v cyklickém pořadí, takže drift nelze od vlivu pořadí úplně oddělit.

Čísla z vývoje jsou optimistická, protože jsem na stejných sessions ladil příznaky i modely. Nezávislý je první test na S08. Ten proběhl ještě s 19 modely, poté jsem sadu zúžil na deset a test zopakoval. Vítězné modely i jejich čísla jsou v obou bězích stejné, porovnání ostatních modelů je ale jen orientační. Vše navíc stojí na jediné testovací session s 390 stisky.

V S08 jsem vyřadil a zopakoval 16 záznamů jako rušení nebo nestisknutí. Zpětná kontrola ukázala, že nejméně v sedmi z nich vysílání proběhlo ve správném okně, ale neprošlo kvalitou kvůli nečitelnému kódu. Nulový počet neuznaných stisků a FRR na S08 jsou proto optimistické. Horní meze FAR předpokládají nezávislé stisky, vycházejí však z jedné session a jednoho kusu Flipperu, skutečná nejistota je tedy větší.

Bezpečnostní závěry se týkají jen rádiového otisku, ne kryptografie ani kódu. Neznámý klíček ze stejné šarže může být v některých dvojicích přijat ve většině pokusů. Zařízení je třeba nejprve zaregistrovat a model po čase obnovit, protože se CFO může posouvat.

#nadpis-bez-cisla(obsah: true)[Závěr]

Cílem bylo zjistit, jestli lze bezdrátový ovladač poznat podle signálu a použít to jako doplňkové ověření. Vznikla aplikace, která pokrývá celý postup od záznamu po vyhodnocení modelů, a s ní jsem u 13 zdrojů signálu nasbíral 2 990 uznaných stisků.

Klíčky stejného typu se od sebe liší hlavně CFO a bitovým intervalem. CFO je ovšem u levných klíčků nestálý. V rámci session kolísá o jednotky až desítky kHz a mezi dny se posunul až o 21,5~kHz, zatímco Flipper řízený krystalem se prakticky nehnul. Vzdálenost a ruka měnily mediány příznaků většinou jen málo. Model, který vzdálenost z tréninku neznal, na ní ale majitele odmítal častěji.

Z modelů se mi nejvíce osvědčily hustotní v čele s Parzenovým odhadem a jeho fúzemi. Na testovací session v nasazení splnili všichni vítězové podmínku pro druhý faktor a odmítli Flipper vysílající na výchozí nosné. Útok se shodnou nosnou ani přehrání pomocí SDR jsem ale neověřil. Neznámé klíčky přijaly vítězné modely v souhrnu zhruba v 1 až 9~% případů, u podobných dvojic však výrazně častěji. Osobně mě překvapilo, jak velký byl odstup od metod jako Random Forest nebo SVM, které by člověk zkusil jako první. Jako druhý faktor proti Flipperu má podle mě otisk smysl. Jako samostatná ochrana proti podobnému klíčku však zatím nestačí.

V další práci bych se chtěl zaměřit především na silnějšího útočníka, tedy na Flipper se shodnou nosnou a na přehrání signálu pomocí SDR, protože právě tam se ukáže, co otisk skutečně vydrží. Zároveň chci sledovat teplotu a napětí baterií, abych zjistil, co drift klíčků způsobuje, a případně ho modelem kompenzovat. Smysl má také ověřit klíčky z jiné šarže a od jiných výrobců, zopakovat měření na dalším přijímači kvůli přenositelnosti otisků a přidat testovací sessions s delším časovým odstupem. Za zmínku stojí i návrat k neuronovým sítím a k automatickému nastavování zisku.

Celkově považuji cíl práce za splněný a výsledky v nasazení předčily má očekávání.
#literatura((
  [JAGANNATH, Anu; JAGANNATH, Jithin a KUMAR, Prem Sagar Pattanshetty Vasanth. A comprehensive survey on radio frequency (RF) fingerprinting: Traditional approaches, deep learning, and open challenges. _Computer Networks_. 2022, vol. 219, art. 109455. Dostupné z: #link("https://doi.org/10.1016/j.comnet.2022.109455").],
  [DANEV, Boris; LUECKEN, Heinrich; CAPKUN, Srdjan a EL DEFRAWY, Karim. Attacks on physical-layer identification. In: _Proceedings of the Third ACM Conference on Wireless Network Security_. ACM, 2010, s. 89–98. Dostupné z: #link("https://doi.org/10.1145/1741866.1741882").],
  [SPECHT, Donald F. Probabilistic neural networks. _Neural Networks_. 1990, vol. 3, no. 1, s. 109–118. Dostupné z: #link("https://doi.org/10.1016/0893-6080(90)90049-Q").],
  [IOFFE, Sergey. Probabilistic Linear Discriminant Analysis. In: _Computer Vision – ECCV 2006_. Berlin: Springer, 2006, s. 531–542. Dostupné z: #link("https://doi.org/10.1007/11744085_41").],
  [PEDREGOSA, Fabian et al. Scikit-learn: Machine Learning in Python. _Journal of Machine Learning Research_. 2011, vol. 12, s. 2825–2830.],
  [CLOPPER, C. J. a PEARSON, E. S. The use of confidence or fiducial limits illustrated in the case of the binomial. _Biometrika_. 1934, vol. 26, no. 4, s. 404–413. Dostupné z: #link("https://doi.org/10.1093/biomet/26.4.404").],
  [NOOELEC INC. _NESDR SMArTee_. Online. Dostupné z: #link("https://www.nooelec.com/store/sdr/nesdr-smartee.html"). [cit. 2026-12-14].],
))
