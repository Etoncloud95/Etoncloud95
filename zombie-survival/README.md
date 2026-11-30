# Apocalipse Zumbi: Última Luz (título provisório)

Jogo mobile de sobrevivência zumbi em terceira pessoa: mundo 3D, personagens pixelados 2.5D, exploração,
combate arcade, base, missões, hordas, progressão e funcionamento 100% offline.
Android primeiro; projeto preparado para iOS. Personagens e mapa definidos pela arte de referência
(`assets/reference/`); cenário e áudio ainda **provisórios**.

![seleção](docs/screenshots/selecao.png)
![base](docs/screenshots/dia.png)
![subúrbio](docs/screenshots/suburbio.png)

## Versão do Godot

**Godot 4.7.2 (stable)**, edição padrão (não .NET), em GDScript com o renderizador **GL Compatibility**.
Use exatamente a 4.7.x; versões 4.x mais antigas podem não abrir o projeto.

## Abrir o projeto

1. Baixe o Godot 4.7.2 em <https://godotengine.org/download>.
2. No Gerenciador de Projetos, clique em **Importar** e escolha `zombie-survival/project.godot`.
3. Na primeira abertura o Godot importa os recursos e gera as traduções (alguns segundos).

Sem computador (pela nuvem do Claude Code): rode `bash tools/godot-cloud/setup.sh` na raiz do repositório
e use os comandos abaixo em modo headless.

## Executar no computador

- No editor: **F5** (a cena principal é a tela inicial).
- Pela linha de comando: `godot --path zombie-survival`
- Controles no celular: joystick à esquerda (andar), CORRER (liga/desliga), ATACAR (arrastar com ele
  pressionado ajusta a mira), ESQUIVA, TROCA; USAR e HABIL. aparecem quando servem; MAPA, MOCHILA e pausa no topo.
- Objetivo: chegar ao destino sorteado (ponto amarelo no mapa).
  Todos com ícones pixel art.
- Controles no PC (depuração): WASD mover · Shift correr · J atacar · K ou botão direito mirar ·
  E interagir · Espaço esquivar · Q trocar arma · R recarregar · F habilidade · I mochila · M mapa ·
  Esc pausa. O mouse simula o toque nos botões da tela.

## Testes automatizados

```bash
cd zombie-survival
godot --headless --import --path .                                                  # 1ª vez
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn        # 101 testes
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn -- test_save   # uma suíte
godot --headless --fixed-fps 60 --path . res://scenes/tests/soak_run.tscn           # rodada longa
xvfb-run -a godot --rendering-driver opengl3 --path . res://scenes/tests/visual_capture.tscn -- /tmp/caps
```

Resultados e cobertura: [`docs/TESTS.md`](docs/TESTS.md).

## Testar no Android

**Pelo GitHub, sem computador:** cada push que altera `zombie-survival/` roda o workflow
**"Godot zombie-survival (testes + APK)"** (`.github/workflows/godot-android.yml`). Ele roda os testes,
exporta um APK de depuração e o publica na Release **zumbi-apk-teste**. Para instalar pelo celular:

1. Abra <https://github.com/Etoncloud95/Etoncloud95/releases/tag/zumbi-apk-teste>.
2. Toque em **ApocalipseZumbi.apk** para baixar.
3. Abra o arquivo baixado e permita "instalar apps desconhecidos" quando o sistema pedir.

**Pelo editor:** Editor → Configurações do Editor → Exportar → Android: indique o caminho do Android SDK e
do Java 17 e uma keystore de depuração. Depois, Projeto → Exportar → **Android** → "Exportar projeto" (ou
o ícone de execução remota com o celular ligado via USB e com depuração USB ativada).

O APK não pede permissão de internet (o CI verifica isso).

## Exportar o jogo

- **Android:** preset `Android` em `export_presets.cfg` (arm64-v8a + armeabi-v7a, paisagem, sem internet).
  Para a Play Store: crie uma keystore de *release*, preencha-a no preset e use "Export Release"
  (formato AAB: ative `gradle_build/use_gradle_build` e `export_format = AAB`).
