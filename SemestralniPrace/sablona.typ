#let oranzova = rgb(245, 120, 0)
#let zvyrazneni = rgb(254, 241, 227)
#let serif = "Times New Roman"
#let sans = "Arial"

#let zaklad(telo) = {
  set document(title: "Identifikace bezdrátových zařízení pomocí radiofrekvenčních otisků", author: "Martin Žůrek")
  set page(paper: "a4", margin: (inside: 3.5cm, outside: 2cm, y: 3.5cm))
  set text(font: serif, size: 12pt, lang: "cs", hyphenate: false)
  set par(justify: true, leading: 0.589em, spacing: 0.589em, first-line-indent: 0.8cm)
  set list(indent: 0.4cm, body-indent: 0.35cm, spacing: 0.75em)
  set enum(indent: 0.4cm, body-indent: 0.35cm, spacing: 0.75em)
  show list: set block(above: 0.9em, below: 0.9em)
  show enum: set block(above: 0.9em, below: 0.9em)

  set heading(numbering: (..n) => numbering("1.1", ..n))
  show heading: it => {
    let velikost = if it.level == 1 { 16pt } else if it.level == 2 { 14pt } else { 12pt }
    let mezera = if it.level == 1 { 0.8cm - 0.33cm } else { 1.3cm - 0.9cm }
    set text(font: sans, size: velikost, weight: "bold", hyphenate: false)
    set par(justify: false, first-line-indent: 0pt)
    let cislo = if it.numbering != none {
      box(width: if it.level == 1 { 0.8cm } else { 1.3cm }, counter(heading).display(it.numbering))
    }
    block(
      above: if it.level == 1 { 0pt } else { 26pt },
      below: if it.level == 1 { 30.5pt } else { 12pt },
      sticky: true,
      [#cislo#it.body],
    )
  }
  set figure(gap: 9pt)
  show figure: set block(above: 18pt, below: 18pt, breakable: false)
  show figure.where(kind: image): set figure(supplement: [Obr.])
  show figure.where(kind: table): set figure(supplement: [Tab.])
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.caption: it => {
    set align(left)
    set par(justify: false, first-line-indent: 0pt, leading: 0.45em)
    set text(font: sans, size: 9pt)
    block(width: 100%, {
      strong[#it.supplement #context it.counter.display(it.numbering): #it.body]
      linebreak()
      [(zdroj: vlastní)]
    })
  }

  set table(
    stroke: (x, y) => (
      top: if y == 0 { 1pt } else if y == 1 { 0.6pt } else { 0.25pt + luma(190) },
    ),
    inset: (x: 5pt, y: 4.5pt),
    fill: (x, y) => if y == 0 { luma(238) },
    align: left + horizon,
  )
  show table: set text(font: sans, size: 8.5pt, hyphenate: false)
  show table: set par(justify: false, first-line-indent: 0pt)
  show table.cell.where(y: 0): set text(weight: "bold")
  show table: it => block(stroke: (bottom: 1pt), it)

  telo
}

#let cislovani-stran() = context align(center, text(size: 10pt, str(here().page())))

#let titulni-strana(nazev, autor, rok, predmet) = page(margin: 0pt, footer: none)[
  #set text(top-edge: "baseline", bottom-edge: "baseline", hyphenate: false)
  #set par(justify: false, first-line-indent: 0pt)
  #let vpravo(y, telo, odsazeni: 1.21cm) = place(top + right, dx: -odsazeni, dy: y, telo)
  #let linka(y) = place(top + left, dx: 102.05pt, dy: y, line(length: 470.55pt, stroke: 2.2pt + oranzova))
  #for (i, radek) in nazev.enumerate() {
    vpravo(385.66pt + i * 26.71pt, text(font: sans, size: 20pt, weight: "bold", fill: oranzova, radek))
  }
  #linka(486.4pt)
  #vpravo(539.4pt, odsazeni: 2.71cm, text(font: sans, size: 17pt, autor))
  #vpravo(567.65pt, odsazeni: 2.71cm, text(font: sans, size: 17pt, weight: "bold")[Semestrální práce | #rok])
  #vpravo(593pt, odsazeni: 2.71cm, text(font: sans, size: 13pt, predmet))
  #linka(671.8pt)
  #vpravo(703.8pt, text(font: sans, size: 13pt, weight: "bold")[Univerzita Tomáše Bati ve Zlíně])
  #vpravo(725.45pt, text(font: sans, size: 12pt)[Fakulta aplikované informatiky])
  #linka(771pt)
  #place(top + left, dx: 430.87pt, dy: 804.2pt, image("sablona/logo_utb.png", width: 127.56pt))
]

