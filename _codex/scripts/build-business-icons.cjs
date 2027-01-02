// Run with Node and sharp 0.35.6. Source artwork stays in the official compact wordmark.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const sharp = require('sharp');

const root = path.resolve(__dirname, '../..');
const wordmark = fs.readFileSync(path.join(root, 'lib/images/business-compact.svg'), 'utf8');
const [stripe, second, letter] = [...wordmark.matchAll(/<path [^>]*\bd="([^"]+)"/g)].map(m => m[1]);
assert.ok(stripe && letter && stripe === second && stripe !== letter);

// Match the top and baseline of all three paths. The same horizontal step
// separates both stripes and the sloping left edge of the B at mid-height.
const unit = 6;
const height = 46.375 * unit;
const scaleB = height / 19.65625;
const step = 11.227541 * unit;
const origin = 55.77818;
const y = 256 + 15.625 * unit;
const xB = origin + 2 * step - 0.16 * unit - 0.484375 * scaleB;
const round = n => +n.toFixed(6);
function svg(size, zoom = 1, radius = 108) {
    const stripes = [origin, origin + step].map(x =>
        `      <path transform="translate(${round(x)} ${y}) scale(${unit})" d="${stripe}"/>`).join('\n');
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 512 512" role="img" aria-label="Road Runners Business">
  <title>Road Runners Business</title>
  <rect width="512" height="512" rx="${radius}" fill="#101010"/>
  <g transform="translate(256 256) scale(${zoom}) translate(-256 -256)">
    <g fill="#f4b120">
${stripes}
    </g>
    <path fill="#ffffff" transform="translate(${round(xB)} ${256 + height / 2}) scale(${round(scaleB)})" d="${letter}"/>
  </g>
</svg>
`;
}

async function png(size, zoom, radius) {
    const image = sharp(Buffer.from(svg(size, zoom, radius)));
    if (radius === 0) image.removeAlpha();
    return image.png({compressionLevel: 9}).toBuffer();
}

function ico(frames) {
    const header = Buffer.alloc(6 + 16 * frames.size);
    header.writeUInt16LE(1, 2);
    header.writeUInt16LE(frames.size, 4);
    let pos = 6, offset = header.length;
    for (const [size, data] of frames) {
        header[pos] = header[pos + 1] = size % 256;
        header.writeUInt16LE(1, pos + 4);
        header.writeUInt16LE(32, pos + 6);
        header.writeUInt32LE(data.length, pos + 8);
        header.writeUInt32LE(offset, pos + 12);
        pos += 16;
        offset += data.length;
    }
    return Buffer.concat([header, ...frames.values()]);
}

async function build() {
    const frames = new Map();
    for (const size of [16, 32, 48, 64, 128, 256]) {
        // Keep both gaps readable even on standard-density tabs.
        frames.set(size, size <= 32 ? await png(size, 1.08, 78) : await png(size));
    }
    const touch = await png(180, 1, 0);
    const files = {
        'favicon.svg': Buffer.from(svg(512)),
        'favicon.ico': ico(frames),
        'assets/favicon-16x16.png': frames.get(16),
        'assets/favicon-32x32.png': frames.get(32),
        'lib/images/favicon.png': frames.get(16),
        'apple-touch-icon.png': touch,
        'assets/apple-touch-icon.png': touch,
        'assets/android-chrome-192x192.png': await png(192),
        'assets/android-chrome-512x512.png': await png(512),
        // The OS crops these opaque tiles. Keep the mark inside the central 80% circle.
        'assets/android-maskable-512x512.png': await png(512, 0.8, 0),
        'assets/img/favicon.png': await png(540),
        'assets/img/apple-touch-icon.png': await png(540, 1, 0)
    };
    for (const [name, bytes] of Object.entries(files)) {
        const file = path.join(root, name);
        if (process.argv.includes('--check')) assert.ok(fs.readFileSync(file).equals(bytes), name);
        else fs.writeFileSync(file, bytes);
    }
}

build().catch(error => { console.error(error); process.exitCode = 1; });
