# Star rating

Build a star rating that supports half stars. Pick one variant from the task before writing any markup or CSS:

- Read-only (`<meter class="rating">`): displays an existing score.
- Interactive (`<input type="range" class="rating">`): collects a user rating, optionally showing an average score in a distinct fill until the user edits it. Use this variant when the task is ambiguous.

Do not build a rating from radio buttons, clickable `<span>`s or ARIA `slider` roles. The native range input already provides keyboard, pointer, touch and assistive technology behavior, which those would have to rebuild.

## Draw the stars with a mask and a gradient

Define custom properties for:

- `--star-size`: at least `3rem`, so each half star is `1.5rem` (24px); shrink it with `clamp()` only on very narrow viewports.
- Filled, average and empty star colors for light and dark schemes.
- `--icon-star`: a `url()` to a star icon, such as an SVG file or data URI (see the `icons` guide).

Read `--max` and `--control-value` with typed `attr()` on `.rating`, and repeat `--icon-star` with `repeat-x` as a `mask` over a hard-stop `linear-gradient` driven by `--control-value`. In forced-colors mode, override the star colors with `light-dark(CanvasText, Highlight)` for filled stars and a `color-mix()` of `CanvasText` and `Canvas` for empty stars, so contrast with `Canvas` holds in any scheme, and opt out of color adjustment (see the `color` guide).

```css
:root {
  --color-star-filled: #fbbf24;
  --color-star-average: light-dark(#6366f1, #a5b4fc);
  --color-star-empty: light-dark(#c9c9d4, #4a4a58);
}

.rating {
  --max: attr(max type(<number>), 5);
  --control-value: attr(value type(<number>), 0);
  --_offset: 0px;
  --_dir: to right;
  --_edge: left;
  --_clip-left: var(--_offset);
  --_clip-right: 0px;
  --_display-value: var(--control-value);
  inline-size: calc(var(--star-size) * var(--max));
  block-size: var(--star-size);
  /* Hard stop at offset + display-value fills partial and half stars */
  --_stars-bg: linear-gradient(var(--_dir),
      var(--color-star-filled) calc(var(--_offset) + var(--_display-value) * var(--star-size)),
      var(--color-star-empty) 0);
  --_stars-mask: var(--icon-star) 0 0 / var(--star-size) var(--star-size) repeat-x;

  &:dir(rtl) {
    --_dir: to left;
    --_edge: right;
    --_clip-left: 0px;
    --_clip-right: var(--_offset);
  }

  @media (forced-colors: active) {
    --color-star-filled: light-dark(CanvasText, Highlight);
    --color-star-average: light-dark(CanvasText, Highlight);
    --color-star-empty: color-mix(in srgb, CanvasText 40%, Canvas);
    forced-color-adjust: none;

    &::-webkit-meter-bar,
    &::-webkit-slider-runnable-track,
    &::-webkit-slider-thumb {
      forced-color-adjust: none;
    }

    &::-moz-meter-bar,
    &::-moz-range-track,
    &::-moz-range-thumb {
      forced-color-adjust: none;
    }
  }
}
```

### Distinct filled and empty star icons

When empty and filled stars use different icons (such as an outlined star and a solid star), define `--icon-star-empty` and `--icon-star-filled` with matching outer silhouettes (for example an identical `viewBox` and `stroke-width`) so half stars align cleanly. One image cannot show two icons, so composite three `mask` layers: the empty icon across the whole row, a hard-stop gradient clipping at `--_fill-stop`, and the filled icon, which the clip limits to the filled portion.

Keep `attr()`-derived values (`--_fill-stop` in `--_mask-clip`, and `--_offset` in `mask-position`) out of the custom properties that hold the icon `url()`s; otherwise `attr()` tainting drops the `url()` layers. Apply the composite `mask` directly on `meter.rating` and on the range track pseudo-elements:

```css
.rating {
  --_fill-stop: calc(var(--_offset) + var(--_display-value) * var(--star-size));
  --_stars-bg: linear-gradient(var(--_dir),
      var(--color-star-filled) var(--_fill-stop),
      var(--color-star-empty) 0);
  --_mask-empty: var(--icon-star-empty) 0 0 / var(--star-size) var(--star-size) repeat-x;
  --_mask-filled: var(--icon-star-filled) 0 0 / var(--star-size) var(--star-size) repeat-x;
  --_mask-clip: linear-gradient(var(--_dir), #000 var(--_fill-stop), transparent 0);
}

/* On meter.rating */
mask: var(--_mask-empty) add, var(--_mask-clip) intersect, var(--_mask-filled);
mask-position: var(--_edge) 0 top 0, 0 0, var(--_edge) 0 top 0;
/* On &::-webkit-slider-runnable-track and &::-moz-range-track */
mask: var(--_mask-empty) add, var(--_mask-clip) intersect, var(--_mask-filled);
/* Shift the star layers without tainting url() */
mask-position: var(--_edge) var(--_offset) top 0, 0 0, var(--_edge) var(--_offset) top 0;
```

