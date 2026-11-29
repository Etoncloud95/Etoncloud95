# Registro de desenvolvimento

Atualizado em: 2026-11-29 · Godot 4.7.2 · Etapas concluídas: **1 (estrutura e protótipo)** e **2 (combate)**.

Legenda: ✅ implementado e testado · 🟡 parcial · ⏳ pendente (etapa futura) · ❓ aguarda decisão de design (ver `DECISIONS.md`)

## Testes

`godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn`
→ **51 testes, 0 falhas**. Rodado 5 vezes seguidas sem falhas; cerca de 10 s por rodada.

| Suíte | Testes | Cobre |
|---|---|---|
| `test_core` | 11 | dados, localização PT/EN completa, vida, energia, inventário, dia/noite, população, sprites, áudio |
| `test_player` | 14 | movimento 360° relativo à câmera, giro automático da câmera, câmera não atravessa paredes, corrida/energia, escada até o telhado, escalada de contêiner, natação, afogamento, saída pela rampa, esquiva, coleta, reaparecimento, consumíveis, morte |
| `test_combat` | 9 | dano fixo da pistola, determinismo da escopeta, recarga/munição, mira automática (cone + linha de visão), ajuste manual de mira, faca + melhoria, machado multi-alvo, troca de arma, tiro atrai zumbis |
| `test_ai` | 12 | visão (cone, alcance, parede, proximidade), perseguição, audição, ataque, perder de vista → busca → patrulha, patrulha, navegação contornando a casa, Gritador atrai outros, investida do chefe, dano alerta, surgimento dia×noite + pool + LOD, desempenho com 30 zumbis |
| `test_ui` | 5 | telas, personagem escolhido, HUD, botões de toque/joystick/arrasto, inventário/pausa/configurações/idioma, aviso de interação, tela de morte |

Outras verificações:
- `tests/soak_run.tscn`: 90 s de jogo real com um "bot" andando e atirando, dia completo em 40 s.
  Duas noites, população máxima de 22, 9 zumbis abatidos, objetos reaproveitados pelo pool, **0 erros**.
- `tests/visual_capture.tscn` (via Xvfb): capturas de dia, entardecer, noite, combate, lago, chefe e
  inventário. Ver `docs/screenshots/`.
- Desempenho da lógica: **2,2 ms por quadro de física com 30 zumbis perseguindo** (CPU do servidor, sem GPU).

## Situação por sistema

| Sistema | Situação | Observações |
|---|---|---|
| Estrutura do projeto, pastas, autoloads | ✅ | ver `ARCHITECTURE.md` |
| Dados de balanceamento centralizados (JSON) | ✅ | `data/` |
| Personagem pixelado 2.5D em mundo 3D | ✅ | 3 vistas; parado, andar, correr, atacar, dano, morte, escalar, nadar (arte provisória) |
| Movimento 360°, caminhada, corrida | ✅ | relativo à câmera |
| Escalada | ✅ | escada da casa, lateral do contêiner (`ClimbArea`) |
| Natação | ✅ | lago com rampa; gasta energia; afoga sem energia |
| Esquiva | ✅ | invulnerável por 0,25 s; gasta energia |
| Interação | ✅ | aviso na tela, botão USAR destacado |
| Câmera 3ª pessoa | ✅ | atrás do personagem, giro automático, SpringArm, tremor de câmera |
| Controles mobile | ✅ | joystick flutuante, 8 botões de ação, MOCHILA, pausa, arrasto para câmera ou mira. 🟡 Mover botões de lugar: pendente (D-16) |
| Vida e energia | ✅ | recuperação natural; comida e água |
| Armas de fogo (pistola, escopeta, rifle) | ✅ | atributos fixos, munição, recarga, traçante, clarão, som |
| Corpo a corpo (faca, machado) | ✅ | arco de acerto, multi-alvo (machado), custo de energia; melhorias (lógica pronta; interface na base) |
| Mira automática ajustável | ✅ | cone + linha de visão, marcador na tela, ajuste por arrasto, intensidade configurável |
| Zumbis: 3 comuns + especial + chefe | ✅ | Andarilho, Corredor, Brutamontes, Gritador, Colosso |
| IA (máquina de estados) | ✅ | patrulha, visão, audição, perseguição, ataque, busca, retorno; navmesh |
| Surgimento dinâmico + noite mais perigosa | ✅ | 10 zumbis de dia e 22 à noite (limite máximo de 40); pool; LOD |
| Ciclo dia/noite | ✅ | luz, céu, neblina, postes e lanterna à noite, música própria |
| Coleta de recursos | ✅ | itens limitados e renováveis; caixas e carros para vasculhar |
| Inventário (interface) | ✅ | listar, descrever, usar, equipar |
| Localização PT-BR / EN | ✅ | 112 chaves; troca nas configurações |
| Áudio | 🟡 | sistema completo com volumes separados; **sons e música provisórios sintetizados** |
| Configurações | ✅ | idioma, volumes, sensibilidades, assistência de mira, tamanho/opacidade dos botões, corrida alternada, qualidade |
| Tela de morte | 🟡 | hoje só reinicia; perda e recuperação de itens na próxima etapa |
| Morte e perda de itens (modo normal) | ⏳❓ | D-02 e D-03 aguardam definição |
| Salvamento (automático e manual, versionado, à prova de corrupção) | ⏳ | as configurações já salvam com gravação atômica |
| Progressão (XP, níveis, moedas, habilidades) | ⏳ | XP e moedas já estão nos dados dos zumbis; botão HABIL. aparece bloqueado |
| Bases (ativação, armazenamento, cura, loja) | ⏳ | |
| Fabricação | ⏳ | materiais (pólvora, químicos, tecido, sucata) já existem como itens |
| Missões (exploração, combate, horda) | ⏳ | |
| Minimapa e mapa completo | ⏳ | |
| Grupos humanos (amigável/hostil) | ⏳ | |
| Carregamento por setores | ⏳ | o MVP tem uma única região |
| Modo Sobreviva | ⏳❓ | D-10 |
| Build Android (APK) | ⏳ | requer modelos de exportação e Android SDK (ver abaixo) |
| Medições em aparelhos reais | ⏳ | metas em `PERFORMANCE.md` |

## Limitações conhecidas

- **Arte e áudio provisórios:** gerados em código e identificados como tal. Os pontos de substituição estão em `ARCHITECTURE.md`.
- **Toque em aparelho real:** a lógica dos controles é testada, mas o caminho completo do evento de toque
  (sistema → janela) não pode ser simulado no servidor sem tela. Precisa ser conferido num celular.
- **A física da investida do chefe pode empurrar o jogador para dentro de objetos.** Não aconteceu nos
  testes, mas não há proteção específica.
- **Na janela do servidor sem tela, a viewport tem 1280×1280.** Isso só afeta os testes; num celular é a
  resolução real em paisagem.

## Próximas etapas (ordem proposta)

3. Sobrevivência completa: morte com perda e recuperação de itens (após decisão D-02/D-03), salvamento versionado.
4. Progressão: XP, níveis, moedas, habilidades simples.
5. Base ativável: armazenamento, cura, loja, melhoria de armas corpo a corpo; fabricação.
6. Missões: exploração, combate e horda (com aviso e preparação).
7. Interface: minimapa, mapa completo, telas de missão e de recuperação; reposicionar controles.
8. Exportação Android e medições nos perfis de aparelho.
