// Renders the 256 px icon raster from assets/icons/app.svg.
// Run from the repository root after `npm install --prefix ci @resvg/resvg-js`:
//     node ci/render-icon.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { Resvg } from '@resvg/resvg-js';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const svg = readFileSync(join(root, 'assets', 'icons', 'app.svg'), 'utf8');
const resvg = new Resvg(svg, { fitTo: { mode: 'width', value: 256 } });
writeFileSync(join(root, 'assets', 'icons', 'app-256.png'), resvg.render().asPng());
console.log('Rendered assets/icons/app-256.png from assets/icons/app.svg');
