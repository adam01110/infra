# Skeleton loading pattern

A skeleton is a simplified placeholder shown while content loads. It shortens the perceived wait and prevents layout shift.

Style the real semantic elements in place rather than inserting placeholder `<div>`s. One hook on the container (`aria-busy="true"`, scoped by a class such as `.skeleton`) applies a treatment per element type: text becomes rounded bars, media and avatars become solid blocks, and buttons, inputs and chips keep their own shape and take the fill. The markup does not change for the skeleton, and items can be empty or hold real text.

`clip-path` with `shape()` draws the text bars. Each bar is one closed subpath of a single `shape()`, so bars can have rounded ends and different lengths, which `text-decoration` and gradient tricks cannot do.

For indeterminate activity when the layout is unknown, see the `spinner` guide. For determinate loading, see the `progress` guide.

## 1. Loading state

Put `aria-busy="true"` on the container and scope every skeleton style to it, so removing the attribute restores the real content.

```html
<!-- Announce loading once; hide the placeholders from assistive tech.
     The status element is empty here and stays on the page; script sets its text. -->
<p class="loading-status visually-hidden" role="status"></p>
<section class="cards skeleton" aria-busy="true" inert aria-hidden="true">
  <article>
    <img src="/images/launch-event.jpg" alt="Crowd at the product launch event" width="160" height="100">
    <h2></h2>
    <p></p>
    <a href="/more"></a>
    <button type="button">Subscribe</button>
  </article>
</section>
```

- `inert` blocks interaction, and `aria-hidden="true"` stops screen readers reading stale or empty text. The `role="status"` message gives one generic announcement instead; hide it with the project's visually-hidden utility class, not `display: none` or `hidden`, which remove it from the accessibility tree.
- Keep the status element on the page, empty, before the skeleton appears, and set its text afterward. Live regions announce only changes, so text that arrives together with the element is not announced. Use one status element per independently loading area, outside its skeleton container so it survives the toggle.
- Do not add `<figure>` wrappers or other markup that exists only for the skeleton: the same markup serves the loading and loaded states, so skeleton-only elements would linger or need removing when content arrives.
- When loading finishes, toggle `aria-busy`, `inert` and `aria-hidden` together and clear the status text, so the stale message is not read later.
- VoiceOver skips a message identical to the previous one from the same region, even if the region was emptied in between. Track the last message per status element and, when a message repeats, append a no-break space (`\u00A0`) so it differs; the space is not read aloud.

```js
const status = document.querySelector('.loading-status');
let lastMessage = ''; // One per status element
let pending; // Pending announcement timer
// Set the text after the region exists; the 100ms delay is an example value
const startLoading = (message) => {
  pending = setTimeout(() => {
    if (message === lastMessage) message += '\u00A0'; // Differs from the last one, so VoiceOver announces it again
    lastMessage = message;
    status.textContent = message;
  }, 100);
};
// Cancel a pending announcement too, or it lands after loading finished
const finishLoading = () => { clearTimeout(pending); status.textContent = ''; };
```

## 2. Colors

Skeleton colors belong to the surface. Define `--skeleton-tone` on the container and derive it from the surface with `color-mix(in oklab, …)`, mixing a little of the text color into the surface color, so a darker surface gets a darker skeleton. Derive a lighter `--skeleton-highlight` the same way for the shimmer. Mix in `oklab`, not `srgb`, which blends unevenly, and use the container's real background and text tokens.

Handle forced colors mode. It replaces text and background colors, so the transparent text would show and the bar and block fills would disappear. Opt only the placeholder elements out with `forced-color-adjust: none`, not the container: the property inherits, so setting it on the container also keeps the cards' own borders and backgrounds in the page's colors, where they almost vanish. Use a system color for the tone, so the placeholders follow the user's theme.

