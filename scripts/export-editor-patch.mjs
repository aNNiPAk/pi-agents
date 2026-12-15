import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const editor = path.join(root, 'editor');
const base = '29995c8b2db54a35ddb7b6c1fef20e4238828481';
const result = spawnSync('git', ['-C', editor, 'diff', '--binary', '--no-ext-diff', base, 'HEAD'], { maxBuffer: 32 * 1024 * 1024 });
if (result.status !== 0) throw new Error(result.stderr?.toString() || 'Unable to export patch. Fetch the upstream base commit first.');
if (!result.stdout.length) throw new Error('Editor has no changes relative to the base.');
fs.writeFileSync(path.join(root, 'pi-native-management.patch'), result.stdout);
console.log(`Exported patch from editor HEAD against ${base}.`);
