# GBFans Discourse Theme Component

A branded header and footer for the GBFans Discourse forum, matching the design of [gbfans.com](https://gbfans.com).

## Features

- The site's header: red top line, black row with logo, forum search and
  Discourse's own notifications and account menu, and the caution stripe
- The gray menu bar with dropdowns from 768px, with the site's visitor /
  member / supporter / admin message from 1200px
- A search box that widens while in use below 1200px, with a close button
- A full-width phone menu and phone search below 768px
- The site's footer: logo, blurb, social names, site search, support links,
  legal links and copyright
- All content configurable via Discourse admin settings
- Sidebar forced visible on desktop with proper sticky offset

## Installation

### Via GitHub URL
1. Go to Discourse Admin → Customize → Themes
2. Click "Install" → "From a git repository"
3. Enter the repository URL
4. Add the component to your active theme

### Via ZIP Upload
1. Download or build a ZIP of this repository
2. Go to Discourse Admin → Customize → Themes
3. Click "Install" → "From your device"
4. Upload the ZIP file
5. Add the component to your active theme

## Configuration

All settings are editable in Discourse Admin → Customize → Themes → GBFans Theme → Settings.

| Setting | Type | Description |
|---------|------|-------------|
| `gbfans_site_url` | string | Base URL of the main site (no trailing slash) |
| `brand_name` | string | Brand name for headings and alt text |
| `logo_url` | string | Header logo path (appended to site URL) |
| `footer_logo_url` | string | Footer logo path (appended to site URL) |
| `nav_links` | objects | Menu links with dropdown hierarchy (same menu as the site) |
| `menu_join_url` | string | Visitor "Join" link in the menu bar message |
| `menu_supporting_url` | string | Member "Become a supporting member!" link |
| `supporting_group_ids` | list | Forum group IDs counted as supporting members |
| `social_links` | objects | Social links, listed by name in the footer |
| `svg_icons` | list | FA icon classes to include in the icon sprite |
| `footer_description` | string | Community blurb in the footer |
| `footer_join_url` | string | "Join us!" link URL (relative to site URL) |
| `footer_support_links` | objects | Footer support links (Contact support, Order status, ...) |
| `footer_legal_links` | objects | Copyright-band links (About, Shipping, Returns, ...) |

### Navigation Links

Navigation uses a flat list with a `parent` field to build dropdown hierarchy:
- **Top-level items:** `parent` is empty
- **Dropdown children:** `parent` matches a top-level item's `text`
- **Group headers:** items with a `parent` and `url` set to `#`

### Social Links

Each social link has a `name`, `url`, and `icon` (Font Awesome name like `fab-instagram`). New icons must also be added to the `svg_icons` setting.

## Dark Mode

The component derives its colors from the active Discourse color palette instead of hardcoding a parallel dark set. `--gbfans-*` tokens read from `--primary`/`--secondary`/`--tertiary`/`--quaternary`/`--header_background`/`--header_primary` and their auto-generated shades (`-low`/`-low-mid`/`-medium`/`-high`), so whichever palette a user selects in Preferences → Interface flows through automatically.

To enable dark mode:

1. In Discourse Admin → Customize → Colors, configure (or confirm) the "GBFans Dark" palette. Set `primary`, `secondary`, `tertiary`, `header_background`, and `header_primary` to match the dark values in `apps/site/app/globals.css`'s `[data-theme="dark"]` block on the Next.js site.
2. Set the palette's `quaternary` slot to `#050505` in the dark palette and `#353535` in the light/default palette — this drives `--gbfans-page-bg` (the tiled backdrop behind the panel), which has no dedicated Discourse palette role. (`quaternary` is confirmed to exist as a real root CSS custom property; not every admin-editable color field does — see the note on `--gbfans-nav-bg` below.)
3. In Admin → Customize → Themes, make sure the theme's color scheme is set to user-selectable and the dark scheme is assigned, so users can pick it from Preferences → Interface.

`--gbfans-nav-bg` (the desktop nav bar) needs no admin configuration — it's computed as `color-mix(in srgb, var(--secondary) 92%, black 8%)`. Next.js's nav bar is always a shade darker than the surface behind it in both themes, which Discourse's auto-derived `-low`/`-high` shades can't express (they only ever interpolate between `primary` and `secondary`, so they can't go darker than `secondary` itself in dark mode). Earlier attempts assumed the color picker's "selected" and "hover" fields were also exposed as `--selected` / `--hover` CSS custom properties like `quaternary` is — they are not, at least not on Discourse's current color-scheme implementation; they read back empty. If you ever see a `--gbfans-*` token rendering as `unset`/inherited instead of a color, check the browser console for whether the palette var it depends on actually resolves (`getComputedStyle(document.documentElement).getPropertyValue('--the-var')`) before assuming it's a config problem.

Brand-locked colors (the Ghostbusters red accent, the footer) don't flip between themes on the Next.js site either, so they stay literal `--gbfans-*` values rather than palette-derived ones. See the token comments in `common/common.scss` for the full mapping.

## Architecture

- **Framework:** Discourse theme component (Glimmer/GJS)
- **Outlets:** `above-site-header` (header), `below-footer` (footer)
- **Responsive:** 768px switch tracked in JS for show/hide, CSS `@media` for sizing
- **Styling:** SCSS with `--gbfans-*` CSS custom properties
- **Icons:** Discourse `d-icon` helper (not inline SVGs)

See `AGENTS.md` for detailed architecture documentation.

## Development

1. Make changes to the component files
2. Build a ZIP: `zip -r gbfans-theme.zip about.json settings.yml common/ mobile/ javascripts/`
3. Upload in Discourse Admin → Customize → Themes → Install
4. Test on both desktop and mobile devices

## License

Copyright GBFans LLC. All rights reserved.
