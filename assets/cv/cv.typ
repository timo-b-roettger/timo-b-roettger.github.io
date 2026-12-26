// The look of the PDF CV. The content is in content/cv.yml and the .bib file.
#let cv = yaml("/content/cv.yml")
#let metrics = yaml("/content/metrics.yml")
#let pubs = json("/.quarto/cv-publications.json")
#let accent = rgb("#2B7F77")
#let muted = rgb("#55605e")

#set document(title: "CV " + cv.name, author: cv.name, date: none)
#set page(paper: "a4", margin: (x: 2cm, top: 2cm, bottom: 2cm), footer: context [
  #set text(8pt, fill: muted)
  #cv.name #h(1fr) Updated #sys.inputs.at("updated", default: "") #h(1fr) #counter(page).display("1 / 1", both: true)
])
#set text(font: "Manrope", size: 9.5pt, lang: "en")
#set par(leading: 0.6em)

#let row(left, right) = grid(columns: (2.7cm, 1fr), column-gutter: 0.5cm, text(fill: muted, left), right)
#let heading-line(title) = {
  v(0.55cm, weak: true)
  block(breakable: false, above: 0pt, below: 0.4cm, {
    line(length: 100%, stroke: 1.2pt + accent)
    v(-0.15cm)
    text(14pt, weight: 700, title)
  })
}

#text(26pt, weight: 700, tracking: -0.02em, cv.name)
#v(-0.45cm)
#text(11pt, weight: 600, fill: accent, cv.role) \
#cv.department \
#cv.email #h(0.5cm) #link("https://" + cv.web, cv.web)

#for s in cv.sections {
  heading-line(s.title)
  for e in s.entries {
    block(breakable: false, below: 0.38cm, row(str(e.when), {
      grid(columns: (1fr, auto), column-gutter: 0.5cm, text(weight: 600, e.title), text(fill: muted, e.at("amount", default: "")))
      v(-0.62em)
      e.place
      if "note" in e { linebreak(); text(fill: muted, e.note) }
      if "duties" in e { linebreak(); text(8.5pt, fill: muted, e.duties) }
    }))
  }
}

#heading-line("Publications")
#cv.publication_summary.replace("{citations}", str(metrics.citations)).replace("{h_index}", str(metrics.h_index))
#v(0.3cm)
#for g in pubs {
  for (i, p) in g.items.enumerate() {
    block(breakable: false, below: 0.34cm, row(if i == 0 { text(weight: 600, g.label) } else [], {
      let title = text(weight: 600, p.title)
      if p.url != "" { link(p.url, title) } else { title }
      linebreak()
      for a in p.authors { if a.me { text(weight: 600, a.text) } else { a.text } }
      if p.venue != "" { linebreak(); text(fill: muted, p.venue) }
    }))
  }
}