```css
@media (forced-colors: active) {
  .skeleton[aria-busy="true"] {
    --skeleton-tone: GrayText;
    --skeleton-highlight: GrayText; /* Same as the tone, so there is no shimmer */
  }

  /* On the placeholders, not the container: the property inherits to the cards' borders */
  .skeleton[aria-busy="true"] :is(p, h2, li, a, input, button, img, video, canvas) {
    forced-color-adjust: none;
  }
}
```

## 3. Text

Text, standalone links and list items share one rule that hides the content and applies the fill. Each element then sets its own bars in a `--bars` custom property, built from a small `--skeleton-bar()` CSS function, so headings, paragraphs and links differ in bar count and length but not in the rule. Links inside a paragraph, list item or heading are hidden along with the surrounding text rather than styled separately, so the selector excludes them; `:where()` keeps that exclusion from adding specificity.

```css
/* One rounded bar. --i is the line index, --end is where the bar ends, --start offsets it.
   Reads --bar-height, --bar-gap and --bar-radius from the element it is used on. */
@function --skeleton-bar(--i <number>: 0, --end <length-percentage>: 100%, --start <length>: 0px) {
  --y: calc(var(--i) * (var(--bar-height) + var(--bar-gap)) + var(--bar-gap) / 2);
  result: move to calc(var(--start) + var(--bar-radius)) var(--y),
    hline to calc(var(--end) - var(--bar-radius)),
    arc to var(--end) calc(var(--y) + var(--bar-radius)) of var(--bar-radius) var(--bar-radius) cw,
    vline to calc(var(--y) + var(--bar-height) - var(--bar-radius)),
    arc to calc(var(--end) - var(--bar-radius)) calc(var(--y) + var(--bar-height)) of var(--bar-radius) var(--bar-radius) cw,
    hline to calc(var(--start) + var(--bar-radius)),
    arc to var(--start) calc(var(--y) + var(--bar-height) - var(--bar-radius)) of var(--bar-radius) var(--bar-radius) cw,
    vline to calc(var(--y) + var(--bar-radius)),
    arc to calc(var(--start) + var(--bar-radius)) var(--y) of var(--bar-radius) var(--bar-radius) cw,
    close;
}

.skeleton[aria-busy="true"] :is(p, h2, li, a:where(:not(:is(p, li, h1, h2, h3) a))) {
  /* Bar height follows the element's own glyphs, and the gap fills the rest of the line,
     so bars sit on the real line pitch for any font size or leading. No per-element overrides. */
  --bar-height: 1.25cap; /* Real text reads taller than its cap height alone */
  --bar-radius: calc(var(--bar-height) / 4); /* Half the height gives fully round ends */
  --bar-gap: calc(1lh - var(--bar-height));
  display: block;
  min-block-size: calc(var(--lines, 1) * 1lh); /* Reserves the height of the real text lines */
  line-clamp: var(--lines, 1); /* Limits real text to the bar count (see Fallbacks) */
  overflow: hidden;      /* Clips whatever the clamp or fallback cuts off */
  user-select: none;
  color: transparent;
  text-decoration: none; /* Link underlines would otherwise show through */
  background-color: var(--skeleton-tone);
  clip-path: var(--bars); /* Each element below sets its own --bars */
}

/* Inline links keep their own color and underline, so make them inherit the hidden text */
.skeleton[aria-busy="true"] :is(p, h2, li) a { color: inherit; text-decoration: none; }

/* Each bar is --skeleton-bar(line index, end position); --lines is the bar count (default 1) */
.skeleton[aria-busy="true"] h2 {
  --bars: shape(from 0 0, --skeleton-bar(0, 88%));
}

.skeleton[aria-busy="true"] p {
  --lines: 3;
  --bars: shape(from 0 0, --skeleton-bar(0, 100%), --skeleton-bar(1, 92%), --skeleton-bar(2, 68%));
}

.skeleton[aria-busy="true"] a:where(:not(:is(p, li, h1, h2, h3) a)) {
  --bars: shape(from 0 0, --skeleton-bar(0, 42%));
}
```

