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
│   └── starting_loadout.json
├── localization/strings.csv   textos PT-BR / EN (importados como .translation)
├── scenes/                cenas (.tscn) — ui/, world/, tests/
├── scripts/
│   ├── core/              autoloads: Config, Events, Settings, Game, Audio, InputSetup
│   ├── components/        HealthComponent, EnergyComponent (reutilizáveis)
│   ├── player/            Player (movimento, escalada, natação, esquiva, interação)
│   ├── camera/            FollowCamera (3ª pessoa, giro automático, SpringArm)
│   ├── combat/            WeaponController, AutoAim, CombatFx
│   ├── ai/                Zombie (máquina de estados), SpawnManager (pool + LOD)
│   ├── inventory/         Inventory (sem regras de morte)
│   ├── world/             GameWorld, RegionDemo, PropFactory, DayNightCycle, Pickup, WaterArea, ClimbArea
│   ├── visual/            PixelSpriteFactory, PixelCharacter, Materials
│   └── ui/                Hud, TouchControls, InventoryPanel, SettingsPanel, telas
├── assets/                arte/áudio finais (vazio: hoje tudo é gerado — ver abaixo)
│   ├── models/ materials/ textures/ sounds/ music/
├── tests/                 suítes de teste automatizadas + captura visual
└── tools/check_scripts.gd compila todos os scripts
```

## Módulos e comunicação

- **Events** (autoload) é o barramento de sinais: ruído (`noise_emitted`), morte do jogador,
  zumbi abatido, mensagens de HUD, dia/noite, tremor de câmera. Módulos não se referenciam
  diretamente quando um sinal basta (ex.: a IA escuta ruídos sem conhecer armas).
- **Config** (autoload) carrega os JSON de `data/`. Regras e números vivem só nos dados.
- **Componentes** (`HealthComponent`, `EnergyComponent`) são usados por jogador e zumbis.
- **Inventory** é um objeto de dados puro; o futuro **DeathSystem** aplicará regras por modalidade
  (normal: metade; Sobreviva: tudo) sem alterar o inventário.
- **GameWorld** monta a partida (região, ambiente, jogador, câmera, spawn, HUD). Não tem regras.
- Dependências seguem uma direção: `ui → world → (player, ai, combat) → components/core`.

## Estilo visual 2.5D

- Personagens e zumbis: **sprites pixelados** (`AnimatedSprite3D`, billboard no eixo Y, filtro
  "nearest", sombreado pela luz da cena) dentro de um mundo **3D** com física 3D.
- 3 vistas (frente/costas/lado) escolhidas pela direção do personagem em relação à câmera.
- Animações: parado, andar, correr, atacar, dano, morte, escalar, nadar.
- Cenário: formas 3D low-poly com texturas pixeladas 16×16 procedurais (projeção triplanar).

## Assets provisórios → finais

Nada do que é gerado em código é arte final. Pontos de substituição:

| Provisório | Como substituir |
|---|---|
| Sprites de personagens/zumbis | `PixelCharacter.frames_override` com um `SpriteFrames` usando os mesmos nomes de animação |
| Materiais/texturas do cenário | `res://assets/materials/<id>.tres` (ex.: `grass.tres`) tem prioridade |
| Objetos (árvore, carro destruído) | `res://assets/models/<nome>.tscn` tem prioridade em `PropFactory` |
| Sons e música | `res://assets/sounds/<id>.ogg` / `res://assets/music/<id>.ogg` têm prioridade sobre o placeholder sintetizado |

## Camadas de física

1 world · 2 player · 3 enemies · 4 interactables · 5 areas (água/escalada)

## Testes

```bash
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn          # todos
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn -- combat  # filtro
xvfb-run -a godot --rendering-driver opengl3 --path . res://scenes/tests/visual_capture.tscn -- /pasta  # capturas
godot --headless --path . -s tools/check_scripts.gd                                      # compilação
```
