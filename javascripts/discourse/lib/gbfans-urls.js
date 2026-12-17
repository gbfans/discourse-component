/**
 * Main-site addresses shared by the header, menu and footer.
 *
 * The forum's chrome links to gbfans.com for everything except the forum
 * itself, so every path in the settings is resolved against
 * `settings.gbfans_site_url` here, in one place.
 */

const DEFAULT_GBFANS_SITE_URL = "https://www.gbfans.com";

/**
 * The main site's origin, without a trailing slash.
 *
 * @returns {string} e.g. "https://www.gbfans.com".
 */
export function gbfansSiteUrl() {
  const rawUrl = settings.gbfans_site_url || DEFAULT_GBFANS_SITE_URL;
  return String(rawUrl).trim().replace(/\/+$/, "") || DEFAULT_GBFANS_SITE_URL;
}

/**
 * Resolves a main-site path; absolute URLs pass through.
 *
 * @param {string} path - A path such as "/shop" or an absolute URL.
 * @returns {string} The absolute URL on the main site.
 */
export function gbfansMainSiteUrl(path) {
  if (!path) {
    return gbfansSiteUrl();
  }
  if (/^https?:\/\//.test(path)) {
    return path;
  }
  return `${gbfansSiteUrl()}${path.startsWith("/") ? path : `/${path}`}`;
}

/**
 * Builds the menu tree from the flat `nav_links` setting.
 *
 * Each row names its parent by text, so any depth works (a "#" row is a
 * group heading whose own children name it). The row whose url is "/" is
 * the forum: it is marked current and its children stay on the forum.
 *
 * @returns {Array<object>} Top-level items, each with `children`.
 */
export function gbfansMenuTree() {
  const links = settings.nav_links || [];

  const build = (parentText, onForum, depth) =>
    links
      .filter((link) => (link.parent || "") === parentText)
      .map((link) => {
        const isForum = depth === 0 && link.url === "/";
        const isHeading = !link.url || link.url === "#";
        const forumLocal = onForum || isForum;
        let url = null;
        if (!isHeading) {
          url =
            forumLocal && link.url.startsWith("/")
              ? link.url
              : gbfansMainSiteUrl(link.url);
        }
        return {
          text: link.text,
          url,
          isForum,
          isHeading,
          target: link.target || "_self",
          rel: link.target === "_blank" ? "noreferrer" : "",
          // Depth guard: a row naming its own ancestor would loop.
          children: depth < 3 ? build(link.text, forumLocal, depth + 1) : [],
        };
      });

  return build("", false, 0);
}
