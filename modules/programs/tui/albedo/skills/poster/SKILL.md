---
name: poster
description: >-
  Use when the user asks for a poster, a poster-style or Swiss-style web page,
  section, or print artifact, a bold typographic editorial layout, or work in
  the International Typographic Style or the manner of Swiss designers such as
  Müller-Brockmann, Hofmann, Weingart, or Troxler, or a grid-breaking layout
  with oversized cropped type. Not for questions about Switzerland itself.
license: MIT
compatibility: >-
  Requires Tailwind CSS (a project setup or the CDN) and the albedo browser
  binding for rendered proof; Impeccable runs through Nix.
metadata:
  author: adewale, adapted by Adam0
  version: "3.0.0"
  short-description: Swiss poster layouts and typography with Tailwind CSS
  source: https://github.com/adewale/swiss-poster-skill/tree/887cbec3078f86a688e81646934299618eb75225/swiss-poster
---

# Swiss poster design

Swiss posters from the 1900s to the 1980s were public communication: read from
the street, fast to parse, and memorable because one large form carried the
message. This skill turns that into web and print work: grotesque or
lineage-appropriate type at extreme scale, layouts that start on a grid and
break it, cropped forms, and a protected path for the words people must read.

## Scope

- For a page, component, landing page, or Tailwind styling, deliver
  implementable HTML, Tailwind, and CSS. Produce a standalone SVG or print file
  only when the user asks for one.
- Apply the style at the scope asked: restyling one section leaves the rest of
  the site alone. An explicit request for this style is the visual direction
  for that section, so frontend's match-the-existing-interface rule applies
  only outside it; keep the site's fonts, tokens, and dark-mode setup where
  the lineage leaves them open.
- When the user wants clean corporate Swiss minimalism without poster drama,
  restrain the composition rather than forcing it.
- When the user asks for a poster in another named style (academic A0, 80s
  retro), follow that style instead of this one. Keep three things from this
  skill: the protected reading zone, `data-critical` marking, and the rendered
  proof (screenshots plus the `data-critical` check). Constraints, Defaults to
  avoid, the Impeccable scan, and the Done when checks for lineage visibility and
  Impeccable findings don't apply.
- If this skill loads for a non-design meaning of "Swiss" (geography, tax,
  residency, Swiss German), ignore it and answer normally.

## Workflow

1. **Collect the source facts.** Gather, for your own use, the real names,
   dates, places, sequence beats, images, and the action the reader should
   take. These become the poster's copy. Where the user's material or the
   well-known record lacks an exact fact, use a broader true label rather than
   inventing one, and name the missing input briefly in your reply, not in the
   poster. Build to the format asked for (portrait sheet, landscape, one-page
   recap, sequence, matrix, map). Image roles, beat counting, and the
   `data-encoding` format: `references/composition.md` (Artifact fidelity
   before style).
2. **Pick a lineage for the subject.** A product suits an object poster, a
   place suits travel or photomontage, a schedule suits Zurich public-notice
   order, science suits a Geigy plate, music suits Troxler rhythm, typography
   suits a specimen or New Wave rupture. The lineage sets type, palette, image
   handling, and how loud the type gets. Fonts come from the role table in
   `references/design-system.md` (neo-grotesk, condensed, serif/display, mono,
   custom lettering); IBM Plex Sans is the open neo-grotesk fallback, not the
   answer for every era. Details: `references/lineage.md`.
3. **Choose one dominant graphic event** that carries the subject: a cropped
   word, giant date, object, ring, hard color field, or cropped photo filling
   roughly 35-70% of the first viewport and pinned to or bleeding past an edge.
   Add 2-4 microtype clusters of real data, hard figure/ground, and one graphic
   system (repetition, rhythm, halftone, or photo treatment). Restrained
   lineages (Zurich, Hofmann, object, scientific) may keep the anchor plus one
   or two of these. Archetypes and the reading-zone method:
   `references/composition.md`.
4. **Separate reading from image.** Title, key date or fact, body, and action
   sit on a quiet field at the highest z-index with strong local contrast.
   Graphic layers sit below, `aria-hidden="true"` and `pointer-events-none`
   (so screen readers skip them and clicks reach the copy), and may be cropped
   or demoted to texture.