Set the shape on `--bars` and read it with `clip-path: var(--bars)`. Do not call `--skeleton-bar()` directly inside a `clip-path: shape()` declaration: some browsers then discard the rules that follow it.

Derive the bar size from the element instead of tuning it per element. `cap` follows the element's font size, so a heading gets taller bars than body text with no override, and `lh` gives the line pitch, so bars land where the real lines would and the placeholder is as tall as the text for any leading. Do not size bars in `lh` alone, which scales with line height rather than glyph size, or with fixed values that need a different number for each element.

Set `--lines` to the bar count (default `1`). `line-clamp` limits the real text to that many lines, and the `lh`-based `min-block-size` reserves their height, which `line-clamp` alone does not. A `min-block-size` does not stop surplus text from growing the box, so where `line-clamp` is unsupported, use the fallback below.

For more than one bar, call `--skeleton-bar()` once per bar with its index and end position; `shape()` cannot repeat a path from a count, so each call is written out. Bars are offset by `n × 1lh`, and `--lines` is the bar count so `min-block-size` reserves the total height.

Bars reused across elements can be memoized once in the shared rule, named by index and end position, so each element only lists them. They resolve against each element's own `--bar-*` values.

```css
.skeleton[aria-busy="true"] :is(p, h2, li, a:where(:not(:is(p, li, h1, h2, h3) a))) {
  --skeleton-bar-0: --skeleton-bar(0);
  --skeleton-bar-1-92p: --skeleton-bar(1, 92%);
}

.skeleton[aria-busy="true"] p {
  --bars: shape(from 0 0, var(--skeleton-bar-0), var(--skeleton-bar-1-92p), --skeleton-bar(2, 68%));
}
```

| Element | Treatment |
|---|---|
| `h1`–`h3` | 1 bar, sized by the heading's own font size so the hierarchy matches the real template. For headings that usually wrap, add a second `--skeleton-bar()` and set `--lines: 2`. The examples select only `h2`; add `h1` and `h3` to the shared text, forced-colors and fallback selectors when the template uses them, each with its own `--bars`. |
| `p` | 3 bars, the last one shorter, like a real paragraph. A paragraph that is one line in the real template (a byline or metadata row, for example `p:has(> time)`) gets 1 short bar and `--lines: 1`, so the card does not read as extra paragraphs. |
| `li` | 1 bar each, drawn by `li::after`, with the native marker replaced by a `li::before` dot (see Lists); vary the widths. Leave the list's padding alone so the indent matches the real list. |
| `a` | A standalone link (not inside `p`, `li` or a heading) gets 1 short bar ending at 42%. Inline links are hidden with the surrounding text. |

## 4. Lists

List items are one line tall like the text, not tall blocks. Hide the native marker and draw the bullet with `li::before`, because a `::marker` cannot be sized reliably. Set `list-style: none`, make the item `position: relative`, clear its own fill, and draw the bar with `li::after` using the shared `--bar-height` and `--bar-radius`, so list items match the other bars. Place the dot in `em` units so it scales with the item's text, in the flat `--skeleton-tone` color. Leave the list's `padding-inline-start` alone so the indent matches the loaded list and nothing shifts when loading finishes. Set `clip-path: none` and `overflow: visible` so the dot, which sits outside the item, is not clipped. This applies to numbered lists too.

```css
.skeleton[aria-busy="true"] li {
  list-style: none;      /* Hides the native marker */
  position: relative;
  background: none;      /* The bar is drawn by ::after */
  clip-path: none;       /* Would clip the dot outside the item */
  overflow: visible;     /* Lets the dot show */

  &::before,
  &::after {
    content: "";
    position: absolute;
    background-color: var(--skeleton-tone);
  }

  &::before {
    inset-inline-start: -1.25em;
    inset-block-start: .5lh;
    translate: 0 -50%;
    inline-size: .6em;   /* Scales with the item's text size */
    block-size: .6em;
    border-radius: 50%;
  }

  &::after {
    inset-inline-start: 0;
    inset-block-start: calc(var(--bar-gap) / 2);
    inline-size: var(--line-one, 100%); /* Set per item to vary widths */
    block-size: var(--bar-height);
    border-radius: var(--bar-radius);
  }
}
```

