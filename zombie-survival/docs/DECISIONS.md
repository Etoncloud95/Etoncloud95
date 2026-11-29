# Decisões provisórias e pendências de design

Regra do projeto: quando o documento de design não especifica algo, registramos aqui a
pendência, a solução provisória adotada e onde ela é configurada. Nada aqui é definitivo.

| ID | Tema | Situação | Solução provisória | Onde configurar |
|---|---|---|---|---|
| D-01 | Diferenças de atributos entre os 3 personagens | **Pendente (design)** | Todos com multiplicadores 1.0 (idênticos). Personagens diferem só no visual/descrição. | `data/characters.json` (`*_mult`) |
| D-02 | Regra exata de divisão de itens na morte (unidades, pilhas ou tipos) | **Pendente (design)** — sistema ainda não implementado (Etapa de morte) | Será implementada como estratégia selecionável (`per_unit`, `per_stack`, `per_type`), com padrão documentado no momento da implementação. | futuro `data/rules_normal.json` |
| D-03 | Equipamentos equipados participam do sorteio de perda? | **Pendente (design)** | Será flag configurável `include_equipped` (padrão provisório: `false`). | futuro `data/rules_normal.json` |
| D-04 | Nomes e descrições dos personagens | Provisório | Rafa (mecânico), Nina (socorrista), Theo (ex-escoteiro). | `localization/strings.csv` |
| D-05 | Equipamento inicial | Provisório | Faca + pistola com 12+24 balas, 2 bandagens, 1 água. Escopeta, machado e rifle são encontrados no mundo. | `data/starting_loadout.json` |
| D-06 | Tipos de zumbi do MVP | Provisório | Comuns: Andarilho, Corredor, Brutamontes. Especial: Gritador (grita e atrai outros pelo sistema de ruído). Chefe: Colosso (investidas). | `data/enemies.json` |
| D-07 | Melhorias corpo a corpo | Provisório | +dano por nível, até nível 6, custo em sucata crescente. A interface de melhoria ficará na base (Etapa de bases); a lógica já existe e é testada. | `data/weapons.json` |
| D-08 | Clima (chuva, neblina, tempestade) | Previsto para depois do MVP | `DayNightCycle` expõe `weather_fog` e `weather_light_mult` para um futuro módulo `WeatherSystem`. | `scripts/world/day_night_cycle.gd` |
| D-09 | Esquiva | Implementada | Disparo curto com invulnerabilidade (0,25 s) e custo de energia. | `data/balance.json > player.dodge_*` |
| D-10 | Modo Sobreviva | **Pendente (design)**: progressão, duração e condição de encerramento não definidas | Apenas a constante `Game.MODE_SURVIVE` e o botão (desativado) na tela inicial. As regras de morte serão separadas por modalidade. | `scripts/core/game_state.gd` |
| D-11 | Dispersão das armas de fogo | Decisão técnica | Padrão de leque **fixo** (determinístico), para respeitar "sem variação aleatória de dano". | `scripts/combat/weapon_controller.gd` |
| D-12 | Botão de corrida | Provisório | Alterna (liga/desliga) por padrão no celular; pode virar "segurar" nas configurações. | Configurações > "Botão de correr alterna" |
| D-13 | Ataque corpo a corpo sem energia | Provisório | Permitido com 50% do dano (evita travar o jogador). | `balance.json > player.melee_without_energy_damage_mult` |
| D-14 | Título do jogo | Provisório | "Vila da Última Luz" / "Last Light Village". | `localization/strings.csv` (`GAME_TITLE`) |
| D-15 | Renderizador | Decisão técnica | `GL Compatibility` (OpenGL ES 3 / WebGL2): maior compatibilidade com celulares modestos e com iOS. | `project.godot` |
| D-16 | Posição personalizada dos controles | Parcial | Já configuráveis: tamanho, opacidade, sensibilidade de câmera e de mira, força da assistência. Arrastar cada botão para outra posição: pendente (etapa de interface). | `scripts/ui/touch_controls.gd` |
| D-17 | Visão dos zumbis à noite | Provisório | Alcance de visão ×0,75 à noite (mas a população dobra). | `scripts/ai/zombie.gd` (`can_see`) |
