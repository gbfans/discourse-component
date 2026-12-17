import Component from "@glimmer/component";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";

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
 * @param {"desktop"|"phone"} variant - Phone hides the button's word.
 * @param {boolean} [autofocus] - Focus the field when it appears (phone).
 */
export default class GbfansHeaderSearch extends Component {
  inputId = `gbfans-header-search-${++nextInputId}`;

  get isPhone() {
    return this.args.variant === "phone";
  }

  get placeholder() {
    return this.isPhone ? "Search the forum" : "Search topics, posts and members";
  }

  focusInput = (element) => {
    if (this.args.autofocus) {
      element.focus();
    }
  };

  <template>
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
      />
      <button type="submit" class="gbfans-search__button">
        <svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7" /><path d="m20 20-4-4" /></svg>
        <span class={{if this.isPhone "sr-only"}}>Search</span>
      </button>
    </form>
  </template>
}
