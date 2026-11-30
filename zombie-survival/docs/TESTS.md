# Testes e resultados

Godot 4.7.2 · resultados de 2026-11-30.

## Como rodar

```bash
cd zombie-survival
godot --headless --import --path .
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn            # todos
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn -- test_ai  # filtro
```

`--fixed-fps 60` faz a física avançar o mais rápido possível, com passos de 1/60 s; o resultado é o mesmo
de 60 FPS reais.

## Resultado atual: 101 testes, 0 falhas

- No servidor da nuvem: cerca de 20 s (navmesh pré-calculado). A suíte de 51 testes rodou 5 vezes seguidas sem falhas
  intermitentes.
- No **CI do GitHub** (ambiente independente), workflow `godot-android.yml`: roda a mesma suíte a cada push.

| Suíte | Nº | O que cobre |
|---|---|---|
| `test_core` | 11 | 10+ visuais extras de zumbi com todas as animações, dados e regras configuráveis, armas inatas (2 por personagem, mais fracas que faca/pistola), localização PT/EN completa (toda chave usada no código existe nos dois idiomas), vida, energia, inventário e serialização, dia/noite, população dia × noite, sprites e animações, sons provisórios identificados |
| `test_player` | 17 | entra em todas as casas pela porta, andar 7 m/s × correr 10 m/s, esquiva sem fôlego, 100 balas no início, munição encontrada = 50, caixas de saque (quantidade, tipos, sorteio, reaparecimento, sem arma repetida), itens deixados por zumbis, movimento 360° relativo à câmera, giro automático da câmera, câmera não atravessa paredes, corrida/energia/recuperação, escada até o telhado, escalada de contêiner, natação, afogamento, saída pela rampa, esquiva invulnerável, coleta, reaparecimento, consumíveis, morte |
| `test_combat` | 11 | chefe cai com 15 tiros de pistola, flecha visível com dano só ao chegar, armas inatas infinitas (sem munição nem recarga, não perdidas na morte), dano fixo, determinismo da escopeta (sem aleatoriedade), recarga e reserva, mira automática (cone + linha de visão), ajuste manual e desligar a assistência, faca + melhoria, machado multi-alvo, troca de arma, tiro atrai zumbis |
| `test_ai` | 13 | início calmo (menos zumbis), visuais variados de zumbi, visão (cone, alcance, parede, proximidade), perseguição, audição, ataque, perder de vista → busca → patrulha, patrulha, navmesh contornando a casa, Gritador atrai outros, investida do chefe, dano alerta, surgimento dia × noite + pool + LOD, desempenho com 30 zumbis |
| `test_ui` | 9 | botão CORRER liga/desliga, objetivo final sorteado longe do início e diferente do anterior, chegar ao objetivo = vitória, passa por todas as áreas antes de repetir, seta até a base (some perto), dicas, indicador da direção do dano, ícones de todas as armas e itens, abertura (área diferente das últimas 4 e longe do anterior, pontos de início livres, sem controle durante a abertura, personagem se levanta, controle devolvido), cena de história (mapa inteiro e zoom no local de início) e música do menu, controles enxutos (corrida pelo joystick, USAR/HABIL. contextuais), telas inicial e de seleção, personagem escolhido chega ao jogo, HUD, botões de toque, joystick e arrasto, inventário/pausa/configurações/idioma, aviso de interação, tela de morte, reposicionar botões |
| `test_survival` | 10 | divisão por unidade/pilha/tipo, conservação de itens, sorteio varia entre mortes, `include_equipped`, Sobreviva perde tudo, **3 mortes sucessivas = 3 depósitos**, recuperação item a item e total, depósito antigo recuperável após nova morte, renascer na base, morte processada uma vez |
| `test_base` | 14 | arma inata não vai para o armazém, ativação com recursos, interação abre o menu, armazém, descanso, loja (compra/venda), fabricação, melhoria só corpo a corpo, XP/níveis/bônus, XP e moedas por abate, XP por descoberta (uma vez), habilidades por nível, barricada abre ao desbloquear a região, qualidade (sombras e distância de desenho), otimizações móveis (agrupamento, navmesh pré-calculado igual a um cálculo novo, áudio pré-gravado), qualidade automática e modo seguro |
| `test_missions` | 6 | disponibilidade, exploração com recompensas, combate (chefe + abates) desbloqueia região, **horda completa** (aviso, preparação, 3 ondas, conclusão), zumbis da horda atacam o gerador e a missão falha/pode repetir, recompensas no mesmo personagem |
| `test_save` | 10 | **progresso completo persiste após "fechar e reabrir"**, depósitos persistem, salvamento automático (tempo e eventos), backup ao corromper (arquivo preservado), checksum detecta alteração, versão futura recusada sem tocar no arquivo, migração de versão antiga, novo jogo arquiva o save anterior, nenhum código de rede |

## Outras verificações

| Verificação | Resultado |
|---|---|
| `tools/check_scripts.gd`: todos os scripts compilam | 68/68 |
| Clone limpo: importar e abrir a tela inicial | sem erros |
| `tests/soak_run.tscn`: 90 s de jogo real com um bot (dia completo em 40 s, morte e renascimento) | sem erros; 2 noites, até 22 zumbis, abates, pool, XP, moedas, depósito e save gravado |
| `tests/visual_capture.tscn` (Xvfb + OpenGL): 11 capturas do mundo novo | ver `docs/screenshots/` |
| CI: exportação Android (APK de depuração) | ✅ `zombie-survival-debug.apk`, 57,8 MB, pacote `com.etoncloud95.lastlightvillage`, Android 7.0+ (SDK 24), `arm64-v8a` + `armeabi-v7a`, assinado (debug) |
| CI: o APK não pede `INTERNET` (aapt) | ✅ |

