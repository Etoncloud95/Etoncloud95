# Histórico de alterações

## [0.3.0] — 2026-11-29 · Etapas 3 a 8
### Adicionado
- **Morte e recuperação:** `DeathSystem` com regras por modalidade (`data/rules_*.json`); divisão
  configurável (`per_unit`, `per_stack`, `per_type`, `include_equipped`); depósitos múltiplos que
  persistem; tela de recuperação item a item ou "pegar tudo"; renascimento na base.
- **Sessão e estado do mundo:** `Session`, `Progression`, `WorldState` (locais, regiões, bases, depósitos,
  coletáveis, missões, horário).
- **Base:** Abrigo do Posto com ativação por recursos, zona segura, armazém, descanso, loja, oficina
  (fabricação + melhorias corpo a corpo) e quadro de missões.
- **Progressão:** XP, níveis, moedas, bônus de atributos, habilidades Adrenalina e Olho de Águia.
- **Missões:** exploração, combate (Colosso; desbloqueia os Arredores do Leste) e horda com aviso,
  preparação, 3 ondas e defesa do gerador; recompensas.
- **Mundo:** 6 locais descobríveis, área leste bloqueada por barricada, mais coletáveis.
- **Interface:** minimapa, mapa completo, painéis de base, missões e recuperação, XP/nível/moedas no HUD,
  rastreador de missões, aviso de horda, tela de morte com o relatório de perdas, Continuar/Novo jogo,
  botões de toque reposicionáveis.
- **Salvamento:** `SaveSystem` versionado (gravação atômica, checksum, backup, quarentena de arquivos
  corrompidos, recusa de versões futuras, migrações), automático e manual.
- **Desempenho:** distância de desenho de árvores e rochas por perfil de qualidade.
- **CI:** `.github/workflows/godot-android.yml` roda os testes e exporta o APK de depuração;
  `export_presets.cfg` com Android e iOS.
- Testes: 90 automatizados (de 51 para 90).

## [0.2.0] — 2026-11-29 · Etapas 1 e 2
### Adicionado
- Projeto Godot 4.7 (GL Compatibility, paisagem, offline), autoloads, dados JSON, localização PT/EN.
- Personagens pixelados 2.5D (3 vistas, 8 animações), 3 personagens e tela de seleção.
- Movimento 360°, corrida, escalada, natação, esquiva, interação; câmera em terceira pessoa.
- Controles de toque, HUD, inventário, pausa, configurações.
- Armas (pistola, escopeta, rifle, faca, machado), mira assistida, munição, recarga, efeitos.
- Zumbis (3 comuns, Gritador, Colosso), IA com máquina de estados, navmesh, spawn dinâmico, pool, LOD.
- Ciclo dia/noite e região demonstrativa; áudio provisório sintetizado.
- 51 testes automatizados, rodada longa e capturas visuais.

## [0.1.0] — 2026-11-29
### Adicionado
- Ambiente Godot 4 na nuvem (`tools/godot-cloud/`), godot-mcp configurado no projeto.
