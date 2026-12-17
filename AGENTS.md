# AGENTS.md — GBFans Discourse Component

## CRITICAL: Design Parity

This component replicates the GBFans Next.js site (gbfans.com) design. **Do NOT invent new visual elements.** Every spacing value, color, border, and layout choice must match the Next.js site. If it doesn't exist on gbfans.com, it doesn't belong here. Design changes to one must be reflected in the other — they stay in tandem.

## Architecture Overview

This is a **Discourse theme component** (not a plugin). It provides a branded header and footer for the GBFans Discourse forum, pixel-perfect matching the design of the main Next.js site at gbfans.com.

Theme components are installed via ZIP upload or GitHub URL in Discourse Admin → Customize → Themes → Install.

## File Structure

```
├── about.json                         # Component metadata (component: true)
├── settings.yml                       # Admin-configurable settings
├── common/
│   └── common.scss                    # The ONLY stylesheet: tokens, header, menu bar,
│                                      # phone menu, footer, Discourse overrides
├── mobile/
│   └── mobile.scss                    # Intentionally empty (viewport_based_mobile_mode)
└── javascripts/discourse/
    ├── lib/
    │   └── gbfans-urls.js             # Site URL helpers + nav_links tree builder
    ├── connectors/
    │   ├── above-site-header/
    │   │   └── gbfans-header.gjs      # Header row, caution stripe, menu bar or phone
    │   │                              # menu, style injection, native-icon measuring
    │   ├── below-footer/
    │   │   └── gbfans-footer.gjs      # Footer (branding, search, links, copyright)
    │   └── conditional-loading-spinner/
    │       └── cyclotron-spinner.gjs  # Loading spinner
    └── components/
        ├── gbfans-header-search.gjs   # Forum search box (desktop row + phone overlay)
        ├── gbfans-menu-bar.gjs        # Tablets and up: gray menu bar with dropdowns
        └── gbfans-phone-menu.gjs      # Phones: full-width phone menu
```

The chrome is the site's redesigned header and footer (`site-header.tsx`,
`main-navigation.tsx`, `site-footer.tsx` in the Next.js repo). There is no
top bar: the site removed it, so the forum did too.

## How Settings Work

All configurable values are defined in `settings.yml`. Access them in `.gjs` components via the global `settings` object:

```javascript
const url = settings.gbfans_site_url;
```

**Important:** Do NOT use `@service siteSettings` — that's for Discourse plugins, not theme components.

### Navigation Links (`nav_links`)

Uses `type: objects` with a flat structure and a `parent` field for hierarchy. Discourse doesn't support nested objects, so the component builds a tree in JavaScript:

```javascript
const topLevel = links.filter(l => !l.parent);
topLevel.map(item => ({
  ...item,
  children: links.filter(l => l.parent === item.text),
}));
```

Items with `url: "#"` are rendered as group headers (non-clickable, like "Primary Universe"). A heading's own items name the heading as their `parent`, so the tree is up to three levels deep (Movies > Primary Universe > films), as on the site.

The top-level item whose `url` is `/` is the forum itself: it and its children ("Latest topics", "Categories", "Chat") are forum-local paths and the item is marked current on every forum page. Every other relative URL is resolved against `gbfans_site_url`. `gbfansMenuTree()` in `lib/gbfans-urls.js` builds the tree.

### Social Links (`social_links`)

The footer lists them by name as text links, as the site does. The `icon` field is kept for compatibility but is not drawn.

## Connector Outlets

Components are rendered into Discourse via **connector directories** (not `api.renderInOutlet()`,
which causes duplication on route transitions). Discourse auto-discovers connectors by directory name:

| Outlet | Connector | Purpose |
|--------|-----------|--------|
| `above-site-header` | `connectors/above-site-header/gbfans-header.gjs` | Header, menu bar / phone menu, style injection |
| `below-footer` | `connectors/below-footer/gbfans-footer.gjs` | Footer |
| `conditional-loading-spinner` | `connectors/conditional-loading-spinner/cyclotron-spinner.gjs` | Spinner |

There is **no initializer**. All logic lives in the connector files. Dynamic CSS custom
properties (image URLs) are injected from the header connector's constructor with an
ID-based dedup guard. This matches the `discourse-header-submenus` architecture exactly.

