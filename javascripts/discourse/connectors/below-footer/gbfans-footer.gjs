import Component from "@glimmer/component";
import { gbfansMainSiteUrl } from "../../lib/gbfans-urls";

/**
 * Footer connector rendered in the below-footer outlet, drawn as the main
 * site's `components/layout/site-footer.tsx`: an 8px caution stripe, the
 * branding band (square logo, blurb with "Join us!", social links by name,
 * a gbfans.com search box, support links) with the Mini-Pufts hanging off
 * its right edge, and the copyright band with the legal links.
 *
 * The site's Cookie settings link is left out: the forum sets no consent
 * cookie of its own. Every other link goes to the main site.
 *
 * All logic lives here (no initializer) so nothing duplicates on route
 * transitions.
 */
export default class GbfansFooterConnector extends Component {
  get footerLogoUrl() {
    return gbfansMainSiteUrl(settings.footer_logo_url || "/gbfans-logo-square.png");
  }

  get brandName() {
    return settings.brand_name || "GBFans";
  }

  get description() {
    return settings.footer_description || "";
  }

  get joinUrl() {
    return gbfansMainSiteUrl(settings.footer_join_url || "/sign-up/");
  }

  get socialLinks() {
    return settings.social_links || [];
  }

  /** Support links (Contact support, Order status, ...) on the main site. */
  get supportLinks() {
    return (settings.footer_support_links || []).map((link) => ({
      text: link.text,
      url: gbfansMainSiteUrl(link.url),
    }));
  }

  /** Legal links (About, Shipping, ..., DMCA) on the main site. */
  get legalLinks() {
    return (settings.footer_legal_links || []).map((link) => ({
      text: link.text,
      url: gbfansMainSiteUrl(link.url),
    }));
  }

  get searchUrl() {
    return gbfansMainSiteUrl("/search");
  }

  get copyright() {
    return `\u00a9 2000 to ${new Date().getFullYear()} ${this.brandName} LLC. All rights reserved.`;
  }

  <template>
    <footer class="gbfans-footer" role="contentinfo">
      <div class="gbfans-caution-stripe" aria-hidden="true"></div>
      <div class="gbfans-footer__branding">
        <div class="gbfans-footer__branding-inner">
          <img src={{this.footerLogoUrl}} alt="{{this.brandName}}.com" width="320" height="249" class="gbfans-footer__logo" />
          <div class="gbfans-footer__about">
            <p class="gbfans-footer__blurb">
              {{this.description}}
              <a href={{this.joinUrl}} class="gbfans-footer__join">Join us!</a>
            </p>
            <ul class="gbfans-footer__social" aria-label="Social links">
              {{#each this.socialLinks as |link|}}
                <li><a href={{link.url}} target="_blank" rel="noopener noreferrer" class="gbfans-footer__link">{{link.name}}</a></li>
              {{/each}}
            </ul>
          </div>
          <div class="gbfans-footer__tools">
            <form class="gbfans-footer__search" role="search" action={{this.searchUrl}} method="get">
              <label for="gbfans-footer-search" class="sr-only">Search {{this.brandName}}.com</label>
              <input id="gbfans-footer-search" name="q" type="search" placeholder="Search something" class="gbfans-footer__search-input" />
              <button type="submit" class="gbfans-footer__search-button">
                <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-4-4" /></svg>
                <span class="gbfans-footer__search-word">Search</span>
              </button>
            </form>
            <div class="gbfans-footer__support">
              {{#each this.supportLinks as |link|}}
                <a href={{link.url}} class="gbfans-footer__link">{{link.text}}</a>
              {{/each}}
            </div>
          </div>
        </div>
        <div class="gbfans-footer__pufts" aria-hidden="true"></div>
      </div>
      <div class="gbfans-footer__copyright" data-nosnippet>
        <div class="gbfans-footer__copyright-inner">
          <nav class="gbfans-footer__legal" aria-label="Legal links">
            {{#each this.legalLinks as |link|}}
              <a href={{link.url}} class="gbfans-footer__link">{{link.text}}</a>
            {{/each}}
            <a href="#" class="gbfans-footer__link">Back to top</a>
          </nav>
          <p class="gbfans-footer__notice">
            {{this.copyright}}
            Created by AJ Quick. &ldquo;GBFans.com&rdquo; is a registered trademark of {{this.brandName}} LLC.
            &ldquo;Ghostbusters&rdquo; and &ldquo;Ghost-Design&rdquo; are registered trademarks of Columbia Pictures Industries Inc.
          </p>
        </div>
      </div>
    </footer>
  </template>
}