#let nadpis-bez-cisla(nazev, obsah: false) = {
  pagebreak(weak: true)
  heading(level: 1, numbering: none, outlined: obsah, nazev)
}

#let kapitola(nazev, nova: true) = {
  if nova { pagebreak(weak: true) }
  heading(level: 1, nazev)
}

#let cast(pismeno, nazev) = {
  pagebreak(weak: true)
  [#metadata((pismeno: pismeno, nazev: nazev)) <cast>]
  block(below: 75pt, {
    set par(first-line-indent: 0pt, justify: false)
    set text(font: sans, size: 16pt, weight: "bold")
    [#pismeno #h(3pt) #upper(nazev)]
  })
}

#let radek-obsahu(telo, strana, tucne: false, odsazeni: 0pt, cil: none) = {
  set par(first-line-indent: 0pt, justify: false)
  block(above: if tucne { 9pt } else { 7pt }, below: 0pt, width: 100%, inset: (left: odsazeni),
    link(cil, text(weight: if tucne { "bold" } else { "regular" },
      [#telo#h(4pt)#box(width: 1fr, repeat([.], gap: 2.4pt))#h(4pt)#strana])))
}

#let obsah() = {
  nadpis-bez-cisla[Obsah]
  context {
    let cisloStrany(l) = str(l.page())
    let polozky = query(selector(heading).or(<cast>))
    for p in polozky {
      let misto = p.location()
      if p.func() == metadata {
        radek-obsahu([#p.value.pismeno #p.value.nazev], cisloStrany(misto), tucne: true, cil: misto)
      } else if p.outlined {
        let cislo = if p.numbering != none { numbering(p.numbering, ..counter(heading).at(misto)) + [ ] }
        radek-obsahu([#cislo#p.body], cisloStrany(misto), tucne: p.level == 1,
          odsazeni: if p.level == 1 { 0pt } else { 11.9pt }, cil: misto)
      }
    }
  }
}

#let seznam-figur(nazev, druh, zkratka) = {
  nadpis-bez-cisla(nazev, obsah: true)
  context {
    for f in query(figure.where(kind: druh)) {
      let misto = f.location()
      let n = numbering("1", ..f.counter.at(misto))
      radek-obsahu([#zkratka #n #h(5pt) #f.caption.body], str(misto.page()), tucne: true, cil: misto)
    }
  }
}

#let zkratky(polozky) = {
  nadpis-bez-cisla(obsah: true)[Seznam použitých symbolů a zkratek]
  set par(first-line-indent: 0pt, justify: false)
  grid(columns: (53.86pt, 1fr), row-gutter: 7pt, ..polozky.map(((z, v)) => ([#z], [#v])).flatten())
}

#let literatura(polozky) = {
  nadpis-bez-cisla(obsah: true)[Seznam použité literatury]
  set par(first-line-indent: 0pt, justify: false)
  set par(leading: 0.5em)
  grid(columns: (0.8cm, 1fr), row-gutter: 9pt,
    ..polozky.enumerate().map(((i, p)) => ([\[#(i + 1)\]], p)).flatten())
}

#let obr(soubor, popis, sirka: 100%) = figure(image(soubor, width: sirka), caption: popis, kind: image)

#let tab(popis, ..args) = figure(table(..args), caption: popis, kind: table)

#let snimek(soubor, popis, sirka: 85%) = obr("screenshots/" + soubor, popis, sirka: sirka)
