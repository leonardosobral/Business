const test = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const vm = require('node:vm');
const controller = readFileSync(resolve(__dirname, '../../assets/js/business-theme.js'), 'utf8');

// Minimal DOM surface for the real controller. No browser, network or persisted state.
class Events {
    handlers = new Map();
    capture = new Set();
    addEventListener(name, handler, options) {
        if (options === true || options?.capture) this.capture.add(name);
        if (!this.handlers.has(name)) this.handlers.set(name, []);
        this.handlers.get(name).push(handler);
    }
    dispatchEvent(event) {
        for (const handler of this.handlers.get(event.type) || []) handler(event);
    }
    fire(type, target = this, key) {
        const event = {type, target, key, preventDefault() { this.prevented = true; },
            stopPropagation() { this.stopped = true; }};
        this.dispatchEvent(event);
        return event;
    }
}

class Element extends Events {
    constructor(tag, attrs = {}) {
        super();
        this.tag = tag;
        this.attributes = attrs;
        this.children = [];
        this.dataset = {};
        this.className = '';
        this.classList = {
            contains: name => this.className.split(' ').includes(name),
            add: name => { this.className += ' ' + name; }
        };
    }
    hasAttribute(key) { return Object.hasOwn(this.attributes, key); }
    setAttribute(key, value) { this.attributes[key] = String(value); }
    getAttribute(key) { return this.attributes[key]; }
    append(child) { child.parent = this; this.children.push(child); }
    prepend(child) { child.parent = this; this.children.unshift(child); }
    insertBefore(child, next) {
        if (!next) return this.append(child);
        child.parent = this;
        this.children.splice(this.children.indexOf(next), 0, child);
    }
    after(child) { this.parent.insertBefore(child, this.parent.children[this.parent.children.indexOf(this)+1]); }
    remove() { this.parent.children = this.parent.children.filter(el => el !== this); }
    focus() { this.focused = true; }
    matches(selector) {
        return selector.split(',').some(part => {
            const s = part.trim();
            if (s === '[data-business-mode]') return 'businessMode' in this.dataset;
            if (s === 'dialog[open]') return this.tag === 'dialog' && this.hasAttribute('open');
            if (s === '[role="dialog"][aria-modal="true"]') return this.attributes.role === 'dialog' && this.attributes['aria-modal'] === 'true';
            if (s.startsWith('.')) return this.classList.contains(s.slice(1));
            const attr = s.match(/^([a-z]*)\[([\w-]+)(?:="([^"]+)")?\]$/);
            if (attr) return (!attr[1] || attr[1] === this.tag) && this.hasAttribute(attr[2])
                && (attr[3] === undefined || this.attributes[attr[2]] === attr[3]);
            return s === this.tag;
        });
    }
    closest(selector) { return this.matches(selector) ? this : this.parent?.closest(selector); }
    querySelectorAll(selector) {
        return this.children.flatMap(el => [...(el.matches(selector) ? [el] : []), ...el.querySelectorAll(selector)]);
    }
    querySelector(selector) {
        if (selector.startsWith(':scope > ')) {
            for (const item of selector.split(',')) {
                const path = item.trim().split(' > ').slice(1);
                const found = path.reduce((parent, tag) => parent?.children.find(child => child.matches(tag)), this);
                if (found) return found;
            }
            return null;
        }
        return this.querySelectorAll(selector)[0] || null;
    }
}

function profile(cookie = '') {
    return {cookie, writes: [], channels: []};
}
function openPage(shared = profile(), {blocked = '', broadcast = true, loading = false, withProfile = true} = {}) {
    const doc = new Element('document');
    const root = doc.documentElement = new Element('html');
    doc.append(root);
    const meta = new Element('meta', {name: 'theme-color'});
    root.append(meta);
    const menu = new Element('li');
    menu.className = 'business-theme-profile';
    const group = new Element('span', {'data-business-theme-slot': ''});
    menu.append(group);
    // Even old markup from a cached page must not enable a second switch.
    const stray = new Element('span', {'data-business-theme-slot': ''});
    root.append(stray);
    if (withProfile) root.append(menu);
    doc.readyState = loading ? 'loading' : 'complete';
    doc.createElement = tag => new Element(tag);
    Object.defineProperty(doc, 'cookie', {
        get() {
            if (blocked === 'throw') throw new Error('Cookie access denied');
            return shared.cookie;
        },
        set(value) {
            if (blocked === 'throw') throw new Error('Cookie access denied');
            if (blocked === 'ignore') return;
            shared.writes.push(value);
            shared.cookie = value.split(';')[0];
        }
    });
    const events = [];
    doc.addEventListener('business:themechange', e => events.push([e.detail.previous, e.detail.theme]));
    const env = new Events();
    env.window = env;
    env.document = doc;
    env.CustomEvent = class { constructor(type, detail) { this.type = type; Object.assign(this, detail); } };
    env.setTimeout = () => {};
    Object.defineProperty(env, 'localStorage', {get() { throw new Error('Storage is blocked'); }});
    if (broadcast) env.BroadcastChannel = class {
        constructor(name) { this.name = name; shared.channels.push(this); }
        postMessage(data) {
            for (const peer of shared.channels) if (this !== peer && this.name === peer.name) peer.onmessage({data});
        }
    };
    const load = () => vm.runInNewContext(controller, env);
    load();
    return {group, stray, doc, root, meta, events, env, load};
}
function checkSelection(page, mode) {
    assert.equal(page.root.dataset.mdbTheme, mode);
    assert.equal(page.stray.children.length, 0);
    assert.equal(page.doc.querySelectorAll('.business-theme-switch').length, 1);
    const slot = page.group;
    assert.equal(slot.getAttribute('role'), 'radiogroup');
    assert.equal(slot.children.length, 2);
    const checked = slot.children.filter(el => el.getAttribute('aria-checked') === 'true');
    assert.equal(checked.length, 1);
    assert.equal(checked[0].dataset.businessMode, mode);
    for (const button of slot.children) {
        assert.equal(button.type, 'button');
        assert.equal(button.tag, 'button');
        assert.equal(button.name, undefined);
        assert.equal(button.hasAttribute('name'), false);
        assert.equal(button.getAttribute('role'), 'radio');
        assert.match(button.getAttribute('aria-label'), /claro|escuro/i);
        assert.equal(button.tabIndex, button === checked[0] ? 0 : -1);
    }
}

test('light default, invalid cookies and first paint never write a preference', () => {
    for (const cookie of ['', 'rr_business_theme=DARK', 'rr_business_theme=darkx', 'other_rr_business_theme=dark',
        'theme=dark; rr_business_theme=light', 'rr_business_theme=<script>']) {
        const shared = profile(cookie);
        const page = openPage(shared);
        checkSelection(page, 'light');
        assert.equal(shared.writes.length, 0);
        assert.deepEqual(page.events, []);
    }
});

test('saved dark applies before DOM ready, mounting twice is safe and has no side effects', () => {
    const shared = profile('a=1; rr_business_theme=dark; b=2');
    const page = openPage(shared, {loading:true});
    assert.equal(page.root.dataset.mdbTheme, 'dark');
    assert.equal(page.group.children.length, 0);
    page.load();
    page.doc.fire('DOMContentLoaded');
    checkSelection(page, 'dark');
    assert.equal(shared.channels.length, 1);
    assert.equal(shared.writes.length, 0);
    assert.deepEqual(page.events, []);
});

test('a profile choice synchronizes appearance across tabs without echo', () => {
    const shared = profile('rr_business_theme=dark');
    const first = openPage(shared), second = openPage(shared);
    const group = first.group;
    const icon = new Element('svg');
    group.children[0].append(icon);
    assert.equal(group.fire('click', icon).stopped, true);
    for (const page of [first, second]) {
        checkSelection(page, 'light');
        assert.equal(page.meta.content, '#f5f5f5');
        assert.deepEqual(page.events, [['dark','light']]);
    }
    assert.equal(shared.writes.length, 1);
    const [cookie, ...attributes] = shared.writes[0].split('; ');
    assert.equal(cookie, 'rr_business_theme=light');
    assert.deepEqual(attributes.sort(), ['Max-Age=31536000','Path=/','SameSite=Lax','Secure']);
    second.group.fire('click', second.group.children[1]);
    checkSelection(first, 'dark');
    assert.equal(first.meta.content, '#101010');
    assert.equal(shared.writes.length, 2);
    assert.deepEqual(first.events, [['dark','light'],['light','dark']]);
});

test('radio navigation moves focus, Tab and Escape remain available to the menu', () => {
    const page = openPage(profile('rr_business_theme=dark'));
    const group = page.group;
    // MDB consumes up/down in document capture. The switch must run before it.
    assert.ok(page.env.capture.has('keydown'));
    const outside = page.env.fire('keydown', new Element('input'), 'ArrowDown');
    assert.ok(!outside.prevented && !outside.stopped);
    for (const [key, mode] of [['ArrowRight','light'],['ArrowLeft','dark'],['ArrowUp','light'],
        ['ArrowDown','dark'],['Home','light'],['End','dark']]) {
        group.children.forEach(el => { el.focused = false; });
        const event = page.env.fire('keydown', group.querySelector('[aria-checked="true"]'), key);
        assert.ok(event.prevented && event.stopped);
        checkSelection(page, mode);
        assert.equal(group.children.find(el => el.focused).dataset.businessMode, mode);
    }
    for (const key of ['Tab','Escape']) {
        const event = page.env.fire('keydown', group.children[1], key);
        assert.ok(!event.prevented && !event.stopped);
    }
    assert.equal(page.events.length, 6);
});

test('visibility and page restoration read the cookie even without BroadcastChannel', () => {
    const shared = profile();
    const page = openPage(shared, {broadcast:false});
    shared.cookie = 'rr_business_theme=dark';
    page.doc.hidden = true;
    page.doc.fire('visibilitychange');
    checkSelection(page, 'light');
    page.doc.hidden = false;
    page.doc.fire('visibilitychange');
    checkSelection(page, 'dark');
    shared.cookie = '';
    page.env.fire('pageshow');
    checkSelection(page, 'light');
    assert.deepEqual(shared.writes, []);
});

test('blocked cookies keep the choice local and announce it, including silent write failures', () => {
    for (const blocked of ['throw', 'ignore']) {
        const shared = profile();
        const page = openPage(shared, {blocked});
        const peer = openPage(shared);
        const slot = page.group;
        slot.fire('click', slot.children[1]);
        page.env.fire('pageshow');
        page.doc.fire('visibilitychange');
        checkSelection(page, 'dark');
        checkSelection(peer, 'light');
        assert.match(page.doc.querySelector('.business-theme-notice').textContent, /página/);
        assert.deepEqual(shared.writes, []);
    }
});

test('opening and focusing native and MDB dialogs leaves their headers and controls untouched', () => {
    const page = openPage(profile('rr_business_theme=light'));
    const dialog = new Element('dialog', {open: ''});
    page.root.append(dialog);
    page.doc.fire('toggle', dialog);
    page.doc.fire('focusin', dialog);
    const modal = new Element('div'), content = new Element('div'), header = new Element('div'), close = new Element('button');
    modal.className = 'modal'; content.className = 'modal-content';
    header.className = 'modal-header'; close.className = 'btn-close';
    page.root.append(modal); modal.append(content); content.append(header); header.append(close);
    page.doc.fire('show.mdb.modal', modal);
    page.doc.fire('focusin', close);
    assert.equal(dialog.children.length, 0);
    assert.deepEqual(header.children, [close]);
    checkSelection(page, 'light');
    page.group.fire('click', page.group.children[1]);
    checkSelection(page, 'dark');
    assert.equal(dialog.hasAttribute('open'), true);
});

test('pages without a user menu still follow the saved theme, with no keyboard or dialog hooks', () => {
    const shared = profile('rr_business_theme=dark');
    const page = openPage(shared, {withProfile:false, loading:true});
    const modal = new Element('div', {role:'dialog','aria-modal':'true'});
    page.root.append(modal);
    page.doc.fire('DOMContentLoaded');
    page.doc.fire('focusin', modal);
    assert.equal(page.meta.content, '#101010');
    assert.equal(page.doc.querySelectorAll('[data-business-mode]').length, 0);
    assert.equal(modal.children.length, 0);
    assert.ok(!page.env.capture.has('keydown'));
    const peer = openPage(shared);
    peer.group.fire('click', peer.group.children[0]);
    assert.equal(page.root.dataset.mdbTheme, 'light');
    assert.equal(page.meta.content, '#f5f5f5');
    assert.equal(page.stray.children.length, 0);
});
