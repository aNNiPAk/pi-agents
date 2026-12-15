import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

// Usage: node release/package.mjs <built-vscode-source> <original-app-root> <new-output-dir>
const [source, original, output] = process.argv.slice(2).map(p => path.resolve(p));
if (!source || !original || !output) throw new Error('Provide source, original app root and a new output directory.');
if (fs.existsSync(output)) throw new Error('Output directory must not already exist.');
const here = path.dirname(fileURLToPath(import.meta.url));
const manifest = JSON.parse(fs.readFileSync(path.join(here, 'manifest.json'), 'utf8'));
const hash = p => fs.existsSync(p) ? crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex') : null;
if (JSON.parse(fs.readFileSync(path.join(original, 'product.json'), 'utf8')).commit !== manifest.commit) throw new Error('Original app commit does not match.');
const inputs = manifest.files.map(f => {
  const built = f.path.endsWith('.mjs') ? path.join(source, 'src', f.path.slice(4)) : path.join(source, 'out-vscode-min', f.path.slice(4));
  if (hash(path.join(original, f.path)) !== f.original || hash(built) !== f.patched) throw new Error(`Hash mismatch: ${f.path}`);
  return [built, f.path];
});
fs.mkdirSync(output, { recursive: true });
for (const [from, relative] of inputs) {
  const to = path.join(output, relative);
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
}
for (const name of ['manifest.json', 'Install-PiAgent.ps1', 'Configure-PiAgent.ps1', 'README.md']) fs.copyFileSync(path.join(here, name), path.join(output, name));
for (const name of ['LICENSE.txt', 'ThirdPartyNotices.txt']) fs.copyFileSync(path.join(source, name), path.join(output, `VSCode-${name}`));
console.log(`Package files written to ${output}`);
