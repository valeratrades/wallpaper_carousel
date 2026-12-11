// Overlay payload is handed in whole by the caller as `--input overlay=<json>`.
#let data = json(bytes(sys.inputs.at("overlay", default: "{}")))

#let page-size = (
  width: data.at("width", default: 1920) * 1pt,
  height: data.at("height", default: 1080) * 1pt,
)

#let _inset = data.at("inset", default: (:))
/// Page margin: the region invisible on some display, plus `edge_padding`.
#let inset = (
  top: _inset.at("top", default: 0) * 1pt,
  bottom: _inset.at("bottom", default: 0) * 1pt,
  left: _inset.at("left", default: 0) * 1pt,
  right: _inset.at("right", default: 0) * 1pt,
)

/// Chart rows are drawn in `FillLevels`, which owns the private-use block from `0xF09E5` up.
#let _chart-row(line) = line != "" and line.codepoints().all(c => str.to-unicode(c) >= 0xF09E5)

// quotes in the config are hand-wrapped
// chart glyphs span exactly the ascender-to-descender box, so rows tile only when that is their line box
#let _lines(s) = s.split("\n").map(line => if _chart-row(line) {
  block(spacing: 0pt, text(top-edge: "ascender", bottom-edge: "descender", line))
} else {
  context block(spacing: par.leading, line)
}).join()

#let _hex-byte = range(256).map(b => ((if b < 16 { "0" } else { "" }) + str(b, base: 16), b)).to-dict()
// a package can't read files outside its own dir, so the photo travels hex-encoded inside the payload
#let _unhex(s) = bytes(range(0, s.len(), step: 2).map(i => _hex-byte.at(s.slice(i, i + 2))))

#let _year-progress(iso) = {
  let (y, m, d) = iso.split("-").map(int)
  let today = datetime(year: y, month: m, day: d)
  let total = datetime(year: today.year(), month: 12, day: 31).ordinal()
  let bar = 240pt
  box(width: bar, height: 6pt, radius: 3pt, fill: white.transparentize(70%), clip: true, align(left,
    box(width: bar * today.ordinal() / total, height: 100%, fill: white),
  ))
  h(10pt)
  str(total - today.ordinal()) + "d till EOY"
}

#let overlay() = align(right)[
  // `FillLevels` is named explicitly: several installed fonts claim the same private-use block, and automatic fallback picks among them per run
  #set text(font: ("DejaVu Sans Mono", "FillLevels"), fill: white)
  #set par(justify: false)
  #text(size: 28pt, _lines(data.at("quote", default: "")))
  #let author = data.at("author", default: none)
  #if author != none {
    text(size: 21pt, context block(spacing: par.leading, "© " + author))
  }
  #for stat in data.at("stats", default: ()) {
    block(above: 20pt, text(size: 20pt, _lines(stat)))
  }
  #let spotlight = data.at("spotlight", default: none)
  #if spotlight != none {
    let blurb = text(size: 20pt, _lines(spotlight.blurb))
    block(above: 20pt, if spotlight.photo == none { blurb } else {
      grid(columns: (1fr, auto), column-gutter: 20pt, align: top, blurb, image(_unhex(spotlight.photo), height: 140pt))
    })
  }
  #let today = data.at("today", default: none)
  #if today != none {
    block(above: 20pt, text(size: 20pt, _year-progress(today)))
  }
  #for line in data.at("stale", default: ()) {
    block(above: 12pt, text(size: 14pt, fill: rgb("#ffb000"), "⚠ " + line))
  }
]
