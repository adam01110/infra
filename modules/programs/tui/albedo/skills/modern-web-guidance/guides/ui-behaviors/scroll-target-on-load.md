# Set a scroll target for the initial render

The CSS property `scroll-initial-target` scrolls a specific descendant into the visible area of its scroll container as soon as the container renders, with no JavaScript. The older approaches, `Element.scrollIntoView()` or a URL fragment (`#item-id`), both have limitations and are tricky to get right.

## How to implement

1. Make sure the target is inside a scroll container, meaning an ancestor whose overflow allows scrolling, such as `overflow: auto`. Any ancestor works, including the root `<html>` element.
2. Apply `scroll-initial-target: nearest` to the descendant you want in view.

## Example: vertical media feed

The feed starts scrolled to a featured item instead of the top of the list.

```css
/* The item that should be visible on initial load. */
.item.target {
  scroll-initial-target: nearest;
}
```

## Usage notes

- Use it for "start in the middle" experiences, such as a calendar opening on the current day or a gallery opening on a specific image.
- It moves only the visual viewport, not keyboard focus. Give keyboard and screen reader users their own way to reach the target, as described in Accessibility below.
- The position is set instantly during layout, with no scroll animation. Don't use it when you want a smooth scroll on load.
- Set it on only one element per scroll container. If several elements have `scroll-initial-target: nearest`, the browser uses the first one in DOM tree order.
- Give media fixed dimensions (`aspect-ratio`, or `height` and `width`). The scroll position is computed during initial layout, and media that loads later would shift the target.
- A URL fragment (for example `example.com/#top`) and the container-level `scroll-start` property both take precedence over `scroll-initial-target`.

## Accessibility

Do not call `focus()` on page load when content such as a header or navigation comes before the scroll container, because moving focus there skips those landmarks. Instead, give keyboard and screen reader users a direct way to move to the target, choosing the pattern that matches the component:

- Composite widgets, such as a date strip that starts on today, a thumbnail `toolbar`, or a selectable `listbox` or `tablist`: add `focusgroup` with the matching behavior token (for example `focusgroup="listbox"` or `focusgroup="toolbar"`) and put `focusgroupstart` on the item that has `scroll-initial-target`. Tabbing into the widget then lands on that item, and arrow keys move between items, so no skip link is needed. If the active item can change from outside the widget, add `nomemory` and move `focusgroupstart` along with it.
- Content feeds and message streams, such as a live chat thread or media feed, whether embedded in a page or the main view: do not add `focusgroup` or a roving `tabindex` to static items without a composite widget role. Make the target focusable with `tabindex="-1"` (or target its heading or first control), and add either a skip link before the feed or a jump control next to the surrounding navigation that moves focus to it. Normal sequential `Tab` order stays intact.

If the target is not where users would expect to start, such as an older pinned message instead of the latest message in a chat thread, say why it is shown first in visible or accessible text, for example a "Pinned message" label rather than an unlabeled pin icon.

## Fallback strategy

Browser support for scroll-initial-target: Limited availability.
Supported by: Chrome 133 (Feb 2025) and Edge 133 (Feb 2025).
Unsupported in: Firefox and Safari.

In unsupported browsers, fall back to JavaScript. Run it on `DOMContentLoaded` so the element scrolls into view as soon as HTML parsing finishes, rather than waiting for images and other resources. A script at the end of `<body>` also works and needs no event listener.

```javascript
document.addEventListener("DOMContentLoaded", () => {
  if (!CSS.supports("scroll-initial-target", "nearest")) {
    const feedTarget = document.querySelector(".item.target");
    if (feedTarget) {
      // block: center centers the featured item in view.
      feedTarget.scrollIntoView({ behavior: "instant", block: "center" });
    }
  }
});
```

### focusgroup

Browser support for focusgroup: Limited availability.
Supported by: Chrome 150 (Jun 2026) and Edge 150 (Jul 2026).
Unsupported in: Firefox and Safari.

Load `@microsoft/focusgroup-polyfill` only when native support is missing:

```javascript
if (!Object.hasOwn(HTMLElement.prototype, "focusGroup")) {
  const { polyfill } = await import("@microsoft/focusgroup-polyfill");
  polyfill();
}
```

- Use the `focusgroup` and `focusgroupstart` attributes, not the `focusGroup` property; the polyfill does not add the property.
- The polyfill does not notice items that are hidden or shown later. Add `focusgroup="none"` to an item while it is hidden.
