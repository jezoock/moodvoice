import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as sass from 'sass';

const pkgDir = fileURLToPath(new URL('..', import.meta.url));
const entry = path.join(pkgDir, 'scss', 'index.scss');
const outDir = path.join(pkgDir, 'dist');
const outFile = path.join(outDir, 'moodvoice.css');

const warnings = [];
const result = sass.compile(entry, {
  style: 'compressed',
  importers: [new sass.NodePackageImporter(pkgDir)],
  logger: {
    warn(message) {
      warnings.push(message);
    },
  },
});

if (warnings.length > 0) {
  console.error('Sass compilation warnings (strict mode):');
  for (const w of warnings) {
    console.error(`  - ${w}`);
  }
  process.exit(1);
}

fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(outFile, result.css, 'utf8');

const iconLicense = path.join(pkgDir, 'node_modules', 'dot-stash', 'dist', 'css', 'LICENSE-icons.txt');
if (fs.existsSync(iconLicense)) {
  fs.copyFileSync(iconLicense, path.join(outDir, 'LICENSE-icons.txt'));
}

console.log(`Built ${path.relative(pkgDir, outFile)} (${result.css.length} bytes)`);
