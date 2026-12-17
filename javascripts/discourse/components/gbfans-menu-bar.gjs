import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { registerDestructor } from "@ember/destroyable";
import { service } from "@ember/service";
import { eq } from "truth-helpers";
import { gbfansMainSiteUrl, gbfansMenuTree } from "../lib/gbfans-urls";

/** At this width and up the message sits at the menu bar's right end. */
const MESSAGE_QUERY = "(min-width: 1200px)";

/**
 * The gray desktop menu bar (1024px and up), drawn as the main site's
 * `components/navigation/main-navigation.tsx`: each item with a submenu is
 * a link plus a separate ▾ button; submenus open on hover, on keyboard
 * focus and from the button, and Escape closes one and hands focus back.
 * Following a link closes its submenu until the pointer or the keyboard
 * comes back to that item. The Forum item is current, with the 4px red bar
 * along its bottom edge.
 *
 * At 1200px and up a message sits at the right, by audience, as on the
 * site: a visitor is asked to join, a member to support, a supporting
 * member is thanked (membership of a `supporting_group_ids` group), and an
 * admin gets an Admin button.
 */
export default class GbfansMenuBar extends Component {
  @service currentUser;

  /** The submenu opened by keyboard focus or the ▾ button. Hover is CSS. */
  @tracked openIndex = null;
  /**
   * The submenu that stays shut although the pointer is on its item: the bar
   * outlives a page change, so the pointer is still on the followed link when
   * the next page arrives.
   */
  @tracked dismissedIndex = null;
  @tracked showMessage = window.matchMedia(MESSAGE_QUERY).matches;

  constructor() {
    super(...arguments);
    const query = window.matchMedia(MESSAGE_QUERY);
    const onChange = (event) => (this.showMessage = event.matches);
    query.addEventListener("change", onChange);
    registerDestructor(this, () => query.removeEventListener("change", onChange));

    // A click outside the bar closes the open submenu.
    const onPointerDown = (event) => {
      if (this.openIndex !== null && !event.target.closest?.(".gbfans-menu-bar")) {
        this.openIndex = null;
      }
    };
    document.addEventListener("pointerdown", onPointerDown);
    registerDestructor(this, () =>
      document.removeEventListener("pointerdown", onPointerDown)
    );
  }

  get items() {
    return gbfansMenuTree().map((item, index) => ({ ...item, index }));
  }

  get supportingGroupIds() {
    return String(settings.supporting_group_ids || "")
      .split("|")
      .map((id) => parseInt(id, 10))
      .filter((id) => !Number.isNaN(id));
  }

  /** "visitor" | "member" | "supporter" | "admin" | null (nothing to say). */
  get audience() {
    const user = this.currentUser;
    if (!user) {
      return "visitor";
    }
    if (user.admin) {
      return "admin";
    }
    const ids = this.supportingGroupIds;
    if (ids.length === 0) {
      // Without the group setting a supporter cannot be told apart, so
      // say nothing rather than ask a supporter to support.
      return null;
    }
    const groups = user.groups || [];
    return groups.some((group) => ids.includes(group.id)) ? "supporter" : "member";
  }

  get joinUrl() {
    return gbfansMainSiteUrl(settings.menu_join_url || "/sign-up");
  }

  get supportingUrl() {
    return gbfansMainSiteUrl(
      settings.menu_supporting_url || "/fans/supporting?source=header"
    );
  }

  open(index) {
    this.openIndex = index;
    this.dismissedIndex = null;
  }

  @action
  dismiss(index) {
    this.openIndex = null;
    this.dismissedIndex = index;
  }

  @action
  toggle(index) {
    if (this.openIndex === index) {
      this.dismiss(index);
    } else {
      this.open(index);
    }
  }

  @action
  onItemKeyDown(index, event) {
    if (event.key === "Escape" && this.openIndex === index) {
      event.stopPropagation();
      // Focus first: its arrival at the button opens the submenu.
      event.currentTarget.querySelector(".gbfans-menu-bar__toggle")?.focus();
      this.dismiss(index);
    }
  }

  // Keyboard focus only. A clicked link keeps the focus, and would hold its
  // submenu open.
  @action
  onItemFocusIn(item, event) {
    if (item.children.length && event.target.matches(":focus-visible")) {
      this.open(item.index);
    }
  }

