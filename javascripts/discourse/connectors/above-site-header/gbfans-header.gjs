import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { registerDestructor } from "@ember/destroyable";
import { service } from "@ember/service";
import GbfansHeaderSearch from "../../components/gbfans-header-search";
import GbfansMenuBar from "../../components/gbfans-menu-bar";
import GbfansPhoneMenu from "../../components/gbfans-phone-menu";
import { gbfansMainSiteUrl, gbfansSiteUrl } from "../../lib/gbfans-urls";

/** Below this width the menu bar folds into the phone menu (the site's `lg`). */
const NARROW_QUERY = "(max-width: 1023.98px)";

/**
 * Injects dynamic image URLs as CSS custom properties.
 * Guarded by element ID to prevent duplicates.
 */
function injectDynamicStyles() {
  if (document.getElementById("gbfans-dynamic-urls")) {
    return;
  }
  const style = document.createElement("style");
  style.id = "gbfans-dynamic-urls";
  style.textContent = `
    :root {
      --gbfans-bg-tiled-url: url("${gbfansMainSiteUrl("GBFans-Background-Tiled2.png")}");
      --gbfans-footer-bg-url: url("${gbfansMainSiteUrl("gbfans-mini-pufts.png")}");
    }
  `;
  document.head.appendChild(style);
}

/**
 * Discourse's header-offset calculation writes `--header-offset` as an
 * INLINE style on <html> from its own (collapsed) `.d-header` height, and
 * reads it back with `style.getPropertyValue()`, bypassing the cascade, so
 * a stylesheet override never reaches it. Without this, jumping to a
 * permalinked post scrolls short and the sticky header covers the post.
 */
function totalChromeOffsetPx() {
  const raw = getComputedStyle(document.documentElement)
    .getPropertyValue("--gbfans-total-chrome")
    .trim();
  const px = parseInt(raw, 10);
  return Number.isNaN(px) ? 0 : px;
}

function applyHeaderOffset() {
  const desired = `${totalChromeOffsetPx()}px`;
  if (
    document.documentElement.style.getPropertyValue("--header-offset") !==
    desired
  ) {
    document.documentElement.style.setProperty("--header-offset", desired);
  }
}

/**
 * Keeps the inline `--header-offset` pinned to the real GBFans chrome
 * height: a MutationObserver re-asserts it whenever Discourse overwrites
 * it, and a resize listener recomputes it across the 1024px band change.
 *
 * @returns {Function} Cleanup.
 */
function watchHeaderOffset() {
  applyHeaderOffset();

  const observer = new MutationObserver(applyHeaderOffset);
  observer.observe(document.documentElement, {
    attributes: true,
    attributeFilter: ["style"],
  });
  window.addEventListener("resize", applyHeaderOffset);

  return () => {
    observer.disconnect();
    window.removeEventListener("resize", applyHeaderOffset);
  };
}

/**
 * Discourse's own header icons (chat, notifications and account, or Sign
 * Up / Log In for a visitor) are lifted into the right end of the GBFans
 * header row by `common.scss`. Their width depends on who is signed in and
 * on Discourse's state, so it is measured and written to
 * `--gbfans-native-icons-width`, which the row reserves on its right.
 *
 * @returns {Function} Cleanup.
 */
function watchNativeIconsWidth() {
  const root = document.documentElement;
  let resizeObserver = null;
  let watched = null;

  const measure = () => {
    const contents = document.querySelector(".d-header > .wrap > .contents");
    if (contents && contents !== watched) {
      resizeObserver?.disconnect();
      resizeObserver = new ResizeObserver(measure);
      resizeObserver.observe(contents);
      watched = contents;
    }
    const width = contents ? Math.ceil(contents.getBoundingClientRect().width) : 0;
    root.style.setProperty("--gbfans-native-icons-width", `${width}px`);
  };

  // The header renders after this connector; catch it when it appears.
  const mutationObserver = new MutationObserver(measure);
  mutationObserver.observe(document.body, { childList: true, subtree: true });
  measure();

  return () => {
    mutationObserver.disconnect();
    resizeObserver?.disconnect();
  };
}

/**
 * Header connector rendered in the above-site-header outlet: the sticky
 * header (2px red line, black row, 8px caution stripe), the gray menu bar
 * and, below 1024px, the black phone menu. Matches the main site's
 * `components/layout/site-header.tsx`.
 *
 * The row holds the logo, the forum search box, the cart link and, at its
 * right end, Discourse's own chat, notification and account controls. The
 * phone menu and the phone search share the space under the header, so
 * opening one closes the other.
 *
 * All logic lives here (no initializer) so nothing duplicates on route
 * transitions.
 */
export default class GbfansHeaderConnector extends Component {
  @service router;

  @tracked isNarrow = window.matchMedia(NARROW_QUERY).matches;
  @tracked phoneMenuOpen = false;
  @tracked phoneSearchOpen = false;

