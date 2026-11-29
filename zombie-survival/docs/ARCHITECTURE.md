# Arquitetura

Godot 4.7 · GDScript · projeto 3D · renderizador GL Compatibility · orientação paisagem · 100% offline.

## Pastas

```
zombie-survival/
├── project.godot          configuração (autoloads, paisagem, camadas de física, traduções)
├── data/                  BALANCEAMENTO E REGRAS (JSON) — nunca no código
│   ├── balance.json       jogador, câmera, mira, dia/noite, surgimento, consumíveis
│   ├── characters.json    3 personagens (multiplicadores + paleta)
│   ├── weapons.json       armas (fogo: atributos fixos; corpo a corpo: melhorias)
│   ├── enemies.json       zumbis comuns, especial e chefe
│   ├── items.json         itens (munição, consumíveis, materiais, armas)
│   ├── starting_loadout.json
│   ├── progression.json   XP, níveis, bônus, habilidades
│   ├── bases.json         bases: ativação, serviços, loja
│   ├── recipes.json       fabricação (munição, remédios)
│   ├── missions.json      missões (exploração, combate, horda)
│   ├── world.json         locais descobríveis e regiões
│   ├── rules_normal.json  regras da modalidade normal (morte: divisão configurável)
│   └── rules_survive.json regras do modo Sobreviva (morte: perda total)
├── localization/strings.csv   textos PT-BR / EN (importados como .translation)
├── scenes/                cenas (.tscn) — ui/, world/, tests/
├── scripts/
│   ├── core/              autoloads: Config, Events, Session, Settings, Game, Audio, InputSetup
│   ├── components/        HealthComponent, EnergyComponent (reutilizáveis)
│   ├── player/            Player (movimento, escalada, natação, esquiva, interação)
│   ├── camera/            FollowCamera (3ª pessoa, giro automático, SpringArm)
│   ├── combat/            WeaponController, AutoAim, CombatFx
│   ├── ai/                Zombie (máquina de estados), SpawnManager (pool + LOD)
│   ├── inventory/         Inventory (sem regras de morte)
│   ├── death/             DeathRules (por modalidade), DeathSystem, DeathDeposit
│   ├── base/              Base, Shop, Crafting
│   ├── progression/       Progression (XP/níveis/moedas/habilidades), WorldState
│   ├── missions/          MissionSystem (exploração, combate, horda)
│   ├── save/              SaveSystem (autoload)
│   ├── world/             GameWorld, RegionDemo, PropFactory, DayNightCycle, Pickup, PointOfInterest,
│   │                      Barricade, InteractProxy, WaterArea, ClimbArea
│   ├── visual/            PixelSpriteFactory, PixelCharacter, Materials
│   └── ui/                Hud, TouchControls, MapView, painéis (inventário, base, missões, mapa,
│                          recuperação, configurações), telas inicial e de seleção
├── assets/                arte/áudio finais (vazio: hoje tudo é gerado — ver abaixo)
│   ├── models/ materials/ textures/ sounds/ music/
├── tests/                 suítes de teste automatizadas, rodada longa e captura visual
├── export_presets.cfg     exportação Android (APK) e iOS
└── tools/check_scripts.gd compila todos os scripts
```

## Módulos e comunicação

- **Events** (autoload) é o barramento de sinais: ruído (`noise_emitted`), morte do jogador,
  zumbi abatido, mensagens de HUD, dia/noite, tremor de câmera. Módulos não se referenciam
  diretamente quando um sinal basta (ex.: a IA escuta ruídos sem conhecer armas).
- **Config** (autoload) carrega os JSON de `data/`. Regras e números vivem só nos dados.
- **Componentes** (`HealthComponent`, `EnergyComponent`) são usados por jogador e zumbis.
- **Inventory** é um objeto de dados puro. O **DeathSystem** aplica as regras da modalidade ativa
  (`Session.rules()` → `data/rules_<modo>.json`) por meio de **DeathRules**; o inventário não conhece a morte.
- **Session** (autoload) guarda o que é persistente: personagem, modalidade, `Progression`, `WorldState`
  e um retrato do jogador. As cenas leem a sessão ao montar e copiam o estado de volta em
  `capture_to_session()` (grupo `save_capture`) antes de salvar. Assim o estado sobrevive a trocas de cena,
  base para carregar setores no futuro.
- **MissionSystem** só escuta sinais (`location_discovered`, `enemy_killed`) e controla a horda; a IA dos
  zumbis recebe um `objective` (o gerador) sem saber o que é uma missão.
