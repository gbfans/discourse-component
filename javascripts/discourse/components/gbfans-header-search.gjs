import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { registerDestructor } from "@ember/destroyable";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";

/** On `<html>` while the header box is open: it hides Discourse's icons, which
 *  sit above this row and would draw over the widened box (common.scss). */
const OPEN_CLASS = "gbfans-search-open";

// Each search box needs its own input id (the header draws one for
// desktop and one for the phone panel). A counter, not Ember's `guidFor`:
// `@ember/object/internals` is not in the forum's module loader, and
// importing it stopped the whole theme from loading.
let nextInputId = 0;

/**
 * The header search box: a white field with a red Search button, drawn as
 * the main site's header search (`features/search/components/header-search.tsx`).
 *
 * On the forum it searches the forum (Discourse's `/search?q=`), not
 * gbfans.com: forum posts are not in the site search yet (redesign plan
 * step 3). It is a plain GET form, so it works before any script runs, and
 * Discourse's full search page takes it from there. The site's suggestion
 * panel is left out for the same reason: its shortcuts and live results
 * are site content.
 *
 * Below 1200px the desktop box is narrow, so a focused one widens over the
 * controls to its right, with a close button, as on the site (common.scss).
 *
 * @param {"desktop"|"phone"} variant - Phone hides the button's word.
 * @param {boolean} [autofocus] - Focus the field when it appears (phone).
 */
export default class GbfansHeaderSearch extends Component {
  @tracked isOpen = false;

  inputId = `gbfans-header-search-${++nextInputId}`;
  input = null;
  /** Set while the close button hands the focus back, which must not reopen it. */
  isClosing = false;

  constructor() {
    super(...arguments);
    if (this.isPhone) {
      return;
    }
    const onPointerDown = (event) => {
      if (this.isOpen && !event.target.closest?.(".gbfans-search-bar")) {
        this.close();
      }
    };
    document.addEventListener("pointerdown", onPointerDown);
    registerDestructor(this, () => {
      document.removeEventListener("pointerdown", onPointerDown);
      document.documentElement.classList.remove(OPEN_CLASS);
    });
  }

  get isPhone() {
    return this.args.variant === "phone";
  }

  get placeholder() {
    return this.isPhone ? "Search the forum" : "Search topics, posts and members";
  }

  open() {
    this.isOpen = true;
    document.documentElement.classList.add(OPEN_CLASS);
  }

  close() {
    this.isOpen = false;
    document.documentElement.classList.remove(OPEN_CLASS);
  }

  @action
  onFocusIn(event) {
    if (!this.isPhone && !this.isClosing && event.target === this.input) {
      this.open();
    }
  }

  // Escape leaves the focus in the box, so typing or a click reopens it.
  @action
  onUse() {
    if (!this.isPhone && !this.isOpen) {
      this.open();
    }
  }

  @action
  onFocusOut(event) {
    // No relatedTarget is not a departure (Safari gives none on a click).
    if (event.relatedTarget && !event.currentTarget.contains(event.relatedTarget)) {
      this.close();
    }
  }

  @action
  onKeyDown(event) {
    if (event.key === "Escape" && this.isOpen) {
      event.stopPropagation();
      this.closeToInput();
    }
  }

  @action
  onCloseClick(event) {
    // From the keyboard the focus goes back to the box. From a tap it goes
    // nowhere, so a tablet's on-screen keyboard goes away.
    if (event.detail === 0) {
      this.closeToInput();
    } else {
      this.close();
    }
  }

  closeToInput() {
    this.isClosing = true;
    this.input?.focus();
    this.isClosing = false;
    this.close();
  }

  focusInput = (element) => {
    this.input = element;
    if (this.args.autofocus) {
      element.focus();
    }
  };

  <template>
    <div
      class="gbfans-search-bar{{if this.isOpen ' is-open'}}"
      {{on "focusin" this.onFocusIn}}
      {{on "focusout" this.onFocusOut}}
      {{on "keydown" this.onKeyDown}}
    >
      <form class="gbfans-search" role="search" action="/search" method="get">
        <label for={{this.inputId}} class="sr-only">Search the forum</label>
        <input
          id={{this.inputId}}
          name="q"
          type="search"
          autocomplete="off"
          placeholder={{this.placeholder}}
          class="gbfans-search__input"
          {{didInsert this.focusInput}}
          {{on "click" this.onUse}}
          {{on "input" this.onUse}}
        />
        <button type="submit" class="gbfans-search__button">
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-4-4" /></svg>
          <span class={{if this.isPhone "sr-only"}}>Search</span>
        </button>
      </form>
      {{#if this.isOpen}}
        <button
          type="button"
          class="gbfans-header__icon gbfans-search-bar__close"
          aria-label="Close search"
          {{on "click" this.onCloseClick}}
        >
          <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18" /></svg>
        </button>
      {{/if}}
    </div>
  </template>
}
