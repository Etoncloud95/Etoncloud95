# Godot 4 na nuvem (Claude Code) + godot-mcp

Ambiente de desenvolvimento Godot 4 que roda inteiramente na sessão de nuvem do Claude Code.
Nada é instalado no seu celular ou computador.

| Item | Valor |
|---|---|
| Godot | 4.7.2-stable oficial, Linux x86_64 (`/opt/godot/4.7.2/`) |
| Executável / `GODOT_PATH` | `/usr/local/bin/godot` (wrapper, ver abaixo) |
| Node.js | 22 (já vem na imagem da nuvem; o script instala via apt se faltar) |
| MCP | `@coding-solo/godot-mcp` via `npx`, declarado em `/.mcp.json` |

## Arquivos

- `setup.sh` — instala/reinstala tudo (idempotente, ~5 s). `GODOT_VERSION=4.x.y bash setup.sh` troca a versão.
- `mcp-smoke-test.mjs` — inicia o MCP exatamente como o Claude Code faz (stdio/JSON-RPC), chama as 14
  ferramentas num projeto temporário em `/tmp` e executa o jogo em modo headless. Não toca no repositório.
- `/.mcp.json` — registra o servidor `godot` no escopo do projeto.
- `/.claude/settings.json` — `enabledMcpjsonServers: ["godot"]` (pré-aprovação; ver "Aprovação").

## Por que um wrapper em `/usr/local/bin/godot`

O godot-mcp inicia `run_project` (`godot -d --path ...`) e `launch_editor` (`godot -e ...`) **sem**
`--headless`. A nuvem não tem tela, então o Godot falha com
`X11 Display is not available` / `Can't connect to a Wayland display`. O wrapper adiciona `--headless`
automaticamente quando não há `DISPLAY`/`WAYLAND_DISPLAY` (desative com `GODOT_FORCE_DISPLAY=1`).

## Ferramentas do MCP: headless × interface gráfica

| Ferramenta | Funciona na nuvem? | Observação |
|---|---|---|
| `get_godot_version` | Sim | |
| `list_projects` | Sim | |
| `get_project_info` | Sim | `name` é o nome da **pasta**, não `config/name` |
| `create_scene` | Sim | já usa `--headless` internamente |
| `add_node` | Sim | propriedades simples (texto, números) |
| `load_sprite` | Sim | a textura precisa estar importada (`godot --headless --import`) |
| `save_scene` | Sim | |
| `export_mesh_library` | Sim | |
| `update_project_uids` | Sim | |
| `get_uid` | Parcial | só lê arquivos `.uid` (scripts `.gd`, shaders). Para PNG/assets importados o UID está no `.import` e a ferramenta não encontra |
| `run_project` | Sim, sem imagem | roda headless graças ao wrapper: lógica, prints e erros funcionam; **não há renderização visual** |
| `get_debug_output` | Sim | se o jogo **encerrar sozinho** (`quit()`), o MCP descarta a saída (limitação da v0.1.1) |
| `stop_project` | Sim | |
| `launch_editor` | Não é útil | **depende de interface gráfica**. Com o wrapper o editor sobe headless (sem janela), sem nada para você ver/clicar |

Resumo: 13 das 14 ferramentas funcionam em modo headless; só `launch_editor` depende de GUI.

## Aprovação do servidor MCP (pelo celular)

Servidores de `.mcp.json` exigem aprovação do usuário — o Claude não pode se autoaprovar.
Ao abrir uma **nova** sessão neste repositório no app/navegador (claude.ai/code), aceite o servidor
`godot` quando o Claude Code perguntar. A linha `enabledMcpjsonServers` em `.claude/settings.json`
já declara a intenção; se mesmo assim aparecer como pendente, aprove no aviso da sessão.
O MCP só carrega no **início** de uma sessão (não na sessão em que foi configurado).

## Testar

```bash
bash tools/godot-cloud/setup.sh
node tools/godot-cloud/mcp-smoke-test.mjs   # esperado: 18/18 testes passaram
```

## Limitações gerais

- Sem tela: nada de editor visual nem ver o jogo rodando. Para ver o jogo, exporte para Web/Android
  (exige baixar os *export templates* do Godot, não instalados por padrão).
- O container é efêmero: arquivos fora do git e a instalação somem — o `setup.sh` (ou o script de
  ambiente da nuvem) reinstala tudo.
- Sem áudio e sem GPU: renderização usa o driver *dummy* no modo headless.