Because all stars share repeated `mask` layers on one element, enlarging only the hovered star is awkward and needs an extra mask layer.

To transition or animate the fill, mirror `--control-value` into a component-specific `@property` (`syntax: "<number>"`) instead of registering `--control-value` itself, and disable any transition or press animation under `prefers-reduced-motion: reduce`.

## Read-only rating: a meter

For an average or non-editable score, use `<meter class="rating" min="0" max="5" value="3.5">` with:

- An accessible name through `aria-labelledby`, pointing at visible text that includes the score (such as `Average rating: 3.5 out of 5`). Showing the number helps all users.
- An `aria-valuetext` repeating the score (such as `3.5 out of 5`), so screen readers do not announce a percentage such as "70 percent".
- Text fallback content inside `<meter>` stating the value (such as `3.5 out of 5`).

Keep the visible text, `aria-valuetext` and `value` in sync when the score changes. Reset the native styling on `meter.rating`, apply `--_stars-bg` and `--_stars-mask`, and clear the native WebKit and Firefox meter pseudo-elements:

```css
meter.rating {
  appearance: none;
  display: block;
  padding: 0;
  border: 0;
  background: var(--_stars-bg);
  mask: var(--_stars-mask);
  mask-position: var(--_edge) 0 top 0;

  &::-moz-meter-bar {
    appearance: none;
    border: 0;
    background: none;
  }

  &::-webkit-meter-bar,
  &::-webkit-meter-optimum-value,
  &::-webkit-meter-suboptimum-value,
  &::-webkit-meter-even-less-good-value {
    appearance: none;
    border: 0;
    background: none;
  }

  &::-webkit-meter-bar {
    block-size: 100%;
    inline-size: 100%;
  }
}
```

## Interactive rating: a styled range input

Use `<input type="range" class="rating" min="0" max="5" step="0.5" value="0" aria-valuetext="Not rated">`, adjusting `max` and `step` for other scales or whole-star increments, with an associated visible `<label>`. Set `aria-valuetext` to a string stating the scale, such as `"2.5 out of 5 stars"`. Use `"Not rated"` in the unedited initial state. After interaction, announce a value of 0 as `"0 out of 5 stars"`, or as `"Not rated"` if 0 means clearing the rating. If you show a visible `<output for="...">`, set `aria-hidden="true"` on it so screen readers do not announce every change twice alongside `aria-valuetext`.

Reset the range input's native styling, and add a visible `:focus-visible` outline with at least 3:1 contrast, offset so it clears the stars. Size the track to `(max - min + step) * star-size` with an invisible thumb one `step` wide (see the `slider` guide). That puts the `0` zone before the first star and centers every step on its star or half star, so native clicks select the right star without JavaScript. Paint the stars on the separate WebKit and Firefox track pseudo-elements, clipped past the leading `0` offset, so the focus ring on the input is never clipped:

```css
input[type="range"].rating {
  --min: attr(min type(<number>), 0);
  --step: attr(step type(<number>), 1);
  --_offset: max(0px, calc((var(--step) - var(--min)) * var(--star-size)));
  --_raw-preview: calc(var(--min) - var(--step) / 2 + var(--pointer-x) * (var(--max) - var(--min) + var(--step)));
  --_preview-value: clamp(var(--min), round(nearest, var(--_raw-preview), var(--step)), var(--max));
  --_display-value: var(--_preview-value, var(--control-value));
  inline-size: calc(var(--_offset) + var(--max) * var(--star-size));
  appearance: none;
  margin: 0;
  border: 0;
  background: transparent;
  cursor: pointer;

  &::-webkit-slider-runnable-track {
    block-size: 100%;
    background: var(--_stars-bg);
    mask: var(--_stars-mask);
    mask-position: var(--_edge) var(--_offset) top 0;
    clip-path: inset(0 var(--_clip-right) 0 var(--_clip-left));
  }

  &::-moz-range-track {
    block-size: 100%;
    background: var(--_stars-bg);
    mask: var(--_stars-mask);
    mask-position: var(--_edge) var(--_offset) top 0;
    clip-path: inset(0 var(--_clip-right) 0 var(--_clip-left));
  }

  /* Step-wide thumb aligns native step snapping with star halves without JS */
  &::-webkit-slider-thumb {
    appearance: none;
    inline-size: calc(var(--step) * var(--star-size));
    block-size: 100%;
    border: 0;
    background: transparent;
    box-shadow: none;
  }

  &::-moz-range-thumb {
    inline-size: calc(var(--step) * var(--star-size));
    block-size: 100%;
    border: 0;
    background: transparent;
  }
}
```