## Responsive Behavior

The layout switches where the site's does (below 768px, or below 1024px on a
screen under 500px tall, which is a phone held sideways), not at Discourse's
mobile flag. The header connector tracks `NARROW_QUERY` with `matchMedia` and renders
either the desktop row and menu bar or the phone row and phone menu, so the
two never both exist in the DOM. It also sets `html.gbfans-narrow` for the one
native element the stylesheet has to hide (Discourse's chat icon, which the
narrow row has no room for; chat stays in the Forum submenu).

Use JS (`isNarrow`, `this.site.mobileView`) for show/hide, not CSS media
queries. `@media` is fine for sizing (logo width, row height, padding).

## CSS Conventions

- All custom properties use `--gbfans-*` prefix
- Class names use BEM-style: `.gbfans-component__element--modifier`
- Design tokens in `:root` match the Next.js site's `globals.css`
- Heights match the site's `--header-height` / `--sticky-chrome-height`:
  `--gbfans-chrome-height` is the sticky header (84px with the menu bar: 2px red
  line + 74px row + 8px caution stripe; 70px below), `--gbfans-total-chrome`
  adds the 48px menu bar (132px; 70px below, where there is no menu bar).
  `--header-offset` follows `--gbfans-total-chrome`.

## Discourse Header Integration (Issue 3)

Discourse's native header icons (chat, notifications, account menu, or the
visitor's Log In / Sign Up) are lifted into the right end of the GBFans header
row with CSS:

- `.d-header-wrap` is `position: fixed` at `top: 2px`, as tall as the row, and
  right-aligned to the 1440px page (`right: max(0px, (100% - 1440px) / 2)`)
- `.d-header` is transparent; `pointer-events: none` on the wrapper, `auto` on
  the icons, buttons and panels
- The header connector measures the icons' width (ResizeObserver) into
  `--gbfans-native-icons-width`, and the row reserves that much padding so the
  search box never runs under them
- The native search icon is hidden: the row's own search box searches the
  forum (`/search?q=`). The site title is hidden: the logo replaces it
- Below 1200px a search box in use widens over the native icons. They sit
  above this row, so `html.gbfans-search-open` hides them meanwhile
- Log In / Sign Up are styled as the site's "Sign in" text and red "Join free"

Do NOT try to recreate Discourse's auth, search, or notifications. Use CSS to reposition the native widgets.

## What the forum cannot match

- **Cart.** The site's cart icon and Cart row are left out on purpose: the
  forum has no shop.
- **Supporter message.** The forum has no membership data, only groups. Set
  `supporting_group_ids` to the supporter groups; while it is empty the
  menu-bar message is hidden for signed-in members.
- **Theme toggle and Cookie settings.** Discourse owns color scheme choice
  (Preferences > Interface) and has no cookie banner from the site.

## Sidebar Behavior (Issue 4)

The sidebar is forced visible on desktop via `body:not(.mobile-view) .sidebar-wrapper { display: block !important; }`. The toggle button is hidden since the sidebar is always shown.

On mobile, the sidebar toggle is visible and Discourse's native hamburger behavior works normally.

## Testing

1. Build a ZIP: `zip -r gbfans-theme.zip about.json settings.yml common/ mobile/ javascripts/`
2. Upload in Discourse Admin → Customize → Themes → Install → From file
3. Add the component to your active theme
4. Test in a desktop browser at 1440px, 1024px and 768px, at 390px, AND on an actual phone
5. Change settings in Admin → Customize → Themes → GBFans Theme → Settings

## Common Pitfalls

- **Don't use `@service siteSettings`** — use the global `settings` object
- **Don't use CSS media queries for showing/hiding sections** — use `isNarrow` / `this.site.mobileView`
- **Don't use `api.renderInOutlet()`** — use connector directories instead (prevents duplication on route transitions)
- **Don't use `iconNode()`** — use `icon()` helper imported from `discourse/helpers/d-icon`
- **`mobile/mobile.scss` stays empty** — every style is in `common/common.scss`
- **New FA icons must be in the `svg_icons` setting** — otherwise they won't appear in Discourse's icon sprite
