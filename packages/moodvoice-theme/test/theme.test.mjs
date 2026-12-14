import assert from 'node:assert/strict';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import * as sass from 'sass';

const pkgDir = fileURLToPath(new URL('..', import.meta.url));
const entry = path.join(pkgDir, 'scss', 'index.scss');

test('compiles MoodVoice theme over dot-stash without Sass warnings', () => {
  const warnings = [];
  const result = sass.compile(entry, {
    importers: [new sass.NodePackageImporter(pkgDir)],
    logger: {
      warn(message) {
        warnings.push(message);
      },
    },
  });

  assert.deepEqual(warnings, [], `Unexpected Sass warnings: ${warnings.join('; ')}`);
  assert.match(result.css, /--ds-color-primary-base:\s*#5b9a8b/i);
  assert.match(result.css, /\[data-theme="?light"?\]/);
  assert.match(result.css, /\[data-tone="?neutral"?\]/);
  assert.match(result.css, /\[data-tone="?clinical"?\]/);
  assert.match(result.css, /--mv-shadow-raised:/);
});