## 5. Media and avatars

Style the real `<img>`, `<video>` or `<canvas>` in place rather than swapping in a placeholder `<div>`. Push the picture out of the box so the tone shows through, and reserve space with `aspect-ratio`, which needs a definite dimension, so set `inline-size` (or `block-size`) as well.

```css
.skeleton[aria-busy="true"] :is(img, video, canvas) {
  background-color: var(--skeleton-tone);
  aspect-ratio: 16 / 10;
  object-position: -9999px 0; /* A length, not a percentage, moves the picture outside the box so it is clipped */
}

.skeleton[aria-busy="true"] .avatar {
  border-radius: 50%;
  aspect-ratio: 1;
}
```

- Use a length for `object-position`; a percentage does not move the picture out of the box.
- Do not remove the picture with `content: linear-gradient()`: it is not interoperable and does not work on `<video>` or `<canvas>`.
- Neither technique works on an inline `<svg>`.
- Remove the `controls` attribute from a skeleton `<video>`, since the browser's controls still draw over the placeholder.

## 6. Controls and chips

Buttons, inputs, badges and chips are themselves the visible shape and have no children with their own skeleton treatment. Keep their own size, padding, border width and `border-radius`, and only hide the content and apply the fill. Replacing them with text bars or giving them a fixed block size would shift the layout when the real control arrives.

Containers such as a card, `<footer>` or `<nav>` keep their real background and layout; style the text, media and controls inside them instead.

```css
.skeleton[aria-busy="true"] :is(button, input) { /* Add badge and chip selectors here */
  color: transparent;
  border-color: transparent; /* Keeps the border width, so the box does not change size */
  caret-color: transparent;
  background-image: none;    /* Drop a real gradient; the shimmer sets its own */
  user-select: none;
  background-color: var(--skeleton-tone);
}

.skeleton[aria-busy="true"] input::placeholder {
  color: transparent;
}

.skeleton[aria-busy="true"] button > * { /* Add badge and chip selectors here too */
  visibility: hidden; /* Icons and nested elements keep their space but disappear */
}
```

Put a representative label in the skeleton markup (as in the example above) so the control gets its natural size. If the label is unknown, give an empty button a line box with `::before { content: "\200b" }` and size its inline axis with `ch` or `em`, not a fixed length.

| Element | Treatment |
|---|---|
| `button` | Own padding, border and radius, with the tone as its fill and the label hidden. |
| `input` | Own size, padding, border and radius, with the tone as its fill; value and placeholder hidden. |
| Badge, chip | Own padding and radius, with the tone as its fill and the text hidden. |

## 7. Simplify

A skeleton is a simplification, not a copy. Keep what defines the silhouette (media, title, a few lines of body, the primary action) and hide the rest.

- Cap long text at 3 or 4 bars by calling `--skeleton-bar()` that many times; `line-clamp` (or its fallback) and `overflow: hidden` keep surplus text from adding lines.
- Cap collections at a few items with a fixed `:nth-child(n + N)` selector and `display: none`. If the count must come from a custom property, read it in a small script, because CSS cannot use a custom property inside `:nth-child()`.
- Remove whole cards or rows with `display: none`. For items inside a card, use `visibility: hidden` so the card height does not change when the real content arrives.
- To decide what to hide, ask whether removing it changes the container's height. If it does, keep or reserve it.

## 8. Shimmer

Add a shimmer so users can tell the placeholders are loading, not broken.