5. **Build it** on `grid grid-cols-12`, then let selected elements escape.
   Tokens, type scale, and font roles are in `references/design-system.md`,
   markup patterns in `references/components.md`, and config in
   `references/tailwind-config.md`.
6. **Render, look, and fix** with the steps under In Albedo.

## Constraints

Each rule states its reason; where a case isn't covered, follow the reason.

- **Grid first, then escape.** Start from `grid grid-cols-12`; breakouts use
  negative margins, absolute positioning, or overflow, because an escape only
  reads as intentional against an order the viewer can sense. Overlaps get an
  explicit `z-10`/`z-20`/`z-30` order so they read as decisions rather than
  bugs. The grid is construction, not the look: the finished poster should
  read as proportioned print, not as columns of web modules.
- **Neutrals and text tone.** Stone neutrals plus one accent with opacity
  variants. Secondary text is `stone-900/70`; non-essential metadata uses
  `/40`, but a caption or support line that carries a source fact uses `/70`
  or stronger, because it has to read at screenshot scale. Don't use
  `stone-500`-`700` for text: an opacity token keeps its hierarchy on inverted
  and dark sections, and a fixed mid-stone doesn't. Use `stone-50`/`stone-950`
  rather than raw `#fff`/`#000`, which read as browser defaults; keep the page
  near neutral rather than cream, unless a lithographic or paper-print lineage
  calls for paper tone.
- **Accent and inks.** The default accent is `#C8102E`. Pick another when the
  subject or lineage suggests one (accent table in
  `references/design-system.md`, palette breadth in `references/lineage.md`).
  In type-led lineages, use the accent boldly, in full-width bands, large
  shapes, or mega type, up to 30-40% of the surface. A travel, scientific,
  civic, or photomontage lineage may use a limited flat-ink palette of 2-3
  hues or a duotone pair instead, each with a role (place, variable, warning,
  party, route, overprint) and marked `data-palette`. No gradient palettes
  unless the subject is an optical or color study, because these posters were
  printed in flat inks; CSS gradients that draw halftone or line-field texture
  are fine.
- **Scale.** In type-led lineages, set display type with `text-[clamp(...)]`
  and `leading-[0.85]` or tighter (or `leading-none`), and set labels at
  `text-[11px]`. Aim for about 10x between the largest and smallest type; near
  3x it reads as restrained International Style rather than a poster. Keep
  that tight leading for single-line or aria-hidden display type; a multi-line
  critical title needs enough leading that its lines do not touch. Object,
  travel, and scientific posters may let the image, object, or data carry the
  scale instead.
- **Allocate contrast; do not lower it.** The poster stays severe, but inside
  each reading zone the critical text is the strongest signal. Body copy and
  CTAs stay off high-contrast mega-type, routes, diagrams, and photos, and no
  critical line straddles a light/dark boundary unless each side flips color,
  because two strong signals in one rectangle mask each other.
- **Body copy is plain.** Flush-left, never justified (browsers justify
  without hyphenation and open rivers), `font-normal`, with comfortable padding
  and at least WCAG AA contrast against its actual backing. Bold and thin
  weights belong to display type, so weight contrast stays a display-scale
  signal.
- **No horizontal scroll.** Every section with bleed, negative margins, absolute
  breakouts, wide `vw` elements, or cropped type has `overflow-hidden`,
  `overflow-x-hidden`, or `overflow-clip` on its wrapper, because a sideways
  scrollbar reads as a broken page, not a bleed.
- **Responsive pages work at 320px.** Default to `col-span-12`, fluid `clamp()`
  type, aggressive offsets only from `md:` up, no fixed widths that force
  sideways scroll, and 44px touch targets. Drama shrinks on mobile but stays
  dominant. 320px is the narrowest common phone width.
- **Rectilinear.** `rounded-none`, or `rounded-sm` at most, on structural
  elements, because rounded corners read as app UI rather than print.
  Rotation is optional: at most one or two rotated elements per section, each
  along a chosen axis (vertical edge, diagonal slash, radial anchor), so each
  rotation reads as a decision; many sections need none.