  @action
  onItemFocusOut(event) {
    if (event.relatedTarget && !event.currentTarget.contains(event.relatedTarget)) {
      this.openIndex = null;
    }
  }

  @action
  onItemMouseEnter() {
    this.dismissedIndex = null;
  }

  <template>
    <nav class="gbfans-menu-bar" aria-label="Primary" data-nosnippet>
      <ul class="gbfans-menu-bar__list">
        {{#each this.items as |item|}}
          {{! template-lint-disable no-invalid-interactive }}
          <li
            class="gbfans-menu-bar__item{{if item.isForum ' is-current'}}{{if (eq this.openIndex item.index) ' is-open'}}{{if (eq this.dismissedIndex item.index) ' is-dismissed'}}"
            {{on "mouseenter" this.onItemMouseEnter}}
            {{on "focusin" (fn this.onItemFocusIn item)}}
            {{on "focusout" this.onItemFocusOut}}
            {{on "keydown" (fn this.onItemKeyDown item.index)}}
          >
            <a
              href={{item.url}}
              class="gbfans-menu-bar__link{{if item.children.length ' has-toggle'}}"
              aria-current={{if item.isForum "page"}}
              target={{item.target}}
              rel={{item.rel}}
              {{on "click" (fn this.dismiss item.index)}}
            >{{item.text}}</a>
            {{#if item.children.length}}
              <button
                type="button"
                class="gbfans-menu-bar__toggle"
                aria-label="{{item.text}} menu"
                aria-expanded={{if (eq this.openIndex item.index) "true" "false"}}
                {{on "click" (fn this.toggle item.index)}}
              ><span aria-hidden="true">&#9662;</span></button>
              <ul class="gbfans-submenu">
                {{#each item.children as |child|}}
                  <li class="gbfans-submenu__item{{if child.children.length ' has-children'}}">
                    {{#if child.isHeading}}
                      <span class="gbfans-submenu__heading">
                        {{child.text}}
                        {{#if child.children.length}}<span class="gbfans-submenu__more" aria-hidden="true">&#9656;</span>{{/if}}
                      </span>
                    {{else}}
                      <a href={{child.url}} class="gbfans-submenu__link" target={{child.target}} rel={{child.rel}} {{on "click" (fn this.dismiss item.index)}}>{{child.text}}</a>
                    {{/if}}
                    {{#if child.children.length}}
                      <ul class="gbfans-submenu gbfans-submenu--nested">
                        {{#each child.children as |grandchild|}}
                          <li class="gbfans-submenu__item">
                            <a href={{grandchild.url}} class="gbfans-submenu__link" target={{grandchild.target}} rel={{grandchild.rel}} {{on "click" (fn this.dismiss item.index)}}>{{grandchild.text}}</a>
                          </li>
                        {{/each}}
                      </ul>
                    {{/if}}
                  </li>
                {{/each}}
              </ul>
            {{/if}}
          </li>
        {{/each}}
      </ul>

      {{#if this.showMessage}}
        <div class="gbfans-menu-bar__message">
          {{#if (eq this.audience "visitor")}}
            <a href={{this.joinUrl}} class="gbfans-menu-bar__message-link">Join us, it's absolutely free and only takes a minute!</a>
          {{else if (eq this.audience "member")}}
            <a href={{this.supportingUrl}} class="gbfans-menu-bar__message-link gbfans-menu-bar__message-link--strong">Become a supporting member!</a>
          {{else if (eq this.audience "supporter")}}
            <span class="gbfans-menu-bar__thanks">
              <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1-1.1a5.5 5.5 0 0 0-7.8 7.8l1 1.1L12 21l7.8-7.5 1-1.1a5.5 5.5 0 0 0 0-7.8z" /></svg>
              Thanks for being a supporting member
            </span>
          {{else if (eq this.audience "admin")}}
            <a href="/admin" class="gbfans-menu-bar__admin">
              <svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" /><path d="m9 12 2 2 4-4" /></svg>
              Admin
            </a>
          {{/if}}
        </div>
      {{/if}}
    </nav>
  </template>
}
