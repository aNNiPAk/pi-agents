import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { resolvePiAgentConfiguration } from '../editor/src/vs/platform/agentHost/node/piAgentConfiguration.ts';

test('per-user Pi configuration and explicit environment overrides', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'pi-config-test-'));
  const env = { LOCALAPPDATA: dir };
  const configPath = path.join(dir, 'PiAgent', 'config.json');
  const load = () => resolvePiAgentConfiguration(env, 'bundled-extension.mjs', 'win32');
  try {
    assert.equal(load(), undefined);
    fs.mkdirSync(path.dirname(configPath));
    fs.writeFileSync(configPath, JSON.stringify({ version: 1, enabled: true, executable: 'C:\\Pi\\pi.exe', sessionDirectory: 'D:\\Pi\\sessions' }));
    assert.deepEqual(load(), { executable: 'C:\\Pi\\pi.exe', extension: 'bundled-extension.mjs', sessionDirectory: 'D:\\Pi\\sessions' });
    assert.equal(resolvePiAgentConfiguration(env, 'extension', 'linux'), undefined);
    fs.writeFileSync(configPath, JSON.stringify({ version: 1, enabled: false }));
    assert.equal(load(), undefined);
    fs.writeFileSync(configPath, JSON.stringify({ version: 1, enabled: true, executable: 'pi.exe', sessionDirectory: 'D:\\sessions' }));
    assert.throws(load, /absolute local/);
    fs.writeFileSync(configPath, '{invalid');
    assert.throws(load);
    assert.deepEqual(resolvePiAgentConfiguration({ ...env, VSCODE_PI_CLI: 'legacy', VSCODE_PI_EXTENSION: 'ext', VSCODE_PI_SESSIONS: 'sessions' }, 'bundled', 'win32'),
      { executable: 'legacy', extension: 'ext', sessionDirectory: 'sessions', workspace: undefined });
    assert.throws(() => resolvePiAgentConfiguration({ ...env, VSCODE_PI_CLI: 'legacy' }, 'bundled', 'win32'), /set together/);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
});