- **GameWorld** monta a partida (região, ambiente, jogador, câmera, spawn, HUD). Não tem regras.
- Dependências seguem uma direção: `ui → world → (player, ai, combat) → components/core`.

## Fluxo de arte (pixel art 2.5D)

```
assets/reference/personagens.jpg --tools/extract_sprites.py--> assets/sprites/{characters,zombies}/*.png
        --tools/build_character_sheets.py--> assets/sprites/sheets/<id>.png + <id>.json (+ _portrait.png)
tools/generate_environment_art.py --> assets/textures/*.png (64 px) + assets/sprites/environment/*.png
tools/fix_imports.py --> importação sem compressão com perda (pixel art nítido)
assets/reference/mapa_do_mundo.jpg --> assets/ui/world_map.jpg (mapa completo) e layout da região
```

- `PixelSpriteFactory` lê as folhas (JSON com linha/quadros/fps de cada `<anim>_<vista>`) e monta `SpriteFrames`.
- `Materials` aplica as texturas com projeção triplanar no espaço do mundo (densidade de pixel coerente)
  e fornece os shaders de terreno (mistura pontilhada por cor de vértice) e de água.
- `Terrain`: malha contínua + colisão otimizada (caixas mescladas nas áreas planas + malha no relevo).
- `Vegetation`: sprites billboard em MultiMesh por bloco de 48 m, com distância de desenho e dissolução
  perto da câmera.

## Estilo visual 2.5D

- Personagens e zumbis: **sprites pixel art** da arte de referência (`AnimatedSprite3D`, billboard no eixo Y,
  filtro "nearest", sombreado pela luz da cena) dentro de um mundo **3D** com física 3D.
- 3 vistas (frente/costas/lado) escolhidas pela direção do personagem em relação à câmera.
- Animações: parado, andar, correr, atacar, dano, morte, escalar, nadar.
- Cenário: relevo suave, construções low-poly com texturas pintadas de 64 px e vegetação em sprites.

## Assets provisórios → finais

Nada do que é gerado em código é arte final. Pontos de substituição:

| Provisório | Como substituir |
|---|---|
| Sprites de personagens/zumbis | Gere nova folha em `assets/sprites/sheets/<id>.png/.json` (mesmo formato) ou use `PixelCharacter.frames_override` |
| Texturas / vegetação | Substitua os PNGs em `assets/textures/` e `assets/sprites/environment/` (mesmo nome) |
| Materiais/texturas do cenário | `res://assets/materials/<id>.tres` (ex.: `grass.tres`) tem prioridade |
| Objetos (árvore, carro destruído) | `res://assets/models/<nome>.tscn` tem prioridade em `PropFactory` |
| Sons e música | `res://assets/sounds/<id>.ogg` / `res://assets/music/<id>.ogg` têm prioridade sobre o placeholder sintetizado |

## Salvamento (`scripts/save/save_system.gd`)

Arquivo: `user://saves/main.json`, com backup `main.json.bak`.

```json
{"format": "zs-save", "version": 1, "saved_at": 1764380000, "checksum": "<md5 de data>", "data": "<JSON da Session>"}
```

- **Gravação:** escreve `main.json.tmp`, relê e valida, move o save atual para `.bak` e só então promove o
  `.tmp`. Uma interrupção no meio nunca deixa o jogador sem um save válido.
- **Carregamento:**
  - valida o formato, a versão e o checksum;
  - se o arquivo principal falhar, usa o `.bak`;
  - arquivos inválidos são renomeados para `.corrupt-<data>`, nunca apagados;
  - saves de versão **mais nova** são recusados sem tocar no arquivo;
  - versões antigas passam pelas `migrations` (versão → função); sem migração registrada, o save não é
    carregado às cegas.
- **Novo jogo:** o save atual vira `main.json.old`.
- **Automático:** a cada 60 s, ao ativar a base, ao concluir missão, ao morrer ou renascer, ao voltar ao
  menu e quando o app vai para segundo plano. **Manual:** no menu de pausa e no descanso da base.
- As configurações ficam à parte, em `user://settings.cfg` (gravação atômica).

## Camadas de física

1 world · 2 player · 3 enemies · 4 interactables · 5 areas (água/escalada)

## Testes

```bash
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn          # todos
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn -- combat  # filtro
xvfb-run -a godot --rendering-driver opengl3 --path . res://scenes/tests/visual_capture.tscn -- /pasta  # capturas
godot --headless --path . -s tools/check_scripts.gd                                      # compilação
```
