import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { eq } from "truth-helpers";
import { gbfansMenuTree } from "../lib/gbfans-urls";

/**
 * The black phone menu (below 1024px), drawn as the main site's phone
 * menu in `components/navigation/main-navigation.tsx`: one row per menu
 * item, a +/− button at the right of each item with a submenu, then a
 * Cart row and, for a visitor, Sign in.
 *
 * The site's Dark mode row is left out: the forum's colours follow the
 * Discourse colour scheme each member picks in their preferences.
 *
 * @param {boolean} open - Whether the menu is shown.
 * @param {string} cartUrl - The main site's cart page.
 * @param {Function} onNavigate - Closes the menu when a row is followed.
 */
export default class GbfansPhoneMenu extends Component {
  @service currentUser;

  @tracked expanded = null;

  get items() {
    return gbfansMenuTree().map((item, index) => ({ ...item, index }));
  }

  @action
  toggle(index) {
    this.expanded = this.expanded === index ? null : index;
  }

  <template>
    <div id="gbfans-phone-menu" class="gbfans-phone-menu" hidden={{if @open false true}}>
      <ul class="gbfans-phone-menu__list">
        {{#each this.items as |item|}}
          <li>
            <div class="gbfans-phone-menu__item">
              <a
                href={{item.url}}
                class="gbfans-phone-menu__row{{if item.isForum ' is-current'}}"
                aria-current={{if item.isForum "page"}}
                target={{item.target}}
                rel={{item.rel}}
                {{on "click" @onNavigate}}
              >{{item.text}}</a>
              {{#if item.children.length}}
                <button
                  type="button"
                  class="gbfans-phone-menu__toggle"
                  aria-label="{{item.text}} menu"
                  aria-expanded={{if (eq this.expanded item.index) "true" "false"}}
                  {{on "click" (fn this.toggle item.index)}}
                ><span aria-hidden="true">{{if (eq this.expanded item.index) "−" "+"}}</span></button>
              {{/if}}
            </div>
            {{#if (eq this.expanded item.index)}}
              <ul class="gbfans-phone-menu__sub">
                {{#each item.children as |child|}}
                  <li>
                    {{#if child.isHeading}}
                      <span class="gbfans-phone-menu__heading">{{child.text}}</span>
                    {{else}}
                      <a href={{child.url}} class="gbfans-phone-menu__sub-row" target={{child.target}} rel={{child.rel}} {{on "click" @onNavigate}}>{{child.text}}</a>
                    {{/if}}
                    {{#if child.children.length}}
                      <ul class="gbfans-phone-menu__sub gbfans-phone-menu__sub--deep">
                        {{#each child.children as |grandchild|}}
                          <li>
                            <a href={{grandchild.url}} class="gbfans-phone-menu__sub-row" target={{grandchild.target}} rel={{grandchild.rel}} {{on "click" @onNavigate}}>{{grandchild.text}}</a>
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
        <li>
          <a href={{@cartUrl}} class="gbfans-phone-menu__row" {{on "click" @onNavigate}}>Cart</a>
        </li>
        {{#unless this.currentUser}}
          <li>
            <a href="/login" class="gbfans-phone-menu__row" {{on "click" @onNavigate}}>Sign in</a>
          </li>
        {{/unless}}
      </ul>
    </div>
  </template>
}
