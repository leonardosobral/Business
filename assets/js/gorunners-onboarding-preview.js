(function renderOnboardingPreviews() {
    if (typeof window.marked?.lexer !== 'function') return;

    const tags = Object.freeze({
        paragraph: 'p', blockquote: 'blockquote', list_item: 'li',
        strong: 'strong', em: 'em', del: 'del', codespan: 'code',
        code: 'pre', br: 'br', hr: 'hr'
    });
    const entities = Object.freeze({ amp: '&', lt: '<', gt: '>', quot: '"', apos: "'", nbsp: '\u00a0' });

    function decodeText(text) {
        return text.replace(/&(?:#(x[0-9a-f]{1,6}|[0-9]{1,7})|([a-z]+));/gi, (entity, number, name) => {
            if (name) return Object.hasOwn(entities, name) ? entities[name] : entity;
            const point = number[0].toLowerCase() === 'x' ? parseInt(number.slice(1), 16) : Number(number);
            return point > 0 && point <= 0x10ffff && (point < 0xd800 || point > 0xdfff)
                ? String.fromCodePoint(point) : entity;
        });
    }

    function appendTokens(parent, tokens, depth = 0) {
        if (depth > 30) throw new Error('Onboarding preview nesting exceeds limit');
        for (const token of tokens) {
            if (token.type === 'space' || token.type === 'def') continue;
            let tag = Object.hasOwn(tags, token.type) ? tags[token.type] : '';
            if (token.type === 'heading') tag = 'h' + Math.min(6, Math.max(3, token.depth + 2));
            if (token.type === 'list') tag = token.ordered ? 'ol' : 'ul';

            // Copy formatting and text without interpreting the source as HTML.
            const node = tag ? document.createElement(tag) : parent;
            if (tag === 'ol' && Number.isSafeInteger(token.start) && token.start > 1) node.start = token.start;
            const children = token.type === 'list' ? token.items : token.tokens;
            if (Array.isArray(children)) {
                appendTokens(node, children, depth + 1);
            } else if (token.type !== 'br' && token.type !== 'hr') {
                const text = token.text ?? token.raw ?? '';
                node.append(document.createTextNode(token.type === 'code' ? text : decodeText(text)));
            }
            if (tag) parent.append(node);
        }
    }

    for (const preview of document.querySelectorAll('[data-gorunners-onboarding-copy]')) {
        const source = preview.textContent;
        if (source.length > 20000) continue;
        try {
            const content = document.createDocumentFragment();
            appendTokens(content, window.marked.lexer(source, { gfm: true, breaks: true }));
            preview.replaceChildren(content);
            preview.style.removeProperty('white-space');
        } catch (error) {
            // Keep the escaped source already rendered by ColdFusion.
        }
    }
}());
