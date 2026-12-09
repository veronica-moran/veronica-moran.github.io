// Simple numbering for non-book documents
#let equation-numbering = "(1)"
#let callout-numbering = "1"
#let subfloat-numbering(n-super, subfloat-idx) = {
  numbering("1a", n-super, subfloat-idx)
}

// Theorem configuration for theorion
// Simple numbering for non-book documents (no heading inheritance)
#let theorem-inherited-levels = 0

// Theorem numbering format (can be overridden by extensions for appendix support)
// This function returns the numbering pattern to use
#let theorem-numbering(loc) = "1.1"

// Default theorem render function
#let theorem-render(prefix: none, title: "", full-title: auto, body) = {
  if full-title != "" and full-title != auto and full-title != none {
    strong[#full-title.]
    h(0.5em)
  }
  body
}
// Some definitions presupposed by pandoc's typst output.
#let content-to-string(content) = {
  if content.has("text") {
    content.text
  } else if content.has("children") {
    content.children.map(content-to-string).join("")
  } else if content.has("body") {
    content-to-string(content.body)
  } else if content == [ ] {
    " "
  }
}

#let horizontalrule = line(start: (25%,0%), end: (75%,0%))

#let endnote(num, contents) = [
  #stack(dir: ltr, spacing: 3pt, super[#num], contents)
]

#show terms.item: it => block(breakable: false)[
  #text(weight: "bold")[#it.term]
  #block(inset: (left: 1.5em, top: -0.4em))[#it.description]
]

// Some quarto-specific definitions.

#show raw.where(block: true): set block(
    fill: luma(230),
    width: 100%,
    inset: 8pt,
    radius: 2pt
  )

#let block_with_new_content(old_block, new_content) = {
  let fields = old_block.fields()
  let _ = fields.remove("body")
  if fields.at("below", default: none) != none {
    // TODO: this is a hack because below is a "synthesized element"
    // according to the experts in the typst discord...
    fields.below = fields.below.abs
  }
  block.with(..fields)(new_content)
}

#let empty(v) = {
  if type(v) == str {
    // two dollar signs here because we're technically inside
    // a Pandoc template :grimace:
    v.matches(regex("^\\s*$")).at(0, default: none) != none
  } else if type(v) == content {
    if v.at("text", default: none) != none {
      return empty(v.text)
    }
    for child in v.at("children", default: ()) {
      if not empty(child) {
        return false
      }
    }
    return true
  }

}

// Subfloats
// This is a technique that we adapted from https://github.com/tingerrr/subpar/
#let quartosubfloatcounter = counter("quartosubfloatcounter")

#let quarto_super(
  kind: str,
  caption: none,
  label: none,
  supplement: str,
  position: none,
  subcapnumbering: "(a)",
  body,
) = {
  context {
    let figcounter = counter(figure.where(kind: kind))
    let n-super = figcounter.get().first() + 1
    set figure.caption(position: position)
    [#figure(
      kind: kind,
      supplement: supplement,
      caption: caption,
      {
        show figure.where(kind: kind): set figure(numbering: _ => {
          let subfloat-idx = quartosubfloatcounter.get().first() + 1
          subfloat-numbering(n-super, subfloat-idx)
        })
        show figure.where(kind: kind): set figure.caption(position: position)

        show figure: it => {
          let num = numbering(subcapnumbering, n-super, quartosubfloatcounter.get().first() + 1)
          show figure.caption: it => block({
            num.slice(2) // I don't understand why the numbering contains output that it really shouldn't, but this fixes it shrug?
            [ ]
            it.body
          })

          quartosubfloatcounter.step()
          it
          counter(figure.where(kind: it.kind)).update(n => n - 1)
        }

        quartosubfloatcounter.update(0)
        body
      }
    )#label]
  }
}