- **Public copy only.** Visible text is what a printed poster would carry.
  Leave out process words (dimensions, hex codes, "brief", "prompt", "skill",
  "source material", "single accent", "generated", "audit", eval labels),
  designer or school names used as style labels ("after Weingart", "Swiss
  Style"), implementation notes, and labels that index nothing real ("Fig.",
  "Index", "Grid 04", "Layer 01", "System", "Route"). Process notes go outside
  the artwork, and only when the user asks. Microtype is real credits,
  captions, coordinates, or schedule. A CTA reads as a poster instruction
  ("Reserve seats", "Vote Sunday"), not web chrome such as "Get started" or
  "Read the docs" copied from a source site.
- **Mark critical text.** On every poster, mark the title, key date or
  fact, body, and action with `data-critical="title|date|body|cta"`; the
  rendered check reads only marked text. Use `data-encoding` on diagrammatic
  posters and `data-image-role` on image-led ones: naming what each mark or
  image encodes is how you catch fake nodes and wallpaper photos. The other
  markers (`data-reference` for the embodied historical move,
  `data-source`/`data-beat`, `data-palette`, and the `data-lineage` set in
  `references/lineage.md`) are optional; add them when the source is dense or
  the user wants decisions traceable.
- **Dark mode (responsive pages and site sections only).** Every color token
  gets a `dark:` variant with Tailwind's `media` strategy, so the page follows
  the OS setting; an inverted section flips too (`bg-stone-900
  dark:bg-stone-50`) unless it should stay dark in both modes. When restyling
  inside an existing site, follow its dark-mode setup, or skip this if it has
  none. A fixed-size poster or print artifact keeps one color scheme, since it
  is a single artwork.

## Defaults to avoid

Generated frontends drift toward the same handful of looks, and a general "make
it distinctive" only swaps one default for another. Glow, blur, and gradients
are fine when they come from the subject or lineage (a glow
poster, an optical study). Otherwise, do not use:

- purple, violet, or cyan gradients, cyan on black, gradient text,
  decorative glow, blur, or soft shadows;
- a centered hero stack over equal feature cards, identical icon-tile grids,
  cards inside cards, or an accent stripe taped to one side of a box;
- pill-shaped buttons or rounded image thumbnails;
- italic, bolded, or recolored single words used for emphasis inside a
  sentence headline; put the accent on a whole display element instead (a
  thin/bold pairing of whole words at display scale is fine);
- numbered "01 / 02 / 03" section labels or "Section 01" tags, unless the
  numbers index real content;
- monospace labels as "technical" decoration rather than for code, data, IDs,
  or metadata;
- Inter, Roboto, Geist, Space Grotesk, or Plus Jakarta Sans, or IBM Plex Sans
  by reflex when the lineage's font role (`references/design-system.md`)
  points elsewhere;
- cream or beige page tones outside a lithographic or paper-print lineage;
- a big number over three stat blocks, or sparkline garnish;
- route lines, nodes, arrows, or axes that encode no real fact, and diagrams
  on subjects that are not systems or data;
- a full-bleed photo used as background wallpaper instead of a cropped
  subject, place, or evidence;
- the dark-right-field, red-bar, cropped-word, and rings recipe on every
  subject; it is this style's own habitual output, so pick the archetype from
  the subject instead (`references/composition.md`).

## In Albedo

- **With the `frontend` skill.** For web and UI work, also load `frontend`
  (`await commands.frontend()`) and follow it for the build, visual check, and
  report, with these overrides:
  - Direction: this skill pins the lineage, anchor, palette, and type.
  - Generated-look list: it does not veto the poster's own choices (zero
    radius, hard rules, a red or vermilion accent on a dark field are intended
    here). Its cream-serif and card-kit entries still apply, and so does its
    template-chrome entry, except monospace for labels that carry real data,
    IDs, or measurements, which the Geigy and technical lineages use.
  - Palette: where frontend's design plan asks for 4-6 named colors, list the
    stone neutrals plus the accent or ink set instead.
  - Plan: keep it to a few lines naming the lineage, the dominant event, and
    the palette; skip its self-check and revision note, since choosing the
    lineage by subject already does that job.
  - Checks: Rendered proof below replaces frontend's check cadence. Check once
    when the build is complete, and again only after a change; frontend's
    load-error, focus, and interactive-state checks run in that same pass.
  - Microtype: it carries real data (credits, dates, coordinates); it is not a
    tracked caps label over every block, which frontend also flags.

