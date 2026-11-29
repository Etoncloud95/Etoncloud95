# Desempenho: perfis de referência e metas

## Perfis de aparelho (Android primeiro; iOS equivalente)

| Perfil | Referência de hardware | Exemplos | Qualidade padrão |
|---|---|---|---|
| **Baixo** | 3 GB RAM, GPU classe Mali-G52 / Adreno 610, OpenGL ES 3.0 | Galaxy A12/A13, Redmi 9/10, Moto G20 | `low` |
| **Médio** | 4–6 GB RAM, Adreno 618–642 / Mali-G57–G68 | Galaxy A34/A54, Moto G54, Redmi Note 12 | `medium` |
| **Alto** | 8 GB+, Snapdragon 8 Gen 1+ / Dimensity 9000+; iPhone 12+ | Galaxy S22+, Pixel 7+ | `high` |

## Metas (critério para considerar o MVP pronto)

| Métrica | Baixo | Médio | Alto |
|---|---|---|---|
| FPS estável (1% low) | 30 (≥ 27) | 60 (≥ 50) | 60 (≥ 55) |
| Zumbis simultâneos ativos | 20 | 30 | 40 |
| Tempo de CPU da lógica (física + IA) por quadro | ≤ 8 ms | ≤ 6 ms | ≤ 4 ms |
| Memória do processo | ≤ 500 MB | ≤ 700 MB | ≤ 900 MB |
| Tempo de carregamento da região | ≤ 8 s | ≤ 5 s | ≤ 3 s |
| Tamanho do APK | ≤ 150 MB | | |

## Otimizações para celular (v0.5.0, após relato de "o jogo fecha sozinho")

| Medição (servidor, render por software, perfil baixo, cena com HUD) | Antes | Depois |
|---|---|---|
| Chamadas de desenho por quadro | ~600 | **~120–170** (o minimapa sozinho custava ~450) |
| MeshInstance3D no cenário | 1.363 | **174** (agrupamento por material e bloco) |
| Lotes de vegetação | 49 | **12 visíveis** (atlas único + MultiMesh por bloco de 96 m) |
| Carregamento do mundo | 885 ms | **~330 ms** (navmesh pré-calculado, sons pré-gravados) |
| Navmesh calculado no aparelho | sim (pico de CPU/memória) | **não** (`data/navmesh_central.res`) |
| Síntese de áudio ao abrir | ~215 ms | **0** (`assets/sounds/placeholder/*.wav`) |

- **Qualidade automática:** "baixa" no celular (sem sombras, sem brilho, resolução 3D 70%,
  menos grama, 60 m de distância), "média" no PC. FPS limitado a 60.
- **Modo seguro:** se a sessão anterior terminou de forma inesperada (marca `user://running.flag`
  presente ao abrir), o jogo volta sozinho para "baixa" e avisa.
- **Tela de carregamento** antes da montagem do mundo.
- **Minimapa** desenhado uma vez numa imagem; atualiza os marcadores ~15×/s.

## Medições feitas até agora

Ambiente: servidor na nuvem (CPU x86, **sem GPU**), Godot 4.7.2 headless.
Mede apenas a **lógica** (física, IA, navegação) — a renderização só pode ser medida em aparelho.

| Teste | Resultado |
|---|---|
| 30 zumbis perseguindo o jogador (`test_ai.test_performance_30_zombies_chasing`) | **1,8 ms/quadro** de física no mapa novo (meta do perfil alto: ≤ 4 ms) |
| Rodada longa de 90 s, com até 22 zumbis à noite, morte e renascimento (`tests/soak_run.tscn`) | sem erros; em 60 FPS fixos, roda em ~12 s de tempo real |
| Suíte completa (90 testes; a maioria monta a região inteira: terreno, vegetação, navmesh) | ~41 s no servidor |

**Pendente:** medir FPS/memória em aparelhos reais dos três perfis (requer build Android — etapa de exportação).

## Otimizações já implementadas

- Pool de zumbis (reaproveita objetos em vez de criar/destruir).
- LOD de IA: zumbis além de 35 m pensam a cada 0,5 s (perto: 0,1 s) e não animam.
- Zumbis distantes (> 70 m) que não estão perseguindo são reciclados.
- SpriteFrames compartilhado por tipo de zumbi (cache) — memória de textura constante.
- Texturas de cenário 16×16 com filtro "nearest" (memória mínima).
- Renderizador GL Compatibility; MSAA desligado; sombras desligadas no perfil `low`.
- Neblina limita a distância de visão útil; câmera com `far = 160 m`.
- Distância de desenho de objetos por perfil: baixo 60 m, médio 90 m, alto 130 m.
- Vegetação em **MultiMesh por bloco de 48 m** (uma chamada de desenho por tipo e bloco) com corte por
  distância; quantidade de tufos de grama por perfil (700 / 1500 / 2600).
- Colisão do terreno: áreas planas em **caixas mescladas** (cápsula × caixa é barato) e malha só no relevo.
  Com o `HeightMapShape3D` o custo era 8,5 ms com 30 zumbis; com as caixas, 1,8 ms.
- Texturas de 64 px sem compressão com perda (pixel art nítido) — memória pequena; sprites de personagem
  em folhas compartilhadas.

## Ainda não implementado (planejado)

- Carregamento por setores (o MVP tem uma única região; D-26).
- Detecção automática do perfil do aparelho (hoje o jogador escolhe a qualidade, que controla sombras e
  distância de desenho).
- Limite de partículas configurável por perfil.