// callout rendering
// this is a figure show rule because callouts are crossreferenceable
#show figure: it => {
  if type(it.kind) != str {
    return it
  }
  let kind_match = it.kind.matches(regex("^quarto-callout-(.*)")).at(0, default: none)
  if kind_match == none {
    return it
  }
  let kind = kind_match.captures.at(0, default: "other")
  kind = upper(kind.first()) + kind.slice(1)
  // now we pull apart the callout and reassemble it with the crossref name and counter

  // when we cleanup pandoc's emitted code to avoid spaces this will have to change
  let old_callout = it.body.children.at(1).body.children.at(1)
  let old_title_block = old_callout.body.children.at(0)
  let children = old_title_block.body.body.children
  let old_title = if children.len() == 1 {
    children.at(0)  // no icon: title at index 0
  } else {
    children.at(1)  // with icon: title at index 1
  }

  // TODO use custom separator if available
  // Use the figure's counter display which handles chapter-based numbering
  // (when numbering is a function that includes the heading counter)
  let callout_num = it.counter.display(it.numbering)
  let new_title = if empty(old_title) {
    [#kind #callout_num]
  } else {
    [#kind #callout_num: #old_title]
  }

  let new_title_block = block_with_new_content(
    old_title_block,
    block_with_new_content(
      old_title_block.body,
      if children.len() == 1 {
        new_title  // no icon: just the title
      } else {
        children.at(0) + new_title  // with icon: preserve icon block + new title
      }))

  align(left, block_with_new_content(old_callout,
    block(below: 0pt, new_title_block) +
    old_callout.body.children.at(1)))
}

// 2023-10-09: #fa-icon("fa-info") is not working, so we'll eval "#fa-info()" instead
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black, body_background_color: white) = {
  block(
    breakable: false, 
    fill: background_color, 
    stroke: (paint: icon_color, thickness: 0.5pt, cap: "round"), 
    width: 100%, 
    radius: 2pt,
    block(
      inset: 1pt,
      width: 100%, 
      below: 0pt, 
      block(
        fill: background_color,
        width: 100%,
        inset: 8pt)[#if icon != none [#text(icon_color, weight: 900)[#icon] ]#title]) +
      if(body != []){
        block(
          inset: 1pt, 
          width: 100%, 
          block(fill: body_background_color, width: 100%, inset: 8pt, body))
      }
    )
}


// syntax highlighting functions from skylighting:
/* Function definitions for syntax highlighting generated by skylighting: */
#let EndLine() = raw("\n")
#let Skylighting(fill: none, number: false, start: 1, sourcelines) = {
   let blocks = []
   let lnum = start - 1
   let bgcolor = rgb("#f1f3f5")
   for ln in sourcelines {
     if number {
       lnum = lnum + 1
       blocks = blocks + box(width: if start + sourcelines.len() > 999 { 30pt } else { 24pt }, text(fill: rgb("#aaaaaa"), [ #lnum ]))
     }
     blocks = blocks + ln + EndLine()
   }
   block(fill: bgcolor, width: 100%, inset: 8pt, radius: 2pt, blocks)
}
#let AlertTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let AnnotationTok(s) = text(fill: rgb("#5e5e5e"),raw(s))
#let AttributeTok(s) = text(fill: rgb("#657422"),raw(s))
#let BaseNTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let BuiltInTok(s) = text(fill: rgb("#003b4f"),raw(s))
#let CharTok(s) = text(fill: rgb("#20794d"),raw(s))
#let CommentTok(s) = text(fill: rgb("#5e5e5e"),raw(s))
#let CommentVarTok(s) = text(style: "italic",fill: rgb("#5e5e5e"),raw(s))
#let ConstantTok(s) = text(fill: rgb("#8f5902"),raw(s))
#let ControlFlowTok(s) = text(weight: "bold",fill: rgb("#003b4f"),raw(s))
#let DataTypeTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let DecValTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let DocumentationTok(s) = text(style: "italic",fill: rgb("#5e5e5e"),raw(s))
#let ErrorTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let ExtensionTok(s) = text(fill: rgb("#003b4f"),raw(s))
#let FloatTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let FunctionTok(s) = text(fill: rgb("#4758ab"),raw(s))
#let ImportTok(s) = text(fill: rgb("#00769e"),raw(s))
#let InformationTok(s) = text(fill: rgb("#5e5e5e"),raw(s))
#let KeywordTok(s) = text(weight: "bold",fill: rgb("#003b4f"),raw(s))
#let NormalTok(s) = text(fill: rgb("#003b4f"),raw(s))
#let OperatorTok(s) = text(fill: rgb("#5e5e5e"),raw(s))
#let OtherTok(s) = text(fill: rgb("#003b4f"),raw(s))
#let PreprocessorTok(s) = text(fill: rgb("#ad0000"),raw(s))
#let RegionMarkerTok(s) = text(fill: rgb("#003b4f"),raw(s))
#let SpecialCharTok(s) = text(fill: rgb("#5e5e5e"),raw(s))
#let SpecialStringTok(s) = text(fill: rgb("#20794d"),raw(s))
#let StringTok(s) = text(fill: rgb("#20794d"),raw(s))
#let VariableTok(s) = text(fill: rgb("#111111"),raw(s))
#let VerbatimStringTok(s) = text(fill: rgb("#20794d"),raw(s))
#let WarningTok(s) = text(style: "italic",fill: rgb("#5e5e5e"),raw(s))



#let article(
  title: none,
  subtitle: none,
  authors: none,
  keywords: (),
  date: none,
  abstract-title: none,
  abstract: none,
  thanks: none,
  cols: 1,
  lang: "en",
  region: "US",
  font: none,
  fontsize: 11pt,
  title-size: 1.5em,
  subtitle-size: 1.25em,
  heading-family: none,
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: 0.65em,
  mathfont: none,
  codefont: none,
  linestretch: 1,
  sectionnumbering: none,
  linkcolor: none,
  citecolor: none,
  filecolor: none,
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  doc,
) = {
  // Set document metadata for PDF accessibility
  set document(title: title, keywords: keywords)
  set document(
    author: authors.map(author => content-to-string(author.name)).join(", ", last: " & "),
  ) if authors != none and authors != ()
  set par(
    justify: true,
    leading: linestretch * 0.65em
  )
  set text(lang: lang,
           region: region,
           size: fontsize)
  set text(font: font) if font != none
  show math.equation: set text(font: mathfont) if mathfont != none
  show raw: set text(font: codefont) if codefont != none

  set heading(numbering: sectionnumbering)

  show link: set text(fill: rgb(content-to-string(linkcolor))) if linkcolor != none
  show ref: set text(fill: rgb(content-to-string(citecolor))) if citecolor != none
  show link: this => {
    if filecolor != none and type(this.dest) == label {
      text(this, fill: rgb(content-to-string(filecolor)))
    } else {
      text(this)
    }
   }

  let has-title-block = title != none or (authors != none and authors != ()) or date != none or abstract != none
  if has-title-block {
    place(
      top,
      float: true,
      scope: "parent",
      clearance: 4mm,
      block(below: 1em, width: 100%)[

        #if title != none {
          align(center, block(inset: 2em)[
            #set par(leading: heading-line-height) if heading-line-height != none
            #set text(font: heading-family) if heading-family != none
            #set text(weight: heading-weight)
            #set text(style: heading-style) if heading-style != "normal"
            #set text(fill: heading-color) if heading-color != black

            #text(size: title-size)[#title #if thanks != none {
              footnote(thanks, numbering: "*")
              counter(footnote).update(n => n - 1)
            }]
            #(if subtitle != none {
              parbreak()
              text(size: subtitle-size)[#subtitle]
            })
          ])
        }

        #if authors != none and authors != () {
          let count = authors.len()
          let ncols = calc.min(count, 3)
          grid(
            columns: (1fr,) * ncols,
            row-gutter: 1.5em,
            ..authors.map(author =>
                align(center)[
                  #author.name \
                  #author.affiliation \
                  #author.email
                ]
            )
          )
        }

        #if date != none {
          align(center)[#block(inset: 1em)[
            #date
          ]]
        }

        #if abstract != none {
          block(inset: 2em)[
          #text(weight: "semibold")[#abstract-title] #h(1em) #abstract
          ]
        }
      ]
    )
  }

  if toc {
    let title = if toc_title == none {
      auto
    } else {
      toc_title
    }
    block(above: 0em, below: 2em)[
    #outline(
      title: toc_title,
      depth: toc_depth,
      indent: toc_indent
    );
    ]
  }

  doc
}

#set table(
  inset: 6pt,
  stroke: none
)
#let brand-color = (:)
#let brand-color-background = (:)
#let brand-logo = (:)

#set page(
  paper: "us-letter",
  margin: (x: 1.25in, y: 1.25in),
  numbering: "1",
  columns: 1,
)

#show: doc => article(
  title: [Ocean Cultivation: Farming of the Future?],
  authors: (
    ( name: [Veronica Moran],
      affiliation: [Master of Environmental Data Science Program at Bren UCSB],
      email: [] ),
    ),
  date: [2026-11-24],
  toc_title: [Table of contents],
  toc_depth: 3,
  doc,
)

#figure([
#box(image("oyster_farm.jpeg"))
], caption: figure.caption(
position: bottom, 
[
Researcher surveys an intertidal oyster farm in Washington. Photo: NOAA Fisheries.
]), 
kind: "quarto-float-fig", 
supplement: "Figure", 
)


= Background
<background>
As global seafood demand continues to increase, marine aquaculture expansion is being assessed as an economically and resource-efficient way to meet those needs @nccos2021. Marine aquaculture consists of breeding, rearing, and harvesting marine animals and plants @noaa_aquaculture. Constraints for potential marine aquaculture include depth, temperature, dissolved oxygen, phytoplankton availability, shipping traffic, oil rigs, and marine protected areas @gentry2017. The U.S. Exclusive Economic Zone (EEZ) extends no more than 200 nautical miles from the U.S. territorial sea baseline, and the U.S. has sovereign rights to explore, exploit, conserve, and manage natural resources within that boundary @noaa_eez. Within these federal waters, NOAA is identifying Aquaculture Opportunity Areas, regions evaluated as suitable for sustainable commercial aquaculture @nccos2021.

Responsibly managed commercial aquaculture has been identified as an environmentally sustainable method for producing protein @noaa_aquaculture. However, sustainability and affordability depend on cultivating species with low resource requirements, regulations that protect natural resources and communities, and limiting impacts on water quality, wild fish populations, and local fisheries @nebeker2020.

