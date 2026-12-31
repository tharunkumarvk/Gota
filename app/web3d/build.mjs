// build.mjs - turns src/world.js (plus three.js) into ONE html file.
//
// Why one file?
//   Android WebViews block JavaScript "modules" loaded from app files
//   (file:// pages). So we bundle everything into a single plain script
//   with esbuild and paste it inside <script> tags. The Flutter app then
//   loads that html as a string. No server needed, works offline.
//
// Run:  npm install   (once)
//       npm run build
// Output: ../assets/world/world.html

import { build } from 'esbuild';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const outFile = join(here, '..', 'assets', 'world', 'world.html');

const result = await build({
  entryPoints: [join(here, 'src', 'world.js')],
  bundle: true,
  minify: true,
  format: 'iife', // a plain script, no modules
  target: ['es2019', 'chrome80'], // old enough for most Android WebViews
  write: false, // keep it in memory; we wrap it in html below
  legalComments: 'none',
});

const js = result.outputFiles[0].text;

// "</script" inside the code would end our script tag early, so escape it.
const safeJs = js.replace(/<\/script/gi, '<\\/script');

const html = `<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<title>Gota world</title>
<style>
  html, body { margin: 0; height: 100%; overflow: hidden; background: #120c33; touch-action: none; }
  canvas { display: block; }
</style>
</head>
<body>
<script>${safeJs}</script>
</body>
</html>
`;

mkdirSync(dirname(outFile), { recursive: true });
writeFileSync(outFile, html);
console.log(`Wrote ${outFile} (${(html.length / 1024).toFixed(0)} KB)`);