  constructor() {
    super(...arguments);
    injectDynamicStyles();
    registerDestructor(this, watchHeaderOffset());
    registerDestructor(this, watchNativeIconsWidth());

    // Desktop and phone layouts switch at the site's 1024px, which
    // Discourse's own mobile flag does not follow, so track it here.
    const query = window.matchMedia(NARROW_QUERY);
    // The html class lets the stylesheet hide Discourse's own chat icon
    // in the narrow row without a show/hide @media query.
    const root = document.documentElement;
    root.classList.toggle("gbfans-narrow", this.isNarrow);
    const onChange = (event) => {
      this.isNarrow = event.matches;
      root.classList.toggle("gbfans-narrow", event.matches);
      if (!event.matches) {
        this.closeAll();
      }
    };
    query.addEventListener("change", onChange);
    registerDestructor(this, () => query.removeEventListener("change", onChange));

    // A route change closes whatever is open.
    const onRoute = () => this.closeAll();
    this.router.on("routeDidChange", onRoute);
    registerDestructor(this, () => this.router.off("routeDidChange", onRoute));

    // Escape closes the phone menu or search and hands focus back.
    const onKeyDown = (event) => {
      if (event.key !== "Escape") {
        return;
      }
      if (this.phoneMenuOpen) {
        this.phoneMenuOpen = false;
        document.querySelector(".gbfans-header__menu-button")?.focus();
      } else if (this.phoneSearchOpen) {
        this.phoneSearchOpen = false;
        document.querySelector(".gbfans-header__search-button")?.focus();
      }
      this.syncScrollLock();
    };
    document.addEventListener("keydown", onKeyDown);
    registerDestructor(this, () => {
      document.removeEventListener("keydown", onKeyDown);
      document.documentElement.classList.remove(
        "gbfans-scroll-locked",
        "gbfans-narrow"
      );
    });
  }

  get siteUrl() {
    return gbfansSiteUrl();
  }

  get logoUrl() {
    return gbfansMainSiteUrl(settings.logo_url || "/gbfans-logo-wide.png");
  }

  get cartUrl() {
    return gbfansMainSiteUrl(settings.cart_url || "/shop/cart");
  }

  get brandName() {
    return settings.brand_name || "GBFans";
  }

  get menuLabel() {
    return this.phoneMenuOpen ? "Close menu" : "Open menu";
  }

  /** Locks the page under an open phone menu so a swipe scrolls the menu. */
  syncScrollLock() {
    document.documentElement.classList.toggle(
      "gbfans-scroll-locked",
      this.phoneMenuOpen
    );
  }

  @action
  closeAll() {
    this.phoneMenuOpen = false;
    this.phoneSearchOpen = false;
    this.syncScrollLock();
  }

  @action
  togglePhoneMenu() {
    this.phoneMenuOpen = !this.phoneMenuOpen;
    if (this.phoneMenuOpen) {
      this.phoneSearchOpen = false;
    }
    this.syncScrollLock();
  }

  @action
  togglePhoneSearch() {
    this.phoneSearchOpen = !this.phoneSearchOpen;
    if (this.phoneSearchOpen) {
      this.phoneMenuOpen = false;
    }
    this.syncScrollLock();
  }

  <template>
    <div class="gbfans-header" data-nosnippet>
      <div class="gbfans-header__row">
        {{#if this.isNarrow}}
          <button
            type="button"
            class="gbfans-header__icon gbfans-header__menu-button"
            aria-label={{this.menuLabel}}
            aria-expanded={{if this.phoneMenuOpen "true" "false"}}
            aria-controls="gbfans-phone-menu"
            {{on "click" this.togglePhoneMenu}}
          >
            {{#if this.phoneMenuOpen}}
              <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18" /></svg>
            {{else}}
              <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16" /></svg>
            {{/if}}
          </button>
        {{/if}}

        <a href={{this.siteUrl}} class="gbfans-header__logo-link" aria-label="{{this.brandName}}.com home">
          <img src={{this.logoUrl}} alt="{{this.brandName}}.com" width="800" height="115" class="gbfans-header__logo" />
        </a>

        {{#if this.isNarrow}}
          <button
            type="button"
            class="gbfans-header__icon gbfans-header__search-button"
            aria-label={{if this.phoneSearchOpen "Close search" "Search the forum"}}
            aria-expanded={{if this.phoneSearchOpen "true" "false"}}
            aria-controls="gbfans-phone-search"
            {{on "click" this.togglePhoneSearch}}
          >
            {{#if this.phoneSearchOpen}}
              <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18" /></svg>
            {{else}}
              <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-4-4" /></svg>
            {{/if}}
          </button>
          {{#if this.phoneSearchOpen}}
            <div id="gbfans-phone-search" class="gbfans-header__phone-search">
              <GbfansHeaderSearch @variant="phone" @autofocus={{true}} />
            </div>
          {{/if}}
        {{else}}
          <div class="gbfans-header__search">
            <GbfansHeaderSearch @variant="desktop" />
          </div>
          <a href={{this.cartUrl}} class="gbfans-header__icon gbfans-header__cart" aria-label="Cart">
            <svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="9" cy="20" r="1.5" /><circle cx="18" cy="20" r="1.5" /><path d="M2 3h3l2.7 12.2a1 1 0 0 0 1 .8h9.6a1 1 0 0 0 1-.8L21 7H6" /></svg>
          </a>
        {{/if}}

        {{! Discourse's own controls are lifted over this space (common.scss). }}
        <div class="gbfans-header__native-slot" aria-hidden="true"></div>
      </div>
      <div class="gbfans-caution-stripe" aria-hidden="true"></div>
    </div>

    {{#if this.isNarrow}}
      <GbfansPhoneMenu
        @open={{this.phoneMenuOpen}}
        @cartUrl={{this.cartUrl}}
        @onNavigate={{this.closeAll}}
      />
    {{else}}
      <GbfansMenuBar />
    {{/if}}
  </template>
}