The environmental impacts of aquaculture vary widely depending on the species farmed and the #link("https://oceana.org/wp-content/uploads/sites/18/994812/Aquaculutre_InfographicFinal.jpg")[methods used]. Finfish cultivation affects the local environment through excess waste and nutrients, the spread of parasites and disease to wild fish, and escaped fish that compete and interbreed with wild populations @nebeker2020. Offshore farms can also affect marine wildlife through entanglement and marine debris @bath2023.

Bivalves are filter feeders that require fewer resources to grow. They remove phytoplankton, organic matter, and excess nutrients from the water, improving water clarity and quality @noaa_oyster. Bivalve aquaculture farms can function as reefs, creating habitat for fish and invertebrates .

#figure([
#box(image("oyster_bottom.jpg", width: 70.0%))
], caption: figure.caption(
position: bottom, 
[
Cluster of bottom-culture oysters in eelgrass. Photo: NOAA Fisheries.
]), 
kind: "quarto-float-fig", 
supplement: "Figure", 
)


Bivalve cultivation can also have some negative environmental impacts @ferriss2019. These farms can impact eelgrass beds, which provide important habitat for many marine species . Different growing methods can have varying effects on eelgrass . Off-bottom aquaculture can reduce light reaching the seafloor, decreasing eelgrass reproduction, density, and percent cover, but it can also stabilize sediment . On-bottom aquaculture can compete with eelgrass for space, decreasing its density and biomass, but it may also increase eelgrass growth .

When evaluating regions of the EEZ for potential Aquaculture Opportunity Areas, it is important to consider not only species suitability but also other environmental constraints, placement, and scale of aquaculture operations to minimize impacts on surrounding marine ecosystems.

= Purpose
<purpose>
#emph[This analysis uses raster reclassification, map algebra, and zonal statistics to identify and compare suitable habitat for oyster and Pacific calico scallop aquaculture within West Coast EEZ regions. A function was created to calculate and map suitable habitat based on species-specific temperature and depth requirements, allowing the workflow to be applied to other species. The limitations and potential environmental impacts of expanding ocean cultivation are also considered.]

= Data and Methods
<data-and-methods>
== Libraries
<libraries>
R libraries used in this analysis:

- #NormalTok("sf");
- #NormalTok("terra");
- #NormalTok("tidyverse");
- #NormalTok("tmap");
- #NormalTok("here");
- #NormalTok("gt");

#block[
#Skylighting(([#FunctionTok("library");#NormalTok("(sf)");],
[#FunctionTok("library");#NormalTok("(terra)");],
[#FunctionTok("library");#NormalTok("(tidyverse)");],
[#FunctionTok("library");#NormalTok("(tmap)");],
[#FunctionTok("library");#NormalTok("(here)");],
[#FunctionTok("library");#NormalTok("(gt)");],));
]
== Data Sources
<data-sources>
=== Species Suitability: Depth and Sea Surface Temperature
<species-suitability-depth-and-sea-surface-temperature>
This analysis compares a well-established aquaculture species, oysters (#emph[Crassostrea] spp.), with a potential new one, the Pacific calico scallop (#emph[Argopecten ventricosus]).

Oysters can tolerate a wide range of environmental conditions and have relatively fast growth rates, making them suitable for aquaculture @noaa_oyster. A single oyster can filter up to 50 gallons of water per day .

The Pacific calico scallop was selected from SeaLifeBase's list of species with potential for U.S. aquaculture, which identifies it as native to the U.S. and farmed commercially elsewhere but rarely or never cultivated locally @sealifebase2024.

Temperature and depth suitable ranges for oysters and Pacific calico scallop were obtained from the #link("https://www.sealifebase.ca/search.php?__cf_chl_tk=dcPyoh_45Iaw0CJFNn99f7C3VRL3d8fprSGSM7dbyY4-1794201298-1.0.1.1-X51KmLlZhcEOIGMnNls7ti8ydyLM.wHWBIRZtwkrn3U")[SeaLifeBase website].

#block[
#Skylighting(([#NormalTok("oysters_sr ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("list");#NormalTok("(");],
[#NormalTok("  ");#AttributeTok("species_name =");#NormalTok(" ");#StringTok("\"Oysters\"");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("min_sst =");#NormalTok(" ");#DecValTok("11");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("max_sst =");#NormalTok(" ");#DecValTok("30");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("min_depth =");#NormalTok(" ");#SpecialCharTok("-");#DecValTok("70");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("max_depth =");#NormalTok(" ");#DecValTok("0");],
[#NormalTok(")");],
[],
[#NormalTok("scallop_sr ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("list");#NormalTok("(");],
[#NormalTok("  ");#AttributeTok("species_name =");#NormalTok(" ");#StringTok("\"Pacific calico scallop\"");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("min_sst =");#NormalTok(" ");#DecValTok("11");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("max_sst =");#NormalTok(" ");#FloatTok("28.5");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("min_depth =");#NormalTok(" ");#SpecialCharTok("-");#DecValTok("180");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("max_depth =");#NormalTok(" ");#DecValTok("0");],
[#NormalTok(")");],));
]
#{set text(font: ("Helvetica", "Arial", "sans-serif", "Apple Color Emoji") , size: 12pt);table(
  columns: (20%, 20%, 20%, 20%, 20%),
  align: (center,center,center,center,center,),
  table.header(table.cell(align: center, colspan: 5, fill: rgb("#edf2f2"), stroke: (bottom: (paint: rgb("#d3d3d3"), thickness: 1.5pt)))[#set text(size: 1.25em , weight: "bold" , fill: rgb("#333333"));
    Species Suitability Ranges],
    table.cell(align: bottom + center, rowspan: 2, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Species], table.cell(align: center, colspan: 2, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "regular" , fill: rgb("#333333"));
    #block[
    Sea Surface Temperature (°C)
    ]], table.cell(align: center, colspan: 2, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "regular" , fill: rgb("#333333"));
    #block[
    Depth (m)
    ]],
    table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Minimum], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Maximum], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Minimum], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Maximum],),
  table.hline(),
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Oysters], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[11], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[30], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[−70], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[0],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Pacific calico scallop], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[11], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[28.5], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[−180], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[0],
)}
=== Exclusive Economic Zones
<exclusive-economic-zones>
Exclusive Economic Zone boundaries, which mark the waters where the U.S. manages marine resources, were obtained from #link("https://www.marineregions.org/eez.php")[Marineregions.org]. The West Coast EEZ is divided into five regions of interest: Washington, Oregon, Northern California, Central California, and Southern California.

#block[
#Skylighting(([#NormalTok("regions ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("st_read");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/wc_regions_clean.shp\"");#NormalTok("))");],));
]
=== Bathymetry
<bathymetry>
#link("https://www.gebco.net/data-products/gridded-bathymetry-data#area")[General Bathymetric Chart of the Oceans (GEBCO)] bathymetry data were used to identify waters within each species' suitable depth range.

#block[
#Skylighting(([#NormalTok("depth ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/depth.tif\"");#NormalTok("))");],));
]
=== Sea Surface Temperature
<sea-surface-temperature>
Annual average sea surface temperature (SST) rasters for 2008--2012 from #link("https://coralreefwatch.noaa.gov/product/5km/index_5km_ssta.php")[NOAA's 5km Daily Global Satellite Sea Surface Temperature Anomaly v3.1] were used to identify waters within each species' suitable temperature range.