- **Rendered proof.** Run the `frontend` visual-check recipe
  (`print((await skills.read("frontend", "references/visual-check.md")).content)`)
  and look at each screenshot. A responsive page uses the recipe's 1440 and
  390 screenshots and its 320 overflow check; a fixed-size poster uses one
  screenshot at its canvas size, since it does not reflow. When the build is
  complete, call the recipe's `size(w, h)` for each of those sizes and run the
  check below at each. Then run Impeccable once. Rerun the check or Impeccable
  only after changing the page. A row with anything other than `covered: 0,
  clipped: False` names the element to fix:

  ```python
  print(await page.evaluate("""(() => {
    const out = [...document.querySelectorAll("[data-critical]")].map(e => {
      e.scrollIntoView({block: "center", inline: "center"});
      const r = e.getBoundingClientRect();
      const covered = [[.5,.5],[.1,.5],[.9,.5],[.5,.15],[.5,.85]].filter(([fx, fy]) => {
        const top = document.elementFromPoint(r.left + r.width*fx, r.top + r.height*fy);
        return !top || !(e.contains(top) || top.contains(e));
      }).length;
      const clipped = r.width < 1 || r.height < 1 ||
        r.left < -1 || r.right > document.documentElement.clientWidth + 1;
      return {role: e.dataset.critical, text: e.textContent.trim().slice(0, 40), covered, clipped};
    });
    scrollTo(0, 0);
    return out;
  })()"""))
  ```

  The check samples five points per element, so it misses a thin line through
  the glyphs; the screenshot is the final judge. Fix covered text with the
  quiet-field moves in `references/composition.md` (Protected reading zone):
  move the graphic, demote it to texture, or give the text a solid field. When
  `browser.spawn()` finds no Chrome, pass one from Nix:
  `executable=(await run("nix", "build", "--no-link", "--print-out-paths", "nixpkgs#chromium").text()).split()[-1] + "/bin/chromium"`.

- **Images.** Use the user's own images first: uploads come from
  `await files.image(index)`; save them beside the page and crop them as
  poster material. Generate a raster with `imagegen.generate` only when the
  user asks or agrees, since it may cost quota, and never for images that
  stand as evidence of a real person, place, or event, because a generated
  image would pass as a record of it. This replaces frontend's default of
  generating rasters. Crop and treat every image per
  `references/composition.md` (Image authorship) and the Image, Geometry &
  Texture patterns in `references/components.md`.

- **Slop scan.** Run Impeccable through Nix:
  `await run("nix", "shell", "nixpkgs#nodejs", "-c", "npx", "--yes", "impeccable", "detect", path).text(check=False)`.
  It exits 2 when it finds anything, so read the output rather than the exit
  status. Impeccable misses some Defaults to avoid; fix any you see in the
  screenshots too. Fix the gradients, glows, pills, and fonts it flags, but
  low-contrast or tight-leading flags on `aria-hidden` texture or display type
  are intentional here; say so instead of flattening the poster.

## Done when

- A responsive page: the 1440 and 390 screenshots show the title, key fact or
  date, and action readable at a glance, and the frontend overflow check at 320
  reports count 0. A fixed-size poster is screenshotted at its own canvas size
  and skips the 320 checks.
- At each checked size, every `data-critical` row reports `covered: 0,
  clipped: False`.
- The lineage and source facts are visible in the image without reading the
  markup, support lines that carry a real fact are readable at screenshot
  scale, and the 1440 screenshot (or the canvas), viewed whole, shows no card
  or module grid, equal-width column rows, tracked caps eyebrow over each
  block, centered hero stack, or nav-like band inside the artwork.
- Impeccable findings are fixed, or explained as intentional texture or display
  type.

## References

| Need | File |
| ---- | ---- |
| Dominant event, reading zones, contrast channels, source fidelity, archetypes, image authorship, poster CTAs, diagnosing a weak render | `references/composition.md` |
| Period and genre, typography and palette by lineage, embodied references, design-history cautions (non-Latin scripts, school labels) | `references/lineage.md` |
| Color tokens, type scale, font roles, grid, breakpoints, dark mode | `references/design-system.md` |
| Markup patterns: reading-zone wrapper, archetypes, image and rotation, UI parts | `references/components.md` |
| `tailwind.config.js`, `@theme` block, fonts, CDN setup | `references/tailwind-config.md` |
| Restyling an existing page, audit criteria | `references/restyling.md` |
| Designers, key works, sources | `references/research.md` |