- **iOS:** preset `iOS` pronto (bundle `com.etoncloud95.lastlightvillage`). Exportar exige **macOS +
  Xcode + conta Apple Developer** (preencha o Team ID). O renderizador GL Compatibility funciona no iOS.

## Arte (pixel art 2.5D)

```bash
python3 -I tools/extract_sprites.py          # recorta os sprites da arte de referência
python3 -I tools/extract_animation_sheets.py # recorta os quadros das folhas de animação enviadas (anim_*.jpg)
python3 -I tools/paint_back_views.py         # pinta as costas de Clara e Toro
python3 -I tools/build_character_sheets.py   # gera as folhas (personagens e 15 visuais de zumbi)
python3 -I tools/generate_icons.py           # ícones pixel art (botões, armas, itens)
python3 -I tools/generate_environment_art.py # texturas e vegetação provisórias
python3 -I tools/fix_imports.py              # importação pixel perfect (após godot --import)
godot --headless --path . res://scenes/tests/bake_navmesh.tscn   # navmesh pré-calculado (após mudar o mapa)
godot --headless --path . res://scenes/tests/bake_audio.tscn     # sons provisórios pré-gravados
```

## Organização dos recursos

```
zombie-survival/
  data/           balanceamento e regras (JSON): edite aqui, não no código
  localization/   strings.csv (chave, en, pt_BR)
  assets/
    reference/    arte de referência do usuário (personagens, mapa do mundo)
    sprites/      sprites recortados, folhas de animação (sheets/) e vegetação (environment/)
    textures/     texturas pixel art de 64 px do cenário
    ui/           mapa do mundo ilustrado
    models/       <nome>.tscn substitui o objeto provisório de mesmo nome (tree, car_wreck…)
    materials/    <id>.tres substitui o material provisório (grass, brick, wood…)
    sounds/       <id>.ogg/.wav substitui o som sintetizado (shot_pistol, step, zombie_growl…)
    music/        music_day.ogg, music_night.ogg
  scenes/         cenas (.tscn): ui/, world/, tests/
  scripts/        código por sistema (ver abaixo)
  tests/          testes automatizados
  docs/           documentação
```

Os sprites dos personagens podem ser substituídos por um `SpriteFrames` com as animações
`<anim>_<vista>` (ver `docs/ARCHITECTURE.md`).

## Principais módulos

| Sistema | Onde |
|---|---|
| Configuração / dados | `scripts/core/config.gd` + `data/` |
| Sinais globais | `scripts/core/events.gd` |
| Sessão (estado salvo) | `scripts/core/session.gd`, `scripts/progression/` |
| Salvamento | `scripts/save/save_system.gd` |
| Jogador, câmera | `scripts/player/player.gd`, `scripts/camera/follow_camera.gd` |
| Armas e mira | `scripts/combat/` |
| Zumbis, surgimento | `scripts/ai/zombie.gd`, `scripts/ai/spawn_manager.gd` |
| Inventário | `scripts/inventory/inventory.gd` |
| Morte e recuperação | `scripts/death/` |
| Base, loja, fabricação | `scripts/base/` |
| Missões e horda | `scripts/missions/mission_system.gd` |
| Mundo / região / dia-noite | `scripts/world/` |
| Visual pixelado | `scripts/visual/` |
| Interface | `scripts/ui/` |
| Áudio | `scripts/core/audio_manager.gd` |

## Documentação

[GDD](docs/GDD.md) · [Arquitetura](docs/ARCHITECTURE.md) · [Roteiro](docs/ROADMAP.md) ·
[Testes](docs/TESTS.md) · [Histórico](docs/CHANGELOG.md) · [Decisões pendentes](docs/PENDING_DECISIONS.md) ·
[Desempenho](docs/PERFORMANCE.md)
