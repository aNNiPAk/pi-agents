import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { resolvePiAgentConfiguration } from '../editor/src/vs/platform/agentHost/node/piAgentConfiguration.ts';

test('Windows CLI discovery, npm shims and argument boundaries', { skip: process.platform !== 'win32' }, () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'Pi test & '));
  const setup = fileURLToPath(new URL('../release/Configure-PiAgent.ps1', import.meta.url));
  const env = { ...process.env, LOCALAPPDATA: dir };
  for (const key of Object.keys(env)) if (key.toLowerCase() === 'path') delete env[key];
  env.Path = [dir, path.dirname(process.execPath), process.env.PATH].join(';');
  const js = path.join(dir, 'node_modules', 'pi', 'cli.js');
  const configure = (...args) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', setup, '-Force', ...args], { env, encoding: 'utf8' });
  try {
    fs.mkdirSync(path.dirname(js), { recursive: true });
    fs.writeFileSync(js, 'console.log(JSON.stringify(process.argv.slice(2)))');
    for (const [file, text] of [['pi.cmd', '"%_prog%" "%dp0%\\node_modules\\pi\\cli.js" %*'], ['pi.ps1', '& "node.exe" "$basedir/node_modules/pi/cli.js" $args'], [null, null]]) {
      if (file) fs.writeFileSync(path.join(dir, file), text);
      const result = file ? configure() : configure('-PiCli', js);
      assert.equal(result.status, 0, result.stderr);
      const cfg = resolvePiAgentConfiguration({ LOCALAPPDATA: dir }, 'extension');
      assert.equal(cfg.entryPoint, js);
      const args = ['--mode', 'rpc', '--model', 'test & spaces'];
      const run = spawnSync(cfg.executable, [cfg.entryPoint, ...args], { encoding: 'utf8' });
      assert.deepEqual(JSON.parse(run.stdout), args);
      if (file) fs.unlinkSync(path.join(dir, file));
    }
    const launcher = path.join(dir, 'pi-launcher.js');
    fs.copyFileSync(js, launcher);
    fs.writeFileSync(path.join(dir, 'pi.ps1'), '$basedir=Split-Path $MyInvocation.MyCommand.Definition -Parent\r\n$launcher=Join-Path $basedir "pi-launcher.js"\r\n  $input | & node $launcher $args\r\n');
    const result = configure();
    assert.equal(result.status, 0, result.stderr);
    const cfg = resolvePiAgentConfiguration({ LOCALAPPDATA: dir }, 'extension');
    assert.equal(cfg.entryPoint, launcher);
    assert.deepEqual(JSON.parse(spawnSync(cfg.executable, [launcher, '--mode', 'rpc'], { encoding: 'utf8' }).stdout), ['--mode', 'rpc']);
    fs.unlinkSync(launcher);
    assert.notEqual(configure().status, 0);
    fs.unlinkSync(path.join(dir, 'pi.ps1'));
    fs.writeFileSync(path.join(dir, 'pi.cmd'), 'echo invalid');
    assert.notEqual(configure('-PiCli', 'pi.cmd').status, 0);
    assert.equal(configure('-PiCli', process.execPath).status, 0);
    assert.equal(resolvePiAgentConfiguration({ LOCALAPPDATA: dir }, 'extension').entryPoint, undefined);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
});