#block[
#Skylighting(([#CommentTok("# Reading in rasters and shapefile");],
[],
[#NormalTok("annual_temp_08 ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/average_annual_sst_2008.tif\"");#NormalTok("))");],
[],
[#NormalTok("annual_temp_09 ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/average_annual_sst_2009.tif\"");#NormalTok("))");],
[],
[#NormalTok("annual_temp_10 ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/average_annual_sst_2010.tif\"");#NormalTok("))");],
[],
[#NormalTok("annual_temp_11 ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/average_annual_sst_2011.tif\"");#NormalTok("))");],
[],
[#NormalTok("annual_temp_12 ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("rast");#NormalTok("(");#FunctionTok("here");#NormalTok("(");#StringTok("\"posts/2026-11-24-eez-aquaculture/data/average_annual_sst_2012.tif\"");#NormalTok("))");],
[],
[#CommentTok("# Stacking temperature rasters");],
[#NormalTok("temp_stack ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("c");#NormalTok("(annual_temp_08, annual_temp_09, annual_temp_10, annual_temp_11, annual_temp_12)");],));
]
== Analysis Workflow
<analysis-workflow>
=== Aligning the Rasters
<aligning-the-rasters>
To find suitable areas that meet each species' temperature and depth requirements, both datasets needed to use the same map projection and align on the same grid.

Sea surface temperature rasters were reprojected to match the bathymetry CRS, averaged across 2008--2012, and converted from Kelvin to degrees Celsius. The bathymetry raster was then cropped and resampled to match the SST raster's extent, resolution, and alignment, so the two layers could be combined cell by cell using map algebra. Checks confirmed that both rasters share the same resolution, extent, and CRS.

#block[
#Skylighting(([#CommentTok("# Checking if coordinate reference systems match");],
[#ControlFlowTok("if");#NormalTok(" (");#FunctionTok("st_crs");#NormalTok("(regions) ");#SpecialCharTok("==");#NormalTok(" ");#FunctionTok("st_crs");#NormalTok("(depth)) {");],
[#NormalTok("  ");#FunctionTok("print");#NormalTok("(");#StringTok("\"Coordinate reference systems match\"");#NormalTok(")");],
[#NormalTok("} ");#ControlFlowTok("else");#NormalTok(" {");],
[#NormalTok("  ");#FunctionTok("warning");#NormalTok("(");#StringTok("\"Updating regions CRS to match bathymetry CRS\"");#NormalTok(")");],
[],
[#NormalTok("   ");#CommentTok("# Transform EEZ regions (vector) to match depth CRS,");],
[#NormalTok("  regions ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("st_transform");#NormalTok("(");],
[#NormalTok("    regions,");],
[#NormalTok("    ");#FunctionTok("crs");#NormalTok("(depth)");],
[#NormalTok("  )");],
[#NormalTok("}");],
[],
[],
[#ControlFlowTok("if");#NormalTok(" (");#FunctionTok("crs");#NormalTok("(temp_stack) ");#SpecialCharTok("==");#NormalTok(" ");#FunctionTok("crs");#NormalTok("(depth)) {");],
[#NormalTok("  ");#FunctionTok("print");#NormalTok("(");#StringTok("\"Coordinate reference systems match\"");#NormalTok(")");],
[#NormalTok("} ");#ControlFlowTok("else");#NormalTok(" {");],
[#NormalTok("  ");#FunctionTok("warning");#NormalTok("(");#StringTok("\"Updating coordinate reference system to match\"");#NormalTok(")");],
[#NormalTok("  ");],
[#NormalTok("  ");#CommentTok("# Transform raster to match depth CRS");],
[#NormalTok("  temp_stack ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("project");#NormalTok("(");],
[#NormalTok("    temp_stack,");],
[#NormalTok("    ");#FunctionTok("crs");#NormalTok("(depth)");],
[#NormalTok("  )");],
[#NormalTok("}");],
[],
[],
[],
[],
[#CommentTok("# Mean SST from 2008-2012");],
[#NormalTok("mean_sst ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("app");#NormalTok("(temp_stack, mean, ");#AttributeTok("na.rm =");#NormalTok(" ");#ConstantTok("TRUE");#NormalTok(")");],
[],
[#CommentTok("# Convert mean SST from Kelvin to Celsius");],
[#NormalTok("mean_sst ");#OtherTok("<-");#NormalTok(" mean_sst ");#SpecialCharTok("-");#NormalTok(" ");#FloatTok("273.15");],
[],
[#CommentTok("# Crop depth to SST extent");],
[#NormalTok("depth_crop ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("crop");#NormalTok("(depth, mean_sst)");],
[],
[#CommentTok("# Resample cropped depth to match SST resolution and alignment");],
[#NormalTok("depth_resampled ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("resample");#NormalTok("(");],
[#NormalTok("  depth_crop,");],
[#NormalTok("  mean_sst,");],
[#NormalTok("  ");#AttributeTok("method =");#NormalTok(" ");#StringTok("\"bilinear\"");],
[#NormalTok(")");],
[],
[],
[],
[],
[#CommentTok("# Checking resolution, extent, and crs");],
[],
[#CommentTok("# Check Resolution");],
[#ControlFlowTok("if");#NormalTok(" (");#FunctionTok("all");#NormalTok("(");#FunctionTok("res");#NormalTok("(depth_resampled) ");#SpecialCharTok("==");#NormalTok(" ");#FunctionTok("res");#NormalTok("(mean_sst))) {");],
[#NormalTok("  ");#FunctionTok("print");#NormalTok("(");#StringTok("\"Resolutions match\"");#NormalTok(")");],
[#NormalTok("} ");#ControlFlowTok("else");#NormalTok(" {");],
[#NormalTok("  ");#FunctionTok("warning");#NormalTok("(");#StringTok("\"Resolutions don't match\"");#NormalTok(")");],
[#NormalTok("}");],
[],
[#CommentTok("# Check Resolution");],
[#ControlFlowTok("if");#NormalTok(" (");#FunctionTok("all");#NormalTok("(");#FunctionTok("res");#NormalTok("(depth_resampled) ");#SpecialCharTok("==");#NormalTok(" ");#FunctionTok("res");#NormalTok("(mean_sst))) {");],
[#NormalTok("  ");#FunctionTok("print");#NormalTok("(");#StringTok("\"Extents match\"");#NormalTok(")");],
[#NormalTok("} ");#ControlFlowTok("else");#NormalTok(" {");],
[#NormalTok("  ");#FunctionTok("warning");#NormalTok("(");#StringTok("\"Extents don't match\"");#NormalTok(")");],
[#NormalTok("}");],
[],
[#CommentTok("# Check crs");],
[],
[#ControlFlowTok("if");#NormalTok(" (");#FunctionTok("crs");#NormalTok("(depth) ");#SpecialCharTok("==");#NormalTok(" ");#FunctionTok("crs");#NormalTok("(mean_sst)) {");],
[#NormalTok("  ");#FunctionTok("print");#NormalTok("(");#StringTok("\"Coordinate reference systems match\"");#NormalTok(")");],
[#NormalTok("} ");#ControlFlowTok("else");#NormalTok(" {");],
[#NormalTok("  ");#FunctionTok("warning");#NormalTok("(");#StringTok("\"Coordinate reference systems to don't match\"");#NormalTok(")}");],
[],
[#CommentTok("# Check if depth and SST can be stacked");],
[#NormalTok("depth_sst ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("c");#NormalTok("(depth_resampled, mean_sst)");],));
]
=== Measuring Area Within Each Region
<measuring-area-within-each-region>
To identify the total suitable area within each region, each grid cell within the EEZ needed to be labeled by region and given an area.

EEZ region polygons were rasterized using region ID to match the SST raster. Cell area was calculated in square kilometers and masked to EEZ boundaries.

#block[
#Skylighting(([#CommentTok("# Rasterizing EEZ regions using region IDs");],
[#NormalTok("region_rast ");#OtherTok("<-");#NormalTok(" terra");#SpecialCharTok("::");#FunctionTok("rasterize");#NormalTok("(regions, mean_sst, ");#AttributeTok("field =");#NormalTok(" ");#StringTok("\"rgn_id\"");#NormalTok(")");],
[],
[#CommentTok("# Calculating cell area as km^2");],
[#NormalTok("cell_area ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("cellSize");#NormalTok("(mean_sst) ");#SpecialCharTok("/");#NormalTok(" ");#FloatTok("1e6");],
[],
[#CommentTok("# Masking cell sizes to EEZ regions");],
[#NormalTok("eez_cell_area");#OtherTok("<-");#NormalTok(" ");#FunctionTok("mask");#NormalTok("(cell_area, regions)");],));
]
=== Creating a Function
<creating-a-function>
A function was created to make the analysis reproducible using the known suitable temperature and depth ranges of any species. The function finds locations where both temperature and depth fall within a species' suitable range, then totals that area for each region.

This function calculated and mapped suitable EEZ habitat for oysters and the Pacific calico scallop, using the following arguments:

- #NormalTok("min_sst"); - minimum suitable sea surface temperature (°C)
- #NormalTok("max_sst"); - maximum suitable sea surface temperature (°C)
- #NormalTok("min_depth"); - minimum suitable depth (m, negative below sea level)
- #NormalTok("max_depth"); - maximum suitable depth (m)
- #NormalTok("species_name"); - species name used to label the map and table

The SST and depth rasters were reclassified, assigning suitable cells a value of 1 and unsuitable cells 0. The two suitability rasters were then multiplied together, and only cells that met both SST and depth suitability remained assigned as 1. Unsuitable cells were converted to NA, and suitable cells were multiplied by the cell area. Suitable habitat area was then summed within each EEZ region using zonal statistics, joined with the EEZ shapefile, and returned as a map and summary table.

#block[
#Skylighting(([#CommentTok("# Function for creating mapping suitable Exclusive Economic Zones for Aquaculture");],
[#NormalTok("suitable_eez ");#OtherTok("<-");#NormalTok(" ");#ControlFlowTok("function");#NormalTok("(species) {");],
[],
[#NormalTok("  min_sst ");#OtherTok("<-");#NormalTok(" species");#SpecialCharTok("$");#NormalTok("min_sst");],
[#NormalTok("  max_sst ");#OtherTok("<-");#NormalTok(" species");#SpecialCharTok("$");#NormalTok("max_sst");],
[#NormalTok("  min_depth ");#OtherTok("<-");#NormalTok(" species");#SpecialCharTok("$");#NormalTok("min_depth");],
[#NormalTok("  max_depth ");#OtherTok("<-");#NormalTok(" species");#SpecialCharTok("$");#NormalTok("max_depth");],
[#NormalTok("  species_name ");#OtherTok("<-");#NormalTok(" species");#SpecialCharTok("$");#NormalTok("species_name");],
[],
[#CommentTok("# Reclassifying SST for species suitability");],
[#NormalTok("sst_rcl ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("matrix");#NormalTok("(");],
[#NormalTok("  ");#FunctionTok("c");#NormalTok("(");],
[#NormalTok("    ");#SpecialCharTok("-");#ConstantTok("Inf");#NormalTok(", min_sst, ");#DecValTok("0");#NormalTok(",");],
[#NormalTok("    min_sst, max_sst, ");#DecValTok("1");#NormalTok(",");],
[#NormalTok("    max_sst, ");#ConstantTok("Inf");#NormalTok(", ");#DecValTok("0");],
[#NormalTok("  ),");],
[#NormalTok("  ");#AttributeTok("ncol =");#NormalTok(" ");#DecValTok("3");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("byrow =");#NormalTok(" ");#ConstantTok("TRUE");],
[#NormalTok(")");],
[],
[#CommentTok("# Reclassify sst based on species sst suitability range");],
[#NormalTok("sst_stbl ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("classify");#NormalTok("(mean_sst, ");#AttributeTok("rcl =");#NormalTok(" sst_rcl)");],
[],
[],
[#CommentTok("# Reclassifying depth for species suitability");],
[#NormalTok("depth_rcl ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("matrix");#NormalTok("(");],
[#NormalTok("  ");#FunctionTok("c");#NormalTok("(");],
[#NormalTok("    ");#SpecialCharTok("-");#ConstantTok("Inf");#NormalTok(", min_depth, ");#DecValTok("0");#NormalTok(",");],
[#NormalTok("    min_depth, max_depth, ");#DecValTok("1");#NormalTok(",");],
[#NormalTok("    max_depth, ");#ConstantTok("Inf");#NormalTok(", ");#DecValTok("0");],
[#NormalTok("  ),");],
[#NormalTok("  ");#AttributeTok("ncol =");#NormalTok(" ");#DecValTok("3");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("byrow =");#NormalTok(" ");#ConstantTok("TRUE");],
[#NormalTok(")");],
[],
[#CommentTok("# Reclassify depth based on species depth suitability range");],
[#NormalTok("depth_stbl");#OtherTok("<-");#NormalTok(" ");#FunctionTok("classify");#NormalTok("(depth_resampled, ");#AttributeTok("rcl =");#NormalTok(" depth_rcl)");],
[],
[#CommentTok("# Combining suitability rasters");],
[#NormalTok("habitat_stbl ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("lapp");#NormalTok("(");#FunctionTok("c");#NormalTok("(sst_stbl, depth_stbl), ");#AttributeTok("fun=");#ControlFlowTok("function");#NormalTok("(sst, depth)sst ");#SpecialCharTok("*");#NormalTok(" depth)");],
[],
[#FunctionTok("names");#NormalTok("(habitat_stbl) ");#OtherTok("<-");#NormalTok(" ");#StringTok("\"suitability\"");],
[],
[#CommentTok("# Changing cells less than 1 to NA");],
[#NormalTok("habitat_stbl[habitat_stbl ");#SpecialCharTok("<");#NormalTok(" ");#DecValTok("1");#NormalTok("] ");#OtherTok("<-");#NormalTok(" ");#ConstantTok("NA");],
[],
[#CommentTok("# Calculating area for each suitable habitat cell");],
[#NormalTok("area_stbl ");#OtherTok("<-");#NormalTok(" habitat_stbl ");#SpecialCharTok("*");#NormalTok(" eez_cell_area");],
[],
[#CommentTok("# Summing suitable habitat area for each EEZ region");],
[#NormalTok("total_suitable_area ");#OtherTok("<-");#NormalTok(" ");#FunctionTok("zonal");#NormalTok("(");],
[#NormalTok("  area_stbl,");],
[#NormalTok("  region_rast,");],
[#NormalTok("  ");#AttributeTok("fun =");#NormalTok(" ");#StringTok("\"sum\"");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("na.rm =");#NormalTok(" ");#ConstantTok("TRUE");#NormalTok(")");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("rename");#NormalTok("(");#AttributeTok("suitable_area_km2 =");#NormalTok(" suitability)");],
[],
[#CommentTok("# Joining total suitable habitat to EEZ regions");],
[#NormalTok("regions_area ");#OtherTok("<-");#NormalTok(" regions ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("left_join");#NormalTok("(");],
[#NormalTok("    total_suitable_area,");],
[#NormalTok("    ");#AttributeTok("by =");#NormalTok(" ");#StringTok("\"rgn_id\"");],
[#NormalTok("  )");],
[],
[#CommentTok("# Creating summary table of suitable area");],
[#NormalTok("area_table ");#OtherTok("<-");#NormalTok(" regions_area ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("st_drop_geometry");#NormalTok("() ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("select");#NormalTok("(rgn, suitable_area_km2) ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("arrange");#NormalTok("(");#FunctionTok("desc");#NormalTok("(suitable_area_km2)) ");#SpecialCharTok("|>");#NormalTok(" ");],
[#NormalTok("  ");#FunctionTok("mutate");#NormalTok("(");#AttributeTok("percent =");#NormalTok(" suitable_area_km2 ");#SpecialCharTok("/");#NormalTok(" ");#FunctionTok("sum");#NormalTok("(suitable_area_km2) ");#SpecialCharTok("*");#NormalTok(" ");#DecValTok("100");#NormalTok(") ");#SpecialCharTok("|>");#NormalTok(" ");],
[#NormalTok("  ");#FunctionTok("gt");#NormalTok("() ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("tab_header");#NormalTok("(");],
[#NormalTok("  ");#AttributeTok("title =");#NormalTok(" ");#StringTok("\"Suitable Aquaculture Habitat by EEZ Region\"");#NormalTok(",");],
[#NormalTok("  ");#AttributeTok("subtitle =");#NormalTok(" species_name");],
[#NormalTok(")");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("cols_label");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("rgn =");#NormalTok(" ");#StringTok("\"Region\"");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("suitable_area_km2 =");#NormalTok(" ");#StringTok("\"Suitable Area (km²)\"");],
[#NormalTok("  ) ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("cols_align");#NormalTok("(");#AttributeTok("align =");#NormalTok(" ");#StringTok("\"center\"");#NormalTok(") ");#SpecialCharTok("|>");],
[#NormalTok("  ");#FunctionTok("fmt_number");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("columns =");#NormalTok(" suitable_area_km2,");],
[#NormalTok("    ");#AttributeTok("decimals =");#NormalTok(" ");#DecValTok("0");],
[#NormalTok("  ) ");#SpecialCharTok("|>");#NormalTok(" ");#FunctionTok("fmt_number");#NormalTok("(");#AttributeTok("columns =");#NormalTok(" percent,     ");#AttributeTok("decimals =");#NormalTok(" ");#DecValTok("1");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("pattern =");#NormalTok(" ");#StringTok("\"{x}%\"");#NormalTok(") ");#SpecialCharTok("|>");],
[#FunctionTok("cols_label");#NormalTok("(");#AttributeTok("percent =");#NormalTok(" ");#StringTok("\"Percent of Total Suitable Area\"");#NormalTok(") ");#SpecialCharTok("|>");#NormalTok(" ");],
[#NormalTok("  ");#FunctionTok("tab_options");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("table.width =");#NormalTok(" ");#FunctionTok("pct");#NormalTok("(");#DecValTok("80");#NormalTok("),");],
[#NormalTok("    ");#AttributeTok("table.background.color =");#NormalTok(" mist,");],
[#NormalTok("    ");#AttributeTok("heading.background.color =");#NormalTok(" mist,");],
[#NormalTok("    ");#AttributeTok("column_labels.background.color =");#NormalTok(" mist,");],
[#NormalTok("    ");#AttributeTok("row.striping.include_table_body =");#NormalTok(" ");#ConstantTok("FALSE");],
[#NormalTok("  ) ");#SpecialCharTok("|>");#NormalTok(" ");],
[#NormalTok("    ");#FunctionTok("tab_style");#NormalTok("(");],
[#NormalTok("      ");#AttributeTok("style =");#NormalTok(" ");#FunctionTok("cell_text");#NormalTok("(");#AttributeTok("weight =");#NormalTok(" ");#StringTok("\"bold\"");#NormalTok("),");],
[#NormalTok("      ");#AttributeTok("locations =");#NormalTok(" ");#FunctionTok("list");#NormalTok("(");],
[#NormalTok("        ");#FunctionTok("cells_title");#NormalTok("(),");],
[#NormalTok("        ");#FunctionTok("cells_column_labels");#NormalTok("())");],
[#NormalTok("        )");],
[],
[#CommentTok("# Creating map of suitable area by EEZ region");],
[#NormalTok("habitat_map ");#OtherTok("<-");#NormalTok(" ");],
[#NormalTok("  ");#FunctionTok("tm_basemap");#NormalTok("(");#StringTok("\"Esri.NatGeoWorldMap\"");#NormalTok(", ");#AttributeTok("zoom =");#NormalTok(" ");#DecValTok("5");#NormalTok(", ");#AttributeTok("alpha =");#NormalTok(" ");#FloatTok("0.55");#NormalTok(") ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_shape");#NormalTok("(regions_area) ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_polygons");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("fill =");#NormalTok(" ");#StringTok("\"suitable_area_km2\"");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("fill_alpha =");#NormalTok(" ");#FloatTok("0.8");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("fill.scale =");#NormalTok(" ");#FunctionTok("tm_scale_continuous");#NormalTok("(");],
[#NormalTok("      ");#AttributeTok("values =");#NormalTok(" ");#FunctionTok("c");#NormalTok("(");#StringTok("\"#f0f9e8\"");#NormalTok(", ");#StringTok("\"#a1dab4\"");#NormalTok(", ");#StringTok("\"#41b6c4\"");#NormalTok(", ");#StringTok("\"#1c9099\"");#NormalTok(", ");#StringTok("\"#016c59\"");#NormalTok(")");],
[#NormalTok("    ),");],
[#NormalTok("    ");#AttributeTok("fill.legend =");#NormalTok(" ");#FunctionTok("tm_legend");#NormalTok("(");],
[#NormalTok("      ");#AttributeTok("title =");#NormalTok(" ");#StringTok("\"Total Suitable Area");#SpecialCharTok("\\n");#StringTok("Within Region (km²)\"");#NormalTok(",");],
[#NormalTok("      ");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("tm_pos_out");#NormalTok("(");#StringTok("\"right\"");#NormalTok(", ");#StringTok("\"center\"");#NormalTok(")");],
[#NormalTok("    ),");],
[#NormalTok("    ");#AttributeTok("col =");#NormalTok(" ");#StringTok("\"black\"");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("lwd =");#NormalTok(" ");#DecValTok("1");],
[#NormalTok("  ) ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_shape");#NormalTok("(habitat_stbl) ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_raster");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("col =");#NormalTok(" ");#StringTok("\"suitability\"");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("col.scale =");#NormalTok(" ");#FunctionTok("tm_scale_categorical");#NormalTok("(");],
[#NormalTok("      ");#AttributeTok("values =");#NormalTok(" ");#StringTok("\"#e25822\"");#NormalTok(",");],
[#NormalTok("      ");#AttributeTok("labels =");#NormalTok(" ");#StringTok("\"Suitable Habitat\"");#NormalTok(",");],
[#NormalTok("      ");#AttributeTok("value.na =");#NormalTok(" ");#StringTok("\"transparent\"");],
[#NormalTok("    ),");],
[#NormalTok("    ");#AttributeTok("col.legend =");#NormalTok(" ");#FunctionTok("tm_legend");#NormalTok("(");],
[#NormalTok("      ");#AttributeTok("title =");#NormalTok(" ");#StringTok("\"\"");#NormalTok(",");],
[#NormalTok("      ");#AttributeTok("na.show =");#NormalTok(" ");#ConstantTok("FALSE");#NormalTok(",");],
[#NormalTok("      ");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("tm_pos_out");#NormalTok("(");#StringTok("\"right\"");#NormalTok(", ");#StringTok("\"center\"");#NormalTok(")");],
[#NormalTok("    )");],
[#NormalTok("  ) ");#SpecialCharTok("+");],
[#NormalTok("    ");#FunctionTok("tm_shape");#NormalTok("(regions_area) ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_text");#NormalTok("(");#StringTok("\"rgn\"");#NormalTok(", ");#AttributeTok("size =");#NormalTok(" ");#FloatTok("0.62");#NormalTok(", ");#AttributeTok("fontface =");#NormalTok(" ");#StringTok("\"bold\"");#NormalTok(",");],
[#NormalTok("        ");#AttributeTok("bgcol =");#NormalTok(" ");#StringTok("\"white\"");#NormalTok(", ");#AttributeTok("bgcol_alpha =");#NormalTok(" ");#FloatTok("0.4");#NormalTok(")");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_compass");#NormalTok("(");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("c");#NormalTok("(");#StringTok("\"left\"");#NormalTok(", ");#StringTok("\"top\"");#NormalTok("), ");#AttributeTok("size =");#NormalTok(" ");#FloatTok("1.5");#NormalTok(") ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_scalebar");#NormalTok("(");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("c");#NormalTok("(");#StringTok("\"left\"");#NormalTok(", ");#StringTok("\"bottom\"");#NormalTok("), ");#AttributeTok("width =");#NormalTok(" ");#DecValTok("9");#NormalTok(") ");#SpecialCharTok("+");],
[#FunctionTok("tm_title");#NormalTok("(");#StringTok("\"Suitable Habitat Area by EEZ Region\"");#NormalTok(",");],
[#NormalTok("         ");#AttributeTok("size =");#NormalTok(" ");#DecValTok("1");#NormalTok(",");],
[#NormalTok("         ");#AttributeTok("fontface =");#NormalTok(" ");#StringTok("\"bold\"");#NormalTok(",");],
[#NormalTok("         ");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("tm_pos_out");#NormalTok("(");#StringTok("\"center\"");#NormalTok(", ");#StringTok("\"top\"");#NormalTok(", ");#AttributeTok("pos.h =");#NormalTok(" ");#StringTok("\"center\"");#NormalTok(")) ");#SpecialCharTok("+");],
[#FunctionTok("tm_title");#NormalTok("(species_name,");],
[#NormalTok("         ");#AttributeTok("size =");#NormalTok(" ");#FloatTok("0.9");#NormalTok(",");],
[#NormalTok("         ");#AttributeTok("position =");#NormalTok(" ");#FunctionTok("tm_pos_out");#NormalTok("(");#StringTok("\"center\"");#NormalTok(", ");#StringTok("\"top\"");#NormalTok(", ");#AttributeTok("pos.h =");#NormalTok(" ");#StringTok("\"center\"");#NormalTok(")) ");#SpecialCharTok("+");],
[#NormalTok("  ");#FunctionTok("tm_layout");#NormalTok("(");],
[#NormalTok("    ");#AttributeTok("inner.margins =");#NormalTok(" ");#FunctionTok("c");#NormalTok("(");#FloatTok("0.08");#NormalTok(", ");#FloatTok("0.10");#NormalTok(", ");#FloatTok("0.02");#NormalTok(", ");#FloatTok("0.02");#NormalTok("),");],
[#NormalTok("    ");#AttributeTok("component.autoscale =");#NormalTok(" ");#ConstantTok("FALSE");#NormalTok(",");],
[#NormalTok("    ");#AttributeTok("bg.color =");#NormalTok(" mist,");],
[#NormalTok("    ");#AttributeTok("outer.bg.color =");#NormalTok(" mist");],
[#NormalTok("  )");],
[],
[#FunctionTok("return");#NormalTok("(");#FunctionTok("list");#NormalTok("(");],
[#NormalTok("  ");#AttributeTok("table =");#NormalTok(" area_table,");],
[#NormalTok("  ");#AttributeTok("map =");#NormalTok(" habitat_map");],
[#NormalTok("))");],
[#NormalTok("}");],));
]
= EEZ Suitability Results
<eez-suitability-results>
== Oysters (#emph[Crassostrea] spp.) Suitability
<oysters-crassostrea-spp.-suitability>
Oysters are an important food source for coastal communities worldwide. Global production has grown dramatically since 1950, reaching 7 million tons in 2022 and making oysters the world's leading aquaculture species by weight @li2026. Oyster aquaculture in Asia accounts for 95% of the world's oyster production . In 2022, the U.S. produced 29.7 million pounds of oysters, valued at \$199 million @noaa_oyster. Bivalve cultivation is a growing segment of the U.S. seafood industry @noaa_shellfish.

#align(center)[#box(image("index_files/figure-typst/unnamed-chunk-10-1.svg"))]
#block[
#{set text(font: ("Helvetica", "Arial", "sans-serif", "Apple Color Emoji") , size: 12pt);table(
  columns: 3,
  align: (center,center,center,),
  table.header(table.cell(align: center, colspan: 3, fill: rgb("#edf2f2"))[#set text(size: 1.25em , weight: "bold" , fill: rgb("#333333"));
    Suitable Aquaculture Habitat by EEZ Region],
    table.cell(align: center, colspan: 3, fill: rgb("#edf2f2"), stroke: (bottom: (paint: rgb("#d3d3d3"), thickness: 1.5pt)))[#set text(size: 0.85em , weight: "bold" , fill: rgb("#333333"));
    Oysters],
    table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Region], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Suitable Area (km²)], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Percent of Total Suitable Area],),
  table.hline(),
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Central California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[4,390], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[35.1%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Southern California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[3,348], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[26.7%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Washington], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[3,063], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[24.5%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Oregon], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[1,381], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[11.0%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Northern California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[340], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[2.7%],
)}
]
The Central California EEZ region had the highest amount of total suitable habitat at approximately 4,390 km², followed by Southern California at 3,348 km² and Washington at 3,063 km². The regions with the lowest total suitable habitat were Oregon and Northern California, which contained 1,381 km² and 340 km², respectively.

Central and Southern California EEZ regions contained more than 60% of all suitable oyster habitat on the West Coast. Suitable oyster habitat was limited to a narrow band of shallow nearshore waters, with the largest areas occurring near San Francisco, Monterey Bay, the Columbia River mouth, and the Channel Islands.

== Pacific Calico Scallop (#emph[Argopecten ventricosus]) Suitability
<pacific-calico-scallop-argopecten-ventricosus-suitability>
The Pacific calico scallop (#emph[Argopecten ventricosus]) was historically harvested in southern California, but overexploitation beginning in the early 1900s led to the fishery's decline by the 1950s @sealifebase2024. In 1954, the California Fish and Game Commission set protections for this species . Commercial fisheries and aquaculture of these scallops have operated in Mexico since the 1980s, and it is now one of the most commercially important scallop species in the country @huo2026. Because the species tolerates a wide range of temperatures, depths, and salinities and has high commercial value, it has strong potential for aquaculture development in California @sealifebase2024@huo2026.

#align(center)[#box(image("index_files/figure-typst/unnamed-chunk-11-1.svg"))]
#block[
#{set text(font: ("Helvetica", "Arial", "sans-serif", "Apple Color Emoji") , size: 12pt);table(
  columns: 3,
  align: (center,center,center,),
  table.header(table.cell(align: center, colspan: 3, fill: rgb("#edf2f2"))[#set text(size: 1.25em , weight: "bold" , fill: rgb("#333333"));
    Suitable Aquaculture Habitat by EEZ Region],
    table.cell(align: center, colspan: 3, fill: rgb("#edf2f2"), stroke: (bottom: (paint: rgb("#d3d3d3"), thickness: 1.5pt)))[#set text(size: 0.85em , weight: "bold" , fill: rgb("#333333"));
    Pacific calico scallop],
    table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Region], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Suitable Area (km²)], table.cell(align: bottom + center, fill: rgb("#edf2f2"))[#set text(size: 1.0em , weight: "bold" , fill: rgb("#333333"));
    Percent of Total Suitable Area],),
  table.hline(),
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Oregon], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[10,799], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[29.1%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Central California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[9,113], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[24.6%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Southern California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[7,986], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[21.5%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Washington], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[7,815], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[21.1%],
  table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[Northern California], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[1,367], table.cell(align: horizon + center, stroke: (top: (paint: rgb("#d3d3d3"), thickness: 0.75pt)))[3.7%],
)}
]
Oregon had the highest suitable area at approximately 10,799 km², followed by Central California at 9,113 km². Southern California and Washington had similar amounts of suitable habitat, with 7,986 km² and 7,815 km², respectively. Four of the five EEZ regions each contained 20--30% of the total suitable area. Suitable scallop habitat formed a nearly continuous band along the coast, interrupted mainly in Northern California, which had the lowest total suitable habitat at 1,367 km².

= Conclusion
<conclusion>
== Key Findings
<key-findings>
Suitable aquaculture habitat varied among EEZ regions and between oysters and Pacific calico scallops. Central California had the highest total suitable area for oysters, and Oregon had the highest total suitable area for Pacific calico scallops. Northern California had the lowest total suitable area for both species. Central and Southern California accounted for more than 60% of the \~12,500 km² total suitable oyster habitat, whereas the \~37,000 km² total suitable scallop habitat was more evenly distributed along the West Coast. The wider suitable depth range for scallops (0--180 m) compared to oysters (0--70 m) likely contributed to this difference in total suitable area, as the suitable temperature ranges were relatively similar. This analysis shows how species-specific habitat requirements can limit or expand the areas within EEZ regions that may have potential for aquaculture.

== Limitations
<limitations>
This analysis only considered sea surface temperature and depth when identifying suitable aquaculture habitat. Other environmental variables that can affect species suitability, such as dissolved oxygen, salinity, and phytoplankton availability, were not considered. Additionally, areas identified as suitable may overlap with marine protected areas, shipping routes, oil rigs, and other infrastructure in EEZ regions.

Sea surface temperature data used in this analysis were averaged across 2008--2012 and may not be representative of current ocean conditions. Using annual averages also does not account for seasonal temperature variations or extreme temperature events that may affect species growth and survival.

== Future Directions
<future-directions>
Future analyses could incorporate additional environmental variables and spatial constraints to better assess the potential for aquaculture development within the West Coast EEZ. Incorporating more recent sea surface temperature data and climate projections could help identify changes in suitable aquaculture habitat over time. Suitability mapping could be used to identify sites for bivalve restoration, not just commercial farming.

When identifying potential locations for offshore aquaculture, it is also important to consider the distribution of marine wildlife and ecologically important habitats. Potential threats to marine wildlife from offshore aquaculture include changes in behavior, habitat exclusion, and entanglement in nets and mooring lines @bath2023. Marine mammals have been documented becoming entangled in bivalve farm gear . Pinnipeds and cetaceans are the marine mammals most often involved in direct interactions with aquaculture farms, since they are widely distributed and must surface to breathe. Large, less agile baleen whales are considered more vulnerable to entanglement, and animals that roll when caught may become wrapped . Aquaculture farms can contribute to marine debris through the loss of gear, including ropes, nets, buoys, and plastics . Marine debris can degrade marine habitats, entangle wildlife, be ingested by wildlife, and bioaccumulate in the food web .

This analysis provides an initial understanding of where suitable temperature and depth conditions exist for oyster and Pacific calico scallop aquaculture. However, additional environmental, ecological, social, and economic factors need to be considered when identifying potential areas for aquaculture development.

#figure([
#box(image("farm.jpg", width: 70.0%))
], caption: figure.caption(
position: bottom, 
[
An oyster farm in Washington. Photo: NOAA Fisheries.
]), 
kind: "quarto-float-fig", 
supplement: "Figure", 
)


=== Data Sources
<data-sources-1>
#strong[Species Suitability:] Palomares, M. L. D., & Pauly, D. (2024). #emph[SeaLifeBase]. https:/\/www.sealifebase.org/

#strong[Exclusive Economic Zones:] Flanders Marine Institute (VLIZ). #emph[Maritime Boundaries and Exclusive Economic Zones]. Marine Regions. https:/\/www.marineregions.org/eez.php

#strong[Bathymetry:] General Bathymetric Chart of the Oceans (GEBCO). #emph[Gridded Bathymetric Data]. https:/\/www.gebco.net/data-products/gridded-bathymetry-data

#strong[Sea Surface Temperature:] NOAA Coral Reef Watch. #emph[Daily Global 5km Satellite Sea Surface Temperature Anomaly, Version 3.1]. National Oceanic and Atmospheric Administration. https:/\/coralreefwatch.noaa.gov/product/5km/index\_5km\_ssta.php

=== References
<references>
#block[
] <refs>



#set bibliography(style: "\../nature.csl")

#bibliography(("references.bib"))

