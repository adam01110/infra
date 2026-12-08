# Poster composition

Read this when planning a composition: the dominant event, reading zones, contrast, source fidelity, and archetypes.

## Six principles

These describe type-led, dramatic posters. Zurich, Hofmann, object, and scientific lineages apply them selectively (`SKILL.md` Workflow step 3, `lineage.md`).

1. **Grid as launchpad.** Start with a 12-column grid, then let key elements escape it. Oversized type, images, and color blocks should break column boundaries, overlap neighbors, or bleed off the viewport edge. The grid exists so the breakout has meaning.
2. **Extreme scale contrast.** Pair viewport-scale display type with 11px labels, at least about 10x apart. A single word can fill the viewport width. In type-led posters the tension between massive and tiny *is* the hierarchy; object, travel, and scientific lineages may let the image carry the scale.
3. **Overlap and layer.** Graphic layers collide — type over type, color blocks over images, shapes over shapes; reading text stays on its quiet field. Use `relative`/`absolute` positioning, negative margins, and z-index stacking to create depth. Collision belongs to graphic/support layers; critical reading text gets a protected quiet field and higher z-index.
4. **Bleed and crop.** Let elements escape their containers. Type cropped by the viewport edge, images that extend past the layout, color blocks that run off-screen. A composition that's cut off implies it continues beyond the frame.
5. **One accent, used boldly.** Usually one accent, used in large, confident fields (full-width bands, oversized shapes, backgrounds) where the International Style used it sparingly. Travel, scientific, civic, and photomontage lineages may use a limited flat-ink palette instead (see `lineage.md`).
6. **Tension over comfort.** Asymmetric whitespace, unexpected element placement, an occasional rotated or diagonal element. In type-led lineages, keep whitespace asymmetric and the anchor off-center or cropped; no block is centered as a composition default.

## One dominant event

The Swiss poster inspiration set (`research.md`, Visual heuristics) shows that drama usually comes from **one dominant graphic event**, not from sprinkling many effects. For each hero or major poster section, choose the event first, then code around it.

**Communication before spectacle.** Historic Swiss posters were public communication: legible from the street, fast to parse, and memorable because the big form carried the message. Drama fails if the title, date, core offer, or CTA becomes hard to read. Use collisions and crops on the anchor or secondary layers; keep the primary reading path clear.

## Protected reading zone

Historic Swiss poster drama separates **text as image** from **text for reading**. Müller-Brockmann's arcs, Hofmann's figure/ground forms, Matter's photomontage, and Weingart's typographic disruption can be severe because the event name, place, date, or public instruction still has a protected path. The poster may attack the grid; it must not attack comprehension.

Before placing any dramatic anchor, classify layers:

| Layer | Purpose | May be cropped/obscured? | Implementation rule |
| --- | --- | --- | --- |
| **Critical reading** | title, date/time, CTA, safety warning, core claim, essential explanation | No | Put on a quiet field, highest content z-index (`relative z-30`/`z-40`), readable size/leading, strong local contrast against the actual backing |
| **Support reading** | metadata, labels, coordinates, index numbers, captions | Slightly, if still parseable | Tiny but crisp; keep away from high-noise textures |
| **Graphic image** | cropped word, giant number, route line, object, photo fragment, ring, hazard shape | Yes | `aria-hidden`, `pointer-events-none`, lower z-index (`z-0`/`z-10`/`z-20`), opacity/clip/crop allowed |

Use the **quiet-field test**: every critical text block needs an uninterrupted rectangle of calm tone behind it. If a route, slash, ring, photo edge, ghost word, or giant letter crosses that rectangle, make one of these moves:

1. move/crop the graphic so it misses the rectangle;
2. send the graphic behind the text at low opacity (`text-stone-900/[0.06]` or `opacity-5`) so it becomes texture;
3. put the text on a solid light/dark/accent field with padding and higher z-index;
4. invert deliberately with `mix-blend-difference` when the whole word stays readable.

**Body copy and CTAs stay off high-contrast mega-type, route lines, diagrams, and photos**, because two strong signals in one rectangle mask each other. Titles may collide only when the collision is the concept and the complete title remains readable in three seconds.

## Contrast-channel discipline

Apply WCAG AA to critical text and body copy against its actual backing. Support microtype stays crisp and readable at screenshot scale, and aria-hidden graphic and texture layers are exempt. Contrast is local to the field behind the text, two high-contrast signals in one rectangle mask each other, and critical text needs first claim on attention. Tiny microtype, crops, overlap, and inversion stay allowed, and not every layer has to be equally readable.

**Do not lower the poster's contrast. Allocate it.** In type-led lineages, the field stays severe: black/stone fields, hard orange/red slabs, severed routes, giant glyphs, and violent figure/ground are allowed. Maximum contrast is fine as long as it never competes with critical text inside the same zone.

Use three channels:

| Channel | What it does | Contrast rule |
| --- | --- | --- |
| **Critical signal** | title, date, CTA, core body/safety claim | Dominant contrast event inside its reading zone; no competing line/photo/glyph through the glyphs |
| **Dramatic signal** | photo, route slash, giant numeral, object, diagram, cropped word | May be maximum contrast, but must route around, sit behind, or become the field for critical text |
| **Texture signal** | halftone, grid, contour, ghost type, dense labels | Can pass behind copy only when demoted: low opacity, low spatial frequency, or tone-matched |

If critical text and a dramatic anchor share a zone, make one of these explicit moves:

- **cut silence:** carve a hard stone-50/stone-950/accent rectangle through the graphic and put the copy there;
- **route around:** bend/stop the route line, slash, or diagram before it enters the reading zone;
- **send behind:** keep the graphic but demote it to texture (`text-stone-900/[0.06]` or `opacity-5`);
- **make the field the drama:** put black text on an orange slab, white text on a black slab, or stone text on a white cutout so the reading zone is itself a graphic event;
- **separate z-indexes:** critical text `relative z-40`, dramatic image `aria-hidden="true" pointer-events-none z-0/z-10`, texture below both.

Keep the field severe and solve readability locally: assign contrast channels so the title, date, body, and CTA win inside their zones.

## Artifact fidelity before style

A Swiss poster is an edited public artifact, not a style transfer skin. Before composing, make a working list of the source facts (not shown in the poster) and make the poster answer it. This list is for planning only: do not write it into the poster or the reply. The reply names only missing inputs.

| Failure to avoid | Historically grounded correction | Implementation carrier |
| --- | --- | --- |
| Generic slogans replacing real source content | International Style communication discipline: objective facts, names, dates, places, sequence, hierarchy | Preserve required entities; mark dense items with `data-source` or `data-beat`; never invent missing names/talks |
| Photos used as wallpaper texture | Herbert Matter photomontage: image fragments are subject/place/evidence/metaphor | Give each image a role (`data-image-role="place"`, `"person"`, `"evidence"`, `"sequence"`); crop around the role, not randomly |
| Fake diagrams/arrows/nodes | Müller-Brockmann/Ruder systems thinking: marks encode rhythm, order, relation, or measured structure | Add `data-encoding="source variable → visual variable"`; remove any node/line/axis that does not encode a fact |
| Microtype as lorem-text noise | Ruder typographic function: small type still communicates | Microtype must be credits, source notes, coordinates, schedule, index, or captions — not fake texture |
| One-size portrait template | Grid as method, not template | Match the requested/baseline artifact: poster, one-page recap, landscape, thread sequence, matrix, map, or specimen |
| Prompt-shaped artifacts | Public poster copy, not implementation notes | Keep dimensions, hex codes, “single accent,” “source material,” “brief,” “generated,” and eval/provenance labels out of the artwork; a printed poster would not carry them |
| Clipped mandatory content | Public-viewing discipline | Required source facts must remain inside the canvas and unobscured; crop only graphic/support layers |

If a prompt provides tweets, images, historic facts, or a baseline artifact, preserve its information structure before applying style: count the beats, keep real names/places/dates, choose which items are title/support/microtype, and only then decide the visual anchor. When the user's material or well-known record doesn't give an exact fact, use a broader true label rather than inventing one, and name the missing input in the reply, outside the artwork.

## Choose by subject, not by default

Do not reuse the same “dark right field + red bar + cropped word + rings/lines” recipe for every prompt. Pick the archetype whose visual logic comes from the subject:

| Subject / message | Better semantic archetype | Avoid |
| --- | --- | --- |
| Product, object, artifact | Object poster: isolated cutout/silhouette, one extreme crop, tiny product facts | Abstract rings unless the product is circular/rhythmic |
| Transit, logistics, location | Route/map poster: paths, nodes, transfer points, coordinates, directional arrows | Decorative line fields that do not encode routes |
| Report, dashboard, scientific/technical system | Data/diagram poster: axis, matrix, table, bars, schematic, measured labels | Fake chart garnish or generic “big number” |
| Typography, writing, publishing | Typographic specimen: glyph, baseline grid, x-height, letterform crop, type scale | Photo collage or arbitrary dates |
| Travel, editorial, portfolio image story | Photomontage: multiple cropped image fragments, overprint, scale juxtaposition | Rounded image cards or single documentary thumbnail |
| Civic, safety, warning | Scale juxtaposition: oversized hazard vs. small vulnerable figure, clear warning text | Vague abstract geometry that hides the message |
| Music/performance | Rhythm poster: repetition, pulse, syncopation, waves, score-like structure | Giant date unless the date is the point |

The same principle can unfold into many posters: first translate the subject into a visual grammar, then apply grid, scale, crop, microtype, and figure/ground tension.

Type-led dramatic sections usually combine these five carriers; restrained lineages (Zurich, Hofmann, object, scientific) may keep two or three:

1. **Dominant anchor with meaning:** one cropped word, giant numeral/date, oversized circle/ring, hard color field, or cropped photo fragment occupying roughly 35–70% of the first viewport/section. It carries the subject; an arbitrary shape reads as decoration.
2. **Edge pressure:** the anchor is pinned to, sliced by, or bleeding past at least one frame edge. Use `overflow-hidden`, `whitespace-nowrap`, `-ml-[0.06em]`, `-translate-x-*`, `-right-*`, or `clip-path` deliberately.
3. **Microtype/data layer:** 2–4 small clusters (`text-[11px]`) of real dates, venues, coordinates, credits, or captions; tracked caps only where the lineage uses them. These make the large move feel intentional.
4. **Hard figure/ground contrast:** large stone-900/stone-50 fields, split backgrounds, `mix-blend-difference`, or accent slabs. Drama can come from black/white mass even when the accent is sparse.
5. **Graphic system:** geometry, repetition, rhythm, or image treatment beyond a decorative rule — concentric rings, translucent circle stacks, diagonal bars, line fields, dot matrices, repeated words, masked photos, or halftone overlays.

Choose one archetype per section:

| Archetype | Use when | Typical move |
| --- | --- | --- |
| Cropped-word poster | A concept or product name can become the image | One word at `clamp(6rem,18vw,24rem)`, cropped by an edge, with tiny labels nearby |
| Giant-date/numeral poster | Events, reports, launches, versioned products | Date/number occupies 40%+ of section; content becomes a small grid of metadata |
| Split-field crossover | Need immediate value contrast | Light/dark halves with display type crossing the boundary via `mix-blend-difference` |
| Geometric-anchor poster | Abstract/technical/cultural subject | One oversized circle/ring/bar/triangle is the subject, not ornament |
| Masked-photo poster | A photo is available | Photo is high-contrast, grayscale/duotone, cropped as a shape, overprinted with type/fields |
| Rhythm/texture poster | Need motion or music/data energy | Repeating lines/dots/words create optical vibration behind restrained copy |
| Stacked-collage poster | Dense story or multiple assets | Hard-edged layers overlap with explicit `z-10/z-20/z-30` and no soft shadows |

Avoid the timid middle: a centered heading, a paragraph, three rounded cards, and a small accent line is Swiss-flavored web minimalism, not a dramatic poster. Avoid the opposite failure too: unreadable pileups, random giant dates, decorative microtype that does not communicate, or repeating the same motif because it worked once.

## Image authorship

Do not merely place images. Author them like poster material:

- crop around the meaningful subject, not the center of the file;
- use scale juxtaposition, angle, mask, duotone, overprint, or halftone;
- caption or index images when they carry source evidence;
- make one image fragment the dominant argument when the prompt is photo-led;
- avoid rounded thumbnails unless the brief is explicitly UI.

## Avoid UI/product language unless the subject is UI

Most posters are not landing pages. Avoid reflexive web-language artifacts:

- CTA-button stacks, feature cards, dashboard panels, pricing-table rows, “learn more” modules, and product-marketing blocks.
- Labels like “recap,” “index,” “fig,” “system,” “channel,” or “route” when they are not real source content.
- Rounded cards, soft shadows, button groups, nav-like headers, SaaS feature matrices, and app-dashboard grids.

A call to action can exist, but it should feel like a poster instruction (`Reserve seats`, `Book the night train`, `Vote Sunday`, `Bring a demo`) rather than a web button module unless the task is explicitly a UI.

Source websites often contain navigation copy (`View documentation`, `Get started`, `Read the docs`, `Open GitHub`). Do not promote it into a poster CTA; derive a poster instruction from the subject, or omit the CTA in a print artifact. On a web page or UI the user asked for, a real product action (sign-up, install, docs) may keep its label.

## What the rendered image shows

Use these to diagnose a render that looks wrong; `SKILL.md` Done when is the finish line, not a second pass through this list.

Data attributes do not show in the image. A poster marked `data-lineage="geigy-scientific"` that looks like nodes and arrows on a white page has not reached that lineage; the rendered image has to carry it.

What the rendered image has to show:

- **Visual grammar:** if the claimed lineage is travel, object, Geigy/scientific, theatre, or photomontage, the dominant form must visibly match that lineage without reading attributes.
- **Readable at image scale:** title, date/key fact, CTA/body must be visible in the screenshot, inside the canvas, not hidden by crop, and not dependent on zoom.
- **Source-support readability:** source-bearing support copy is not exempt just because it is smaller than the headline. If a line preserves a real fact such as “run locally via CLI,” every word must remain readable at image scale or the fact should move to a protected/quiet field.
- **No split-field text loss:** critical text must not straddle a light/dark or image/field boundary unless each side deliberately flips color or the whole line sits on a solid backing. `z-index` does not fix black text crossing a black field.
- **Source fidelity:** the visible poster preserves required names, dates, places, sequence beats, source images, or measured facts; attributes cannot compensate for missing public content.
- **Reads as a poster:** the 1440 screenshot, viewed whole, shows no card or module grid, equal-width column rows, tracked caps eyebrow over each block, centered hero stack, or nav-like band inside the artwork.
- **Image roles:** each image's role (place, person, evidence, sequence) shows through crop, scale, or overprint, not only through `data-image-role`.
- **Print material:** chosen print-process effects (overprint, halftone, grain) are visible but stay out of the reading path.
- **No UI scaffolding:** no card, dashboard, or module structure is visible unless the subject is explicitly UI.