Paint the shimmer on each placeholder shape's own `background`, not on a parent overlay, so every element works alone and you can apply the skeleton to just the part of a card that is updating. Keep the tone as `background-color` and add a 110° `linear-gradient` as `background-image` that runs transparent, `--skeleton-highlight`, transparent. Use `background-attachment: fixed` so all shapes share one coordinate space and sweep in sync, and animate `background-position` with keyframes over about 1.8s, linear and infinite. Do not use `mix-blend-mode`: it assumes a light surface, while the themed `--skeleton-tone` and `--skeleton-highlight` already adapt to any surface.

With `background-attachment: fixed` the sweep is sized to the viewport, so a small loading area catches the highlight only briefly on each pass; shorten the duration for small areas.

List items paint the shimmer on their `li::after` bar, not on the `li`, which has no fill of its own.

Animate the background, not the `clip-path` shape or the bars' visibility, which flashes.

Apply the shimmer (gradient and animation) only under `@media (prefers-reduced-motion: no-preference)`. Otherwise the placeholders stay a flat `--skeleton-tone` fill.

## Fallbacks

### shape()

Baseline status for shape(): Newly available. It's been Baseline since 2026-02-24.
Supported by: Chrome 135 (Apr 2025), Edge 135 (Apr 2025), Firefox 148 (Feb 2026), and Safari 18.4 (Mar 2025).

If your Baseline target lacks `shape()` in `clip-path`, let those browsers show a solid `--skeleton-tone` fill with `border-radius` on the same elements, sized by `min-block-size` in `lh` units. The layout reservation still prevents shift; multi-line bars and variable lengths are the progressive enhancement.

```css
@supports not (clip-path: shape(from 0 0, close)) {
  .skeleton[aria-busy="true"] :is(p, h2, li, a:where(:not(:is(p, li, h1, h2, h3) a))) {
    border-radius: var(--bar-radius);
  }
}
```

Without `shape()`, each element is one solid rounded block. List items always draw one bar and keep their outside bullet.

### @function

Browser support for @function: Limited availability.
Supported by: Chrome 139 (Aug 2025) and Edge 139 (Aug 2025).
Unsupported in: Firefox and Safari.

If your Baseline target lacks `@function`, do not use CSS functions at all: write each bar out as a `shape()` subpath in `--bars`, and the same for the bullet's two arcs. Otherwise browsers without `@function` drop the `--bars` value and show a solid `--skeleton-tone` fill without bars. A single bar ending at 42%:

```css
.skeleton[aria-busy="true"] a:where(:not(:is(p, li, h1, h2, h3) a)) {
  --bars: shape(from var(--bar-radius) 0,
    hline to calc(42% - var(--bar-radius)),
    arc to 42% var(--bar-radius) of var(--bar-radius) var(--bar-radius) cw,
    vline to calc(var(--bar-height) - var(--bar-radius)),
    arc to calc(42% - var(--bar-radius)) var(--bar-height) of var(--bar-radius) var(--bar-radius) cw,
    hline to var(--bar-radius),
    arc to 0 calc(var(--bar-height) - var(--bar-radius)) of var(--bar-radius) var(--bar-radius) cw,
    vline to var(--bar-radius),
    arc to var(--bar-radius) 0 of var(--bar-radius) var(--bar-radius) cw,
    close);
}
```

For each further bar, add a `move to` and another closed rounded rectangle to the same `shape()`, adding `n × (--bar-height + --bar-gap)` to every y coordinate and giving it its own end position.

### line-clamp

No major browser supports `line-clamp` natively yet.

If your Baseline target lacks `line-clamp`, cap the height instead. `overflow: hidden` clips what exceeds it, and the cap equals the bar count's height in `lh` units, so the layout is unchanged.

```css
@supports not (line-clamp: 1) {
  .skeleton[aria-busy="true"] :is(p, h2, li, a:where(:not(:is(p, li, h1, h2, h3) a))) {
    max-block-size: calc(var(--lines, 1) * 1lh);
  }
}
```
