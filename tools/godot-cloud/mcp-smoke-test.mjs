#!/usr/bin/env node
// Teste de ponta a ponta do godot-mcp: inicia o servidor via npx (como o Claude Code faz),
// lista as ferramentas e chama cada uma contra um projeto Godot temporário.
// Não toca em nenhum arquivo do repositório. Uso: node tools/godot-cloud/mcp-smoke-test.mjs
import { spawn, execFileSync } from 'node:child_process';
import { mkdtempSync, writeFileSync, existsSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const GODOT = process.env.GODOT_PATH || '/usr/local/bin/godot';
const results = [];
const record = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? '  — ' + detail : ''}`);
};

// ---------- projeto temporário ----------
const proj = mkdtempSync(join(tmpdir(), 'godot-mcp-test-'));
writeFileSync(join(proj, 'project.godot'), `config_version=5

[application]
config/name="MCP Smoke Test"
run/main_scene="res://scenes/main.tscn"
config/features=PackedStringArray("4.7")
`);
writeFileSync(join(proj, 'hello.gd'), `extends Node2D
var frames := 0
func _ready() -> void:
\tprint("HELLO_FROM_GODOT children=", get_child_count())
func _process(_d: float) -> void:
\tframes += 1
\tif frames == 5:
\t\tprint("FRAMES_OK ", frames)  # continua rodando até stop_project (o MCP perde a saída se o jogo sair sozinho)
`);
// PNG 1x1 vermelho
writeFileSync(join(proj, 'icon.png'), Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==', 'base64'));
// cena 3D com malha, para export_mesh_library
writeFileSync(join(proj, 'meshes.tscn'), `[gd_scene load_steps=2 format=3]

[sub_resource type="BoxMesh" id="BoxMesh_1"]

[node name="Root" type="Node3D"]

