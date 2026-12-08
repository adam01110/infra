# Poster lineages

Read this when choosing a historical period, typography, palette, or reference move for a poster.

## Historical period and genre selection

Avoid anchoring every poster in late-1960s/1980s black-white-red typographic disruption. Swiss poster history is broader than Weingart/Troxler energy. Pick a lineage and genre because it fits the subject, then let that choice constrain color, image handling, typography, grid behavior, and material surface.

| Lineage / period | Best fit | Use | Avoid |
| --- | --- | --- | --- |
| **Sachplakat / object poster** (1900s–1930s influence) | Products, artifacts, tools, food, single technical object | one isolated object/silhouette, near-clinical product facts, quiet background, direct name | giant type violence, fake diagrams |
| **Travel / photomontage / lithographic poster** (1930s–1950s) | places, journeys, civic destinations, image stories | saturated but disciplined color, cropped photographs/illustration, overprint, paper/grain, place as hero | treating photos as wallpaper or UI cards |
| **Zurich International Typographic Style** (1950s–1960s) | public notices, schedules, institutions, education | restrained asymmetric grid, clear hierarchy, objective facts, small number of rules | expressive chaos or decorative microtype |
| **Basel / Hofmann figure-ground** (1950s–1960s) | theatre, civic warning, conceptual tension | severe black/white mass, point-line-plane, 2–3 contrast axes, quiet drama | clutter, many simultaneous effects |
| **Geigy / scientific systems** (1950s–1970s) | science, pharma, data, protocols, taxonomies | specimen/matrix/plate, measured labels, data-to-form mapping, restrained color | generic route diagrams or SaaS dashboard panels |
| **Matter-style photomontage** | editorial/photo-rich source material | authored crop, scale juxtaposition, duotone/overprint, captions with roles | full-bleed photo as background texture |
| **Weingart / New Wave typography** (1970s–1980s) | typography, publishing, rebellion, fractured systems | one controlled rupture, type as image, offset layers with hierarchy intact | using chaotic type for every subject |
| **Troxler / performance rhythm** | music, festivals, live performance | optical rhythm, repeated marks, surprise, pulse, event-specific energy | same line/ring field on non-musical subjects |
| **Contemporary Swiss cultural poster** | modern cultural/tech hybrids | conceptual image, expressive but source-specific system, print-process awareness | the same black/red cropped mega-type, thick rules, and mono labels reused across subjects |

Optional non-visible markers: `data-lineage="geigy-scientific"`, `data-period="1950s-zurich"`, `data-genre="object-poster"`, `data-print-process="lithographic-overprint"`, `data-contrast="large-small"`. Add one only when it names a decision visible in the layout. Do not show the markers as poster copy.

Keep lineages distinct:

- **Palette breadth:** the accent (or limited ink set) need not be red/orange. Travel may choose lake blue, alpine green, ochre, or sky cyan; scientific posters may use muted analytical color; theatre may use black/white with a restrained accent.
- **Mega-type is one lineage:** cropped mega-type is one lineage, not the default. Object, travel, scientific, and Zurich-style posters may use quieter type if image/object/data is the anchor.
- **Grid invisibility:** `grid-cols-12` is construction scaffolding; the final poster should feel proportioned, not like a web dashboard. Avoid rounded cards, CTA modules, feature panels, and browser UI patterns unless the subject is explicitly UI.
- **Material process:** choose a print surface when relevant — overprint, halftone, duotone, misregistration, ink trap, lithographic grain, screenprint slab, paper tone — without making texture obscure critical copy.
- **Diagram restraint:** diagrams are not a default Swiss motif. Use them only for systems/data subjects; theatre, travel, product, and manifesto prompts often need image, object, or figure-ground instead.
- **Restraint as drama:** Hofmann/Ruder restraint can be more Swiss than maximal collision. Choose 2–3 contrast axes and suppress unrelated effects.
- **Genre breadth:** decide whether the poster is a travel placard, object poster, scientific plate, public notice, concert poster, theatre sheet, typographic specimen, editorial photomontage, or contemporary cultural poster before coding.

## Typography by lineage

Swiss poster typography is not one Helvetica-like voice. IBM Plex Sans is a practical open fallback for modern grotesk work, not a history eraser and not the default answer for every era. Choose a typographic stance by lineage before choosing a font file:

| Lineage | Typographic stance | Open implementation proxy |
| --- | --- | --- |
| Sachplakat / object poster | sparse direct product name, custom/commercial wordmark, fewer sizes; object carries the drama | IBM Plex Sans or Barlow Condensed for labels; hand-built/CSS-treated display word |
| Travel / lithographic | destination lettering may be condensed, painted, serifed, or poster-lettered; image/color carries more than type violence | Barlow Condensed, IBM Plex Serif, Georgia, or custom letter spacing/outline treatment |
| Photomontage / Matter | type integrates with image crops through scale, diagonal placement, overprint, and captions | grotesk or condensed sans plus authored photo/type masks |
| Zurich / International Style | neo-grotesk rationalism, clean weights, tight hierarchy, Helvetica/Neue Haas/Univers/Akzidenz-like proportions | IBM Plex Sans, Hanken Grotesk, Helvetica Neue/Arial/system-ui |
| Basel / Hofmann-Ruder | restrained grotesk, strong spacing, severe hierarchy, generous negative space | IBM Plex Sans/Hanken Grotesk with careful tracking and fewer weights |
| Geigy / scientific | narrow grotesk/mono/specimen labels, measured tables, controlled captions, technical plates | Barlow/Barlow Condensed, IBM Plex Mono, small caps/tracked labels |
| Weingart / New Wave | disrupted spacing, fragments, halftone/type-as-image; only when subject warrants rupture | grotesk fragments, extreme tracking, transforms, layered copies |
| Troxler / contemporary cultural | expressive rhythm, illustration/type fusion, event-specific display lettering | custom CSS lettering, condensed/display sans, or image-led type treatment |

Treat commercial historical names as references, not required web fonts. Use system fallbacks where necessary, but vary family category, width, case, spacing, and role so posters on different subjects do not all share IBM Plex Sans, tight tracking, and mono labels. If the subject predates or rejects International Style, do not force a clean neo-grotesk grid merely because it looks “Swiss.”

## Palettes beyond one accent

One accent is the default because it rules out gradient palettes, not because history requires it. Keep strictly to one accent when the subject suggests no better palette, or when a multi-hue palette would drift toward gradient-style color. But some Swiss lineages need disciplined multi-tone systems:

- travel/lithographic posters may use 2–3 flat inks plus paper tone;
- scientific/Geigy plates may use muted analytical colors to separate variables;
- civic/political posters may use party/signal colors when source-grounded;
- photomontage may use duotone/overprint pairs.

If using more than one hue, make it a **limited print palette** (`data-palette="three-flat-inks"`), not a gradient rainbow. Give every hue a role: place, variable, warning, party, route, or ink overprint.

## Historical grounding is embodied, not named

Designer names are not decoration. A visible label saying “Weingart / Hofmann / Matter” does not make a poster historically grounded. Translate the reference into a concrete compositional move:

| Historical source | Embodied move | Modern carrier | Common fake version |
| --- | --- | --- | --- |
| Josef Müller-Brockmann / concert posters | Rhythm made visible through arcs, repetition, score-like intervals, disciplined public info | `data-reference="muller-brockmann-rhythm"`, concentric/radial systems, repeated rules, strict metadata path | Random rings behind generic title |
| Armin Hofmann / Basel figure-ground | Severe black/white mass, point-line-plane tension, image/shape as subject | `data-reference="hofmann-figure-ground"`, hard fields, geometric abstraction, deliberate negative space | Bland card with black rectangle |
| Herbert Matter / photomontage | Cropped image fragments, scale juxtaposition, overprint, place/action as image | `data-reference="matter-photomontage"`, masked/cropped assets with captions/roles | Full-bleed photo used as wallpaper |
| Emil Ruder / typography | Type hierarchy, spacing, legibility, small type with function | `data-reference="ruder-typographic-function"`, real captions, measured line length, disciplined microtype | Tiny decorative pseudo-data |
| Wolfgang Weingart | Disrupted type that still has hierarchy | `data-reference="weingart-controlled-disruption"`, one typographic rupture, offset columns, rule breaks with readable path | Chaotic overlaps everywhere |
| Niklaus Troxler | Music/performance as rhythm, optical vibration, poster-specific surprise | `data-reference="troxler-rhythm"`, repeated marks/pulses tied to event energy | Same line field on every subject |
| Odermatt & Tissi | Bold commercial clarity, edge pressure, witty type/image relation | `data-reference="odermatt-tissi-commercial-clarity"`, direct offer, massive product/name, sharp asymmetric crop | Centered logo, thin rule, and evenly spaced grey text |

Use one historical move, not a museum collage. The move must fit the subject and change the layout. If the designer/reference names were removed, the historical logic should still be visible.

## Academic literature cautions

Design-history scholarship treats “Swiss Graphic Design” as a contested national label, not a single style. Use that humility in the artwork:

- **Do not collapse the canon.** Müller-Brockmann, Hofmann, Ruder, Matter, Weingart, Troxler, Geigy, tourism, object posters, schools, printers, clients, awards, and collectors are different histories, not interchangeable Swiss garnish.
- **Public infrastructure matters.** Swiss posters were shaped by fixed formats, billposting systems, printers, exhibition furniture, public reading distance, and city space. The result should feel like public display matter, not a landing page.
- **Client and institution matter.** A poster is an interface between a source and a public: event, venue, client, sponsor, route, product, institution, and date are material, not filler.
- **School labels are shortcuts.** “Basel,” “Zurich,” and “Swiss Style” simplify messy institutions and practices. Use them only to select concrete methods; never print them as proof.
- **Typography is production history.** Letterpress, lithography, photomontage, phototypesetting, and digital type imply different type behavior. Choose type by era/process/subject.
- **Scripts are not texture.** Non-Latin or unfamiliar writing systems must be meaningful, accurate, and readable; never use them as exotic visual noise.
