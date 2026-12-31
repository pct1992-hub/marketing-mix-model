#show link: set text(fill: rgb("#1f6fd0"))
#show heading.where(level: 1): set text(size: 11.5pt)
#show heading.where(level: 1): set block(above: 1.05em, below: 0.55em)
#show table.cell.where(y: 0): set text(weight: "semibold")
#set text(hyphenate: false)
#set par(justify: false, leading: 0.55em, spacing: 0.75em)
#set list(spacing: 0.5em)
#set enum(spacing: 0.5em)
#set table(inset: (x: 5pt, y: 3.4pt), stroke: none)
#let tile(label, big, small) = block(width: 100%, height: 100%, fill: rgb("#f3f6fb"), radius: 4pt, inset: (x: 9pt, y: 7pt))[
  #set par(spacing: 0.55em)
  #text(size: 8.5pt, weight: "semibold")[#label] \
  #v(1pt)
  #text(size: 16pt, weight: "bold", fill: rgb("#1a5fb4"))[#big] \
  #v(1pt)
  #text(size: 8.3pt, fill: rgb("#4d4d4d"))[#small]
]
