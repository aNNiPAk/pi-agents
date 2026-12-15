import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const editor = path.join(root, 'editor');
const base = '29995c8b2db54a35ddb7b6c1fef20e4238828481';
const patch = path.join(root, 'pi-native-management.patch');
function git(cwd, args, env = process.env, allowFailure = false) {
  const result = spawnSync('git', ['-C', cwd, ...args], { encoding: 'utf8', env, maxBuffer: 8 * 1024 * 1024 });
  if (result.status !== 0 && !allowFailure) throw new Error(result.stderr || result.error?.message || `git ${args[0]} failed`);
  return result.status === 0 ? result.stdout.trim() : null;
}
const pinned = git(root, ['rev-parse', '--verify', ':editor']);
const head = git(editor, ['rev-parse', '--verify', 'HEAD']);
if (head !== pinned) throw new Error(`Editor is at ${head}, expected submodule ${pinned}. Run git submodule update --init.`);
if (git(editor, ['status', '--porcelain', '--untracked-files=no'])) throw new Error('Editor has tracked modifications.');
if (!git(editor, ['cat-file', '-e', `${base}^{commit}`], process.env, true) &&
    git(editor, ['cat-file', '-t', base], process.env, true) !== 'commit') {
  git(editor, ['fetch', '--depth=1', 'origin', base]);
}
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'pi-editor-index-'));
try {
  const env = { ...process.env, GIT_INDEX_FILE: path.join(temp, 'index') };
  git(editor, ['read-tree', base], env);
  git(editor, ['apply', '--cached', '--binary', patch], env);
  const patchedTree = git(editor, ['write-tree'], env);
  const actualTree = git(editor, ['rev-parse', 'HEAD^{tree}']);
  if (patchedTree !== actualTree) throw new Error('Source patch and pinned editor have different trees.');
  console.log(`Editor ${head} matches patch applied to ${base}.`);
} finally {
  fs.rmSync(temp, { recursive: true, force: true });
}
