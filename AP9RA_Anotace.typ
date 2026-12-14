#set page(
  paper: "a4",
  margin: (x: 2.5cm, top: 2.5cm, bottom: 2.5cm),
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

#align(center)[
  #text(size: 15pt, weight: "bold")[Identifikace bezdrátových zařízení pomocí radiofrekvenčních otisků]

  #v(10pt)
  
  #text(size: 10pt, fill: luma(80))[Anotace projektu a odhadovaný časový plán]
]

#v(10pt)

== Anotace projektu

Semestrální projekt se zabývá výzkumem využití radiofrekvenčních otisků (RF Fingerprinting) jako doplňkového mechanismu ověření v přístupových systémech a identifikace IoT zařízení na fyzické vrstvě komunikace. Práce si klade za cíl navrhnout a experimentálně ověřit řetězec zpracování zahrnující akvizici signálu pomocí SDR (USRP N210 s deskou WBX), reverzní analýzu signálu za účelem extrakce příznaků a získání otisku a následnou klasifikaci.

Vzhledem k experimentální povaze problematiky je stanoveným cílem navrhnout model schopný binární klasifikace, tedy spolehlivě odlišit signál originálních bezdrátových klíčů od emulovaného vysílání útočníka (zařízení Flipper Zero). V závislosti na kvalitě extrahovaných parametrů a výsledcích úvodních měření bude zkoumána i náročnější úloha, a to vzájemná identifikace konkrétních originálních kusů hardwaru mezi sebou. Součástí projektu je také vyhodnocení praktických limitů metody, zejména vlivu měřicího prostředí a šumu na úspěšnost klasifikace.

#v(10pt)

== Technické a laboratorní zajištění

- *SDR:* Ettus Research USRP N210 (deska WBX)
- *Vysílače:* Vybrané bezdrátové klíče 10ks (zatím neobjednány)
- *Emulační hardware:* Flipper Zero (zatím neobjednán)
- *Měřicí prostředí:* Bezodrazová komora Frankonia, běžné laboratorní prostředí

#v(10pt)

== Harmonogram realizace projektu

#table(
  columns: (1.2fr, 3.8fr),
  stroke: 0.5pt + luma(180),
  inset: 8pt,
  fill: (col, row) => if row == 0 { luma(240) } else { none },
  align: (col, row) => if col == 0 { left + horizon } else { left + horizon },
  [*Časový interval*], [*Náplň etapy*],
  [05. 10. – 18. 10.], [Teoretická rešerše metod RF Fingerprintingu, příprava SDR softwarového prostředí (GNU Radio / Python) a návrh měřicího schématu.],
  [19. 10. – 01. 11.], [Prvotní měření pomocí USRP N210, spektrální a časová analýza signálu a návrh klasifikačních modelů.],
  [02. 11. – 15. 11.], [Extrakce příznaků signálu a testování kvality navržených klasifikačních modelů.],
  [16. 11. – 29. 11.], [Dle výsledků předchozích fází, měření dalších potřebných dat nebo testování dalších klasifikačních modelů.],
  [30. 11. – 13. 12.], [Vyhodnocení výsledků a sepsání závěrečné zprávy semestrální práce.]
)
