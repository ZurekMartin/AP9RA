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

#show raw: set text(font: "Menlo", size: 8.5pt)
#show heading.where(level: 2): set block(above: 14pt, below: 8pt)

#let term(body) = block(
  width: 100%,
  fill: luma(245),
  stroke: 0.5pt + luma(200),
  inset: 7pt,
  radius: 3pt,
  breakable: true,
  body,
)

#align(center)[
  #text(size: 15pt, weight: "bold")[Samostatný úkol – Negation, Zero Jump, Single Jump]
]

#v(8pt)

== 0. Úvod

- Nejprve jsem si vybral tři techniky z přednášek: *negation* (negace podmínky), *single jump* (vynucený skok) a *NOP* (odstranění skoku).
- Pomocí AI jsem si vygeneroval jednoduchý program  `crackme.c` s kontrolou hesla na kterém budu tyto techniky zkoušet.
- Následně jsem postupoval krok po kroku přímo v terminálu IDE.

== 1. Zdrojový kód `crackme.c`

#term[```c
#include <stdio.h>
#include <string.h>

int check_password(const char *input) {
    return strcmp(input, "UTB2026FAI") == 0;
}

int main(void) {
    char buf[64];
    printf("Zadejte heslo: ");
    if (fgets(buf, sizeof(buf), stdin) == NULL) return 1;
    buf[strcspn(buf, "\n")] = 0;

    if (check_password(buf)) {
        printf("PRISTUP POVOLEN\n");
    } else {
        printf("PRISTUP ZAMITNUT\n");
    }
    return 0;
}
```]

- Správné heslo je `UTB2026FAI`, výstup je buď `PRISTUP POVOLEN` nebo `PRISTUP ZAMITNUT`.

== 2. Kompilace zdrojáku

#term[```
% clang -O0 -o crackme crackme.c
% file crackme
crackme: Mach-O 64-bit executable arm64
```]

- Nejprve jsem program zkompiloval a zkontroloval jsem si že se vše zkompilovalo na správnou architekturu.

== 3. Test originální binárky

#term[```
% echo "UTB2026FAI" | ./crackme
% echo "spatne" | ./crackme
Zadejte heslo: PRISTUP POVOLEN
Zadejte heslo: PRISTUP ZAMITNUT
```]

- Rychlým testem zadání hesla jsem zkontroloval správnou funkčnost programu.

== 4. Hash originální binárky

#term[```
% shasum -a 256 crackme
a302a822d14e0b4ea027fd2497d21e831e17e50c505c7b537aaaa4bd8953e647  crackme
```]

- SHA-256 originálu před jakoukoli úpravou. Veškeré hashe jsou dostupné v souboru `hashes.txt`.

== 5. Disassembly funkce `check_password`

#term[```
% otool -tV crackme > crackme.asm
% grep -n -A 15 "_check_password:" crackme.asm
3:_check_password:
...                                                [prolog, 4-8]
9-0000000100000474      adrp    x1, 0 ; 0x100000000
10-0000000100000478     add     x1, x1, #0x5bc ; literal pool for: "UTB2026FAI"
11-000000010000047c     bl      0x100000580 ; symbol stub for: _strcmp
12-0000000100000480     subs    w8, w0, #0x0
13-0000000100000484     cset    w0, eq
14-0000000100000488     ldp     x29, x30, [sp, #0x10]
15-000000010000048c     add     sp, sp, #0x20
16-0000000100000490     ret
17-_main:
18-0000000100000494     sub     sp, sp, #0x70
```]

- Z výstupu je patrné, že heslo `"UTB2026FAI"` je uloženo v literal poolu na adrese `0x1000005bc`, na kterou se instrukce na `0x478` odkazuje.

== 6. Nalezení rozhodovací instrukce v `main`

#term[```
% grep -n -A 3 "bl.*_check_password" crackme.asm
50:0000000100000514     bl      _check_password
51-0000000100000518     cbz     w0, 0x100000530
52-000000010000051c     b       0x100000520
53-0000000100000520     adrp    x0, 0 ; 0x100000000
```]

- `check_password` neobsahuje podmíněný skok, hledal jsem proto v `main`.
- Na `0x100000518` je `cbz w0, 0x100000530` – rozhodovací instrukce, cíl patchů.

== 7. Adresa a offset v souboru

#term[```
% otool -l crackme | awk '/segname __TEXT$/{f=1} f{print} /^$/{f=0}'
  segname __TEXT
   vmaddr 0x0000000100000000
  fileoff 0
 ...                      [zbytek výpisu zkrácen]
```]

- `vmaddr = 0x100000000`, `fileoff = 0` → offset = adresa − `0x100000000`.

#term[```
% ADDR=0x100000518
% OFFSET=$((ADDR - 0x100000000))
% echo "ADDR=$ADDR OFFSET(dec)=$OFFSET"
ADDR=0x100000518 OFFSET(dec)=1304
% xxd -s $OFFSET -l 4 crackme
00000518: c000 0034                                ...4
```]

- Offset `1304` (`0x518`), bajty `c0 00 00 34` odpovídají `cbz w0, 0x100000530`.

== 8. Patch 1 – Negation (`cbz` → `cbnz`)

#term[```
% cp crackme crackme_patch1_negace
% printf '\xc0\x00\x00\x35' | dd of=crackme_patch1_negace \
  bs=1 seek=$OFFSET count=4 conv=notrunc
4+0 records in
4+0 records out
4 bytes transferred in 0.000141 secs (28369 bytes/sec)
% xxd -s $OFFSET -l 4 crackme_patch1_negace
00000518: c000 0035                                ...5
% codesign -s - -f crackme_patch1_negace
crackme_patch1_negace: replacing existing signature
```]

- `dd` přepsal 4 bajty na offsetu `1304`: `34` → `35`, `cbz` na `cbnz` (obrácená podmínka).
- Po patchi je nutný nový podpis (`codesign -s -`), jinak macOS binárku nespustí.

== 9. Patch 2 – Single Jump (`cbz` → `b`)

#term[```
% cp crackme crackme_patch2_jump
% printf '\x02\x00\x00\x14' | dd of=crackme_patch2_jump \
  bs=1 seek=$OFFSET count=4 conv=notrunc
4+0 records in
4+0 records out
4 bytes transferred in 0.000086 secs (46512 bytes/sec)
% xxd -s $OFFSET -l 4 crackme_patch2_jump
00000518: 0200 0014                                ....
% codesign -s - -f crackme_patch2_jump
crackme_patch2_jump: replacing existing signature
```]

- `cbz` nahrazen bezpodmínečným `b 0x100000520`, bajty `02 00 00 14`.

== 10. Patch 3 – NOP (varianta Zero Jump, `cbz` → `nop`)

#term[```
% cp crackme crackme_patch3_nop
% printf '\x1f\x20\x03\xd5' | dd of=crackme_patch3_nop \
  bs=1 seek=$OFFSET count=4 conv=notrunc
4+0 records in
4+0 records out
4 bytes transferred in 0.000118 secs (33898 bytes/sec)
% xxd -s $OFFSET -l 4 crackme_patch3_nop
00000518: 1f20 03d5                                . ..
% codesign -s - -f crackme_patch3_nop
crackme_patch3_nop: replacing existing signature
```]

- `cbz` nahrazen instrukcí `nop`, bajty `1f 20 03 d5`.

== 11. Test patchnutých binárek (špatné a správné heslo)

#term[```
% echo "spatne" | ./crackme_patch1_negace
% echo "spatne" | ./crackme_patch2_jump
% echo "spatne" | ./crackme_patch3_nop
Zadejte heslo: PRISTUP POVOLEN
Zadejte heslo: PRISTUP POVOLEN
Zadejte heslo: PRISTUP POVOLEN
% echo "UTB2026FAI" | ./crackme_patch1_negace
% echo "UTB2026FAI" | ./crackme_patch2_jump
% echo "UTB2026FAI" | ./crackme_patch3_nop
Zadejte heslo: PRISTUP ZAMITNUT
Zadejte heslo: PRISTUP POVOLEN
Zadejte heslo: PRISTUP POVOLEN
```]

- Se špatným heslem `spatne` dávají všechny tři patche `POVOLEN`.
- Se správným heslem `UTB2026FAI` dává *Negation* `ZAMITNUT`, *Single Jump* a *NOP* dál `POVOLEN`.

== 12. Hashe všech binárek

#term[```
% shasum -a 256 crackme crackme_patch1_negace \
  crackme_patch2_jump crackme_patch3_nop | tee hashes.txt
a302a822d14e0b4ea027fd2497d21e831e17e50c505c7b537aaaa4bd8953e647  crackme
266e625e5b5881ebbd650a7df3870da7673c49132f3d97cb6db7f5284829d931  crackme_patch1_negace
d9d58973d0716d121cdde5701c8bd0ac9a6f0e5a9c7a0a6e518b685e59c101bd  crackme_patch2_jump
7432d0dd0693cbdfd629a7694e2a845412e787db5bfa32681d4cfad8b5ff027b  crackme_patch3_nop
```]

- Hash originálu se nezměnil, ostatní tři se liší.

== 13. Kontrola instrukce po patchi

#term[```
% otool -tV crackme_patch1_negace | grep -A 1 "0000000100000518"
0000000100000518        cbnz    w0, 0x100000530
000000010000051c        b       0x100000520
% otool -tV crackme_patch2_jump | grep -A 1 "0000000100000518"
0000000100000518        b       0x100000520
000000010000051c        b       0x100000520
% otool -tV crackme_patch3_nop | grep -A 1 "0000000100000518"
0000000100000518        nop
000000010000051c        b       0x100000520
```]

- Na `0x100000518` je postupně `cbnz`, `b 0x100000520` a `nop`, podle plánu.

== 14. Souhrn

#table(
  columns: (1.1fr, 1.3fr, 1fr, 1.6fr),
  stroke: 0.5pt + luma(180),
  inset: 6pt,
  fill: (col, row) => if row == 0 { luma(240) } else { none },
  [*Technika*], [*Instrukce na `0x100000518`*], [*Bajty*], [*Chování (správné / špatné heslo)*],
  [originál], [`cbz w0, 0x100000530`], [`c0 00 00 34`], [`POVOLEN` / `ZAMITNUT`],
  [Negation], [`cbnz w0, 0x100000530`], [`c0 00 00 35`], [`ZAMITNUT` / `POVOLEN` (obráceně)],
  [Single Jump], [`b 0x100000520`], [`02 00 00 14`], [`POVOLEN` / `POVOLEN` (vždy)],
  [NOP], [`nop`], [`1f 20 03 d5`], [`POVOLEN` / `POVOLEN` (vždy)],
)