`attr()` reads only the `value` attribute, so changes to the `.value` property (from any script that sets it) are not reflected. Set `--control-value` from `.value` on load and on `input`, and set `aria-valuetext` (and any visible `<output>`) to a human-readable string such as `"2.5 out of 5 stars"`. If the input starts unrated, keep the initial `"Not rated"` until the first `input` event instead of calling `sync()` on load. Programmatic `.value` changes fire no `input` event, so call `sync()` after each one:

```js
const range = document.querySelector('input[type="range"].rating');
const sync = () => {
  range.style.setProperty('--control-value', range.value);
  range.setAttribute('aria-valuetext', `${range.value} out of ${range.max} stars`);
};
sync();
range.addEventListener('input', sync);
```

Preview the rating on pointer hover by setting `--pointer-x` to the pointer's position along the input, normalized from `0` to `1` and measured from the right on RTL pages. Skip touch and disabled inputs, and clear the property on `input` and `blur` as well as when the pointer leaves, so a lingering preview does not mask keyboard changes:

```js
const clear = () => range.style.removeProperty('--pointer-x');

range.addEventListener('pointermove', (event) => {
  if (event.pointerType === 'touch' || range.disabled) return;
  const { left, right, width } = range.getBoundingClientRect();
  const x = getComputedStyle(range).direction === 'rtl' ? right - event.clientX : event.clientX - left;
  range.style.setProperty('--pointer-x', Math.min(1, Math.max(0, x / width)));
});

for (const type of ['pointerleave', 'pointercancel', 'blur', 'input']) {
  range.addEventListener(type, clear);
}
window.addEventListener('blur', clear);
```

Optionally, show an existing average until the user rates:

1. Set `data-average="3.7"` on `input[type="range"].rating`. `--control-value` is not constrained by `step`, so the displayed average need not be quantized to it.
2. Override `--color-star-filled: var(--color-star-average)` on `.rating[data-average]:not([data-edited]):not(:hover)` with a distinct color.
3. On load, initialize `--control-value` and `aria-valuetext` (such as `"Not rated, average 3.7 out of 5 stars"`) from `dataset.average`. On the first `input` event, set `range.dataset.edited = ''` and let `sync()` take over.

## Browser support and fallback

### `attr()`

Browser support for attr(): Limited availability.
Supported by: Chrome 133 (Feb 2025), Edge 133 (Feb 2025), and Firefox 155 (Sep 2026).
Unsupported in: Safari.

Where typed `attr()` is unsupported, `--min`, `--max`, `--step` and `--control-value` on `<meter>` and `<input type="range">` are unset. Fall back with feature detection and progressive enhancement: CSS defaults render a default-scale rating immediately, and script then replaces them with the real attribute values. The CSS defaults keep the layout from shifting before script runs. Set the properties from the element's IDL properties only when the attribute is present, and keep them in sync with a `MutationObserver` if the attributes change:

```css
@supports not (width: attr(value type(<number>), 0)) {
  .rating {
    --min: 0;
    --max: 5;
    --step: 1;
    --control-value: var(--min);
  }

  /* A range input starts at the midpoint; a meter starts at its min */
  input[type="range"].rating {
    --control-value: calc(var(--min) + (var(--max) - var(--min)) / 2);
  }
}
```

```js
if (!CSS.supports('width', 'attr(value type(<number>), 0)')) {
  const properties = { min: '--min', max: '--max', step: '--step', value: '--control-value' };
  const sync = (el) => {
    for (const [name, property] of Object.entries(properties)) {
      if (el.hasAttribute(name)) el.style.setProperty(property, el[name]);
    }
  };
  const observer = new MutationObserver((records) => records.forEach((record) => sync(record.target)));
  for (const el of document.querySelectorAll('meter.rating, input[type="range"].rating')) {
    sync(el);
    observer.observe(el, { attributes: true, attributeFilter: Object.keys(properties) });
  }
}
```