[node name="Cube" type="MeshInstance3D" parent="."]
mesh = SubResource("BoxMesh_1")
`);
execFileSync(GODOT, ['--headless', '--import', '--path', proj], { stdio: 'ignore', timeout: 120000 });

// ---------- cliente MCP mínimo (JSON-RPC, uma mensagem por linha) ----------
const srv = spawn('npx', ['-y', '@coding-solo/godot-mcp'], {
  env: { ...process.env, GODOT_PATH: GODOT, DEBUG: 'false' },
  stdio: ['pipe', 'pipe', 'pipe'],
});
let buf = '', nextId = 1; const pending = new Map(); let stderr = '';
srv.stderr.on('data', d => { stderr += d; });
srv.stdout.on('data', d => {
  buf += d; let i;
  while ((i = buf.indexOf('\n')) >= 0) {
    const line = buf.slice(0, i).trim(); buf = buf.slice(i + 1);
    if (!line) continue;
    const msg = JSON.parse(line);
    if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
  }
});
const rpc = (method, params, timeout = 120000) => new Promise((res, rej) => {
  const id = nextId++;
  const t = setTimeout(() => rej(new Error(`timeout em ${method}`)), timeout);
  pending.set(id, m => { clearTimeout(t); res(m); });
  srv.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n');
});
const call = async (name, args = {}) => {
  const r = await rpc('tools/call', { name, arguments: args });
  const text = (r.result?.content || []).map(c => c.text).join('\n');
  return { isError: !!(r.error || r.result?.isError), text: r.error ? JSON.stringify(r.error) : text };
};
const sleep = ms => new Promise(r => setTimeout(r, ms));

try {
  const init = await rpc('initialize', {
    protocolVersion: '2024-11-05', capabilities: {}, clientInfo: { name: 'smoke-test', version: '1' } });
  record('initialize', !!init.result, `${init.result?.serverInfo?.name} ${init.result?.serverInfo?.version}`);
  srv.stdin.write(JSON.stringify({ jsonrpc: '2.0', method: 'notifications/initialized' }) + '\n');

  const tl = await rpc('tools/list', {});
  const names = tl.result.tools.map(t => t.name);
  record('tools/list', names.length > 0, `${names.length} ferramentas: ${names.join(', ')}`);

  let r = await call('get_godot_version');
  record('get_godot_version', !r.isError && /4\.\d/.test(r.text), r.text.trim());

  r = await call('list_projects', { directory: tmpdir(), recursive: false });
  record('list_projects', !r.isError && r.text.includes(proj), 'projeto temporário encontrado');

  r = await call('get_project_info', { projectPath: proj });
  record('get_project_info', !r.isError && r.text.includes('godotVersion'), r.text.replace(/\s+/g, ' ').slice(0, 120));

  r = await call('create_scene', { projectPath: proj, scenePath: 'scenes/main.tscn', rootNodeType: 'Node2D' });
  record('create_scene', !r.isError && existsSync(join(proj, 'scenes/main.tscn')), r.text.split('\n')[0]);

  r = await call('add_node', { projectPath: proj, scenePath: 'scenes/main.tscn', parentNodePath: 'root',
    nodeType: 'Label', nodeName: 'Title', properties: { text: 'Ola Godot' } });
  record('add_node (Label)', !r.isError && readFileSync(join(proj, 'scenes/main.tscn'), 'utf8').includes('Title'), r.text.split('\n')[0]);

  r = await call('add_node', { projectPath: proj, scenePath: 'scenes/main.tscn', parentNodePath: 'root',
    nodeType: 'Sprite2D', nodeName: 'Player' });
  record('add_node (Sprite2D)', !r.isError, r.text.split('\n')[0]);

  r = await call('load_sprite', { projectPath: proj, scenePath: 'scenes/main.tscn', nodePath: 'root/Player', texturePath: 'icon.png' });
  record('load_sprite', !r.isError && readFileSync(join(proj, 'scenes/main.tscn'), 'utf8').includes('icon.png'), r.text.split('\n')[0]);

  r = await call('save_scene', { projectPath: proj, scenePath: 'scenes/main.tscn', newPath: 'scenes/main_variant.tscn' });
  record('save_scene', !r.isError && existsSync(join(proj, 'scenes/main_variant.tscn')), r.text.split('\n')[0]);

  r = await call('export_mesh_library', { projectPath: proj, scenePath: 'meshes.tscn', outputPath: 'meshes.res' });
  record('export_mesh_library', !r.isError && existsSync(join(proj, 'meshes.res')), r.text.split('\n')[0]);

  r = await call('update_project_uids', { projectPath: proj });
  record('update_project_uids', !r.isError, r.text.split('\n')[0]);

  r = await call('get_uid', { projectPath: proj, filePath: 'hello.gd' });
  record('get_uid (script .gd)', !r.isError && /uid:\/\//.test(r.text), (r.text.match(/uid:\/\/\w+/) || [''])[0]);

  // anexa o script à raiz da cena para provar execução de lógica
  const scenePath = join(proj, 'scenes/main.tscn');
  let tscn = readFileSync(scenePath, 'utf8');
  tscn = tscn.replace(/(\[gd_scene[^\]]*\])/, '$1\n\n[ext_resource type="Script" path="res://hello.gd" id="hello"]')
             .replace(/(\[node name="[^"]+" type="Node2D"[^\]]*\])/, '$1\nscript = ExtResource("hello")');
  writeFileSync(scenePath, tscn);

  r = await call('run_project', { projectPath: proj });
  record('run_project', !r.isError, r.text.split('\n')[0]);
  let out = '';
  for (let i = 0; i < 20 && !out.includes('FRAMES_OK'); i++) { await sleep(500); out = (await call('get_debug_output')).text; }
  record('get_debug_output', out.includes('HELLO_FROM_GODOT') && out.includes('FRAMES_OK'),
    (out.match(/HELLO_FROM_GODOT[^\n"\\]*/) || ['sem saída'])[0]);
  r = await call('stop_project');
  record('stop_project', !r.isError && !/No active/i.test(r.text), r.text.replace(/\s+/g, ' ').slice(0, 80));

  // execução headless direta, sem MCP (o que um CI usaria)
  const direct = execFileSync(GODOT, ['--headless', '--path', proj, '--quit-after', '30'], { encoding: 'utf8', timeout: 60000 });
  record('godot --headless direto (--quit-after)', direct.includes('HELLO_FROM_GODOT') && direct.includes('FRAMES_OK'),
    (direct.match(/HELLO_FROM_GODOT[^\n]*/) || ['sem saída'])[0]);

  r = await call('launch_editor', { projectPath: proj });
  record('launch_editor (headless, sem janela)', !r.isError, r.text.split('\n')[0]);
} catch (e) {
  record('execução', false, e.message + '\n' + stderr.slice(-2000));
} finally {
  srv.kill();
  try { execFileSync('pkill', ['-f', '--', proj], { stdio: 'ignore' }); } catch {}
}
const failed = results.filter(r => !r.ok).length;
console.log(`\n${results.length - failed}/${results.length} testes passaram. Projeto de teste: ${proj}`);
process.exit(failed ? 1 : 0);