## Critérios de aceitação do MVP (seção 29)

| # | Critério | Situação | Evidência |
|---|---|---|---|
| 1 | Projeto abre sem erros no Godot | ✅ | clone limpo: importação e execução sem erros; CI importa sem erros |
| 2 | Jogador consegue iniciar uma partida | ✅ | `test_ui.test_character_choice_reaches_player`, soak run |
| 3 | Três personagens selecionáveis | ✅ | `test_core.test_config_loads_all_data`, `test_ui.test_title_and_character_select_build` |
| 4 | Movimentação e câmera funcionam | ✅ | `test_player` (movimento, 360°, giro automático, paredes) |
| 5 | Controles móveis utilizáveis | 🟡 | lógica testada (`test_ui`: botões, joystick, arrasto, reposicionar) e capturas; **falta confirmar o toque num celular real** |
| 6 | Combater e eliminar zumbis | ✅ | `test_combat.test_pistol_kills_walker_with_fixed_damage` e outros |
| 7 | Zumbis detectam e perseguem | ✅ | `test_ai.test_sees_and_chases_player`, `test_navigation_goes_around_obstacle` |
| 8 | Coleta e inventário funcionam | ✅ | `test_player.test_interact_with_pickup`, `test_ui.test_inventory_pause_and_settings_menus` |
| 9 | Vida e energia funcionam | ✅ | `test_core` (componentes), `test_player` (corrida, natação, consumíveis) |
| 10 | Morte cria locais de recuperação | ✅ | `test_survival.test_recover_items_from_deposit` |
| 11 | Mortes sucessivas preservam locais anteriores | ✅ | `test_survival.test_successive_deaths_keep_previous_deposits`, `test_recover_old_deposit_after_new_death` |
| 12 | Jogador consegue recuperar itens | ✅ | `test_survival.test_recover_items_from_deposit` |
| 13 | Base ativada e utilizada | ✅ | `test_base` (ativação, armazém, descanso, loja, oficina) |
| 14 | Progressão funciona | ✅ | `test_base.test_xp_levels_coins_and_stat_bonus`, `test_kill_gives_xp_and_coins`, `test_skill_unlocks_by_level_and_works` |
| 15 | Missões podem ser concluídas | ✅ | `test_missions` (exploração, combate) |
| 16 | Missão de horda funciona | ✅ | `test_missions.test_horde_mission_full_flow`, `test_horde_zombies_target_generator_and_failure` |
| 17 | Salvamento automático funciona | ✅ | `test_save.test_autosave_runs`, `test_autosave_on_key_events` |
| 18 | Salvamento manual funciona | ✅ | `test_save.test_full_progress_persists_after_reopen` |
| 19 | Progresso persiste após fechar e reabrir | ✅ | `test_save.test_full_progress_persists_after_reopen` (descarta mundo e sessão, carrega do disco). 🟡 No celular, confirmar com o app sendo encerrado de verdade |
| 20 | Funciona sem internet | ✅ | `test_save.test_offline_no_network_code`; APK sem permissão `INTERNET` (CI) |
| 21 | Interface em paisagem | ✅ | `project.godot` (orientação paisagem por sensor), capturas 1280×720 |
| 22 | Projeto organizado e documentado | ✅ | `README.md`, `docs/` (GDD, arquitetura, roteiro, testes, histórico, pendências, desempenho) |
| 23 | Sem erros críticos conhecidos no ciclo principal | ✅ | suíte, soak run e clone limpo sem erros. Limitações conhecidas abaixo |

**Conclusão:** 21 critérios atendidos com evidência automatizada. Os critérios 5 e 19 dependem de um teste
manual num aparelho (instalar o APK do CI), que não pode ser feito neste ambiente.

## CI (GitHub Actions)

Workflow `.github/workflows/godot-android.yml`, disparado em cada push que altera `zombie-survival/`:

1. baixa o Godot 4.7.2 e os modelos de exportação (com cache);
2. importa o projeto;
3. roda os testes e falha se algum falhar;
4. exporta `zombie-survival-debug.apk` (arm64-v8a + armeabi-v7a);
5. confirma com `aapt` que o APK **não** pede `android.permission.INTERNET`;
6. publica o APK na Release **zumbi-apk-teste** (`ApocalipseZumbi.apk`), baixável pelo celular.

Última execução: run 46219944081 (commit `12ae19d`). Testes 90/90 em 13,2 s, exportação OK, verificação de
permissões OK, artefato `zombie-survival-debug-apk` disponível na aba Actions.

## Limitações conhecidas

- Arte e sons provisórios (gerados em código).
- No servidor sem tela, o roteamento real dos eventos de toque não pode ser simulado; a lógica dos controles
  é testada diretamente.
- A investida do chefe pode empurrar o jogador contra obstáculos (sem tratamento especial; não causou
  problemas nos testes).
- Grupos humanos e carregamento por setores ainda não existem (ver `ROADMAP.md`).
- Exportação iOS exige macOS/Xcode (só o preset está pronto).
