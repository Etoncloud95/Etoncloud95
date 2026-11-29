# Decisões pendentes e soluções provisórias

Regra do projeto: quando o documento de design não especifica algo, registramos aqui a
pendência, a solução provisória adotada e onde ela é configurada. Nada aqui é definitivo.

| ID | Tema | Situação | Solução provisória | Onde configurar |
|---|---|---|---|---|
| D-01 | Diferenças de atributos entre os 3 personagens | **Pendente (design)** | Todos com multiplicadores 1.0 (idênticos). Personagens diferem só no visual/descrição. | `data/characters.json` (`*_mult`) |
| D-02 | Regra exata de divisão de itens na morte (unidades, pilhas ou tipos) | **Pendente (design)** — as três opções estão implementadas e testadas | Padrão provisório `per_unit`: metade das unidades de cada pilha, com arredondamento sorteado em pilhas ímpares; armas contam como unidades. Alternativas: `per_stack` (metade das pilhas inteiras) e `per_type` (metade das categorias). | `data/rules_normal.json > death.split_strategy` |
| D-03 | Equipamentos equipados participam do sorteio de perda? | **Pendente (design)** | `include_equipped = false`: a arma equipada nunca é perdida. Com `true`, ela entra no sorteio e outra arma é equipada. | `data/rules_normal.json > death.include_equipped` |
| D-18 | Moedas na morte | Provisório | Modo normal: nenhuma moeda perdida (`coins_lost_fraction = 0`). Modo Sobreviva: todas. | `data/rules_*.json` |
| D-19 | Depósitos de morte expiram? | Provisório | Não expiram: ficam até serem esvaziados, conforme a seção 15. | `scripts/death/death_deposit.gd` |
| D-20 | Onde renascer | Provisório | Na base ativa mais próxima; sem base, no ponto inicial da região. Vida e energia cheias. | `data/rules_*.json > respawn_*` |
| D-21 | Curva de XP e bônus por nível | Provisório | XP para o próximo nível = 100 × nível^1,4; por nível: +6% vida, +4% dano, +4% precisão, +1,5% velocidade; nível máximo 20. | `data/progression.json` |
| D-22 | Habilidades | Provisório | Nível 3: Adrenalina (ativa, botão HABIL.: +35% velocidade, +50% corpo a corpo por 6 s, 30 de energia, recarga de 30 s). Nível 5: Olho de Águia (passiva: +25% alcance da mira). | `data/progression.json > skills` |
| D-23 | Custo de ativação, loja, receitas | Provisório | Ativar a Base Segura: 6 sucata + 2 tecido. Preços e receitas nos dados. | `data/bases.json`, `data/recipes.json` |
| D-24 | Missão de horda: falha | Provisório | Falha se o gerador for destruído ou o jogador morrer; a missão volta a ficar disponível para repetir. | `data/missions.json`, `scripts/missions/mission_system.gd` |
| D-25 | Grupos humanos (amigável e hostil) | **Não implementado** (opcional no MVP: "se couber") | Priorizamos os sistemas fundamentais. A loja da base cumpre o papel de comércio. Próximo ciclo: NPC comerciante e bando hostil reutilizando a IA dos zumbis com armas. | — |
| D-26 | Carregamento por setores | **Não implementado** (o MVP tem uma única região) | O estado do mundo já é separado da cena (`WorldState`), base para carregar setores sem perder estado. Hoje: distância de desenho por qualidade, vegetação em blocos com corte por distância, LOD de IA, reciclagem de zumbis distantes. Regiões vizinhas do mapa (Quarentena, Cidade, etc.) entram como setores futuros. | `scripts/progression/world_state.gd` |
| D-04 | Personagens | **Definido pelo usuário** (arte de referência) | Marcos (O Sobrevivente), Clara (A Atiradora), Toro (O Combatente). Descrições curtas provisórias. Atributos seguem iguais (D-01). | `data/characters.json`, `assets/reference/personagens.jpg` |
| D-27 | Vistas ausentes na arte de referência | Provisório | Costas de Clara, Toro, zumbis e Brutamontes **derivadas automaticamente** (espelho + nuca no lugar do rosto). Animações são deformações do sprite estático. Substituir por arte final quando houver. | `tools/build_character_sheets.py` |
| D-28 | Zumbi comum "pesado" e inimigo especial | Provisório | A referência tem 3 zumbis (Comum, Veloz, Brutamontes-chefe). O MVP pede 3 comuns + 1 especial: **Zumbi Robusto** e **Gritador** são variações de cor/proporção do Zumbi Comum. | `data/enemies.json` |
| D-29 | Armas nos sprites × armas do jogo | Provisório | Os sprites mostram taco (Marcos), besta (Clara) e chaves (Toro); o equipamento inicial segue igual para todos (pistola + faca). Arma inicial por personagem seria diferença de balanceamento (D-01). | `data/starting_loadout.json` |
| D-30 | Escala do mapa ilustrado | Provisório | A Planície Central (≈225×270 m) corresponde à área central da ilustração; os marcadores no mapa completo são aproximados (o desenho é artístico). | `scripts/ui/map_view.gd` |
| D-05 | Equipamento inicial | Provisório | Faca + pistola com 12+24 balas, 2 bandagens, 1 água. Escopeta, machado e rifle são encontrados no mundo. | `data/starting_loadout.json` |
| D-06 | Tipos de zumbi do MVP | Provisório | Comuns: Zumbi Comum, Zumbi Veloz, Zumbi Robusto. Especial: Gritador (grita e atrai outros pelo sistema de ruído). Chefe: O Brutamontes (investidas). Ver D-28. | `data/enemies.json` |
| D-07 | Melhorias corpo a corpo | Provisório | +dano por nível, até o nível 6, com custo crescente em sucata; feitas na oficina da base. | `data/weapons.json` |
| D-08 | Clima (chuva, neblina, tempestade) | Previsto para depois do MVP | `DayNightCycle` expõe `weather_fog` e `weather_light_mult` para um futuro módulo `WeatherSystem`. | `scripts/world/day_night_cycle.gd` |
| D-09 | Esquiva | Implementada | Disparo curto com invulnerabilidade (0,25 s) e custo de energia. | `data/balance.json > player.dodge_*` |
| D-10 | Modo Sobreviva | **Pendente (design)**: progressão, duração e condição de encerramento não definidas | Arquitetura pronta: regras próprias em `data/rules_survive.json`, com perda total na morte implementada e testada. Provisório: renasce com o equipamento inicial. O botão do modo segue desativado na tela inicial até as regras serem definidas. | `data/rules_survive.json`, `scripts/core/session.gd` |
| D-11 | Dispersão das armas de fogo | Decisão técnica | Padrão de leque **fixo** (determinístico), para respeitar "sem variação aleatória de dano". | `scripts/combat/weapon_controller.gd` |
| D-12 | Botão de corrida | Provisório | Alterna (liga/desliga) por padrão no celular; pode virar "segurar" nas configurações. | Configurações > "Botão de correr alterna" |
| D-13 | Ataque corpo a corpo sem energia | Provisório | Permitido com 50% do dano (evita travar o jogador). | `balance.json > player.melee_without_energy_damage_mult` |
| D-14 | Título do jogo | Provisório | "Apocalipse Zumbi: Última Luz" (inspirado no título do mapa). | `localization/strings.csv` (`GAME_TITLE`) |
| D-15 | Renderizador | Decisão técnica | `GL Compatibility` (OpenGL ES 3 / WebGL2): maior compatibilidade com celulares modestos e com iOS. | `project.godot` |
| D-16 | Posição personalizada dos controles | Implementado | Tamanho, opacidade, sensibilidades, força da assistência e **posição de cada botão** (Pausa > Posicionar botões). | `scripts/ui/touch_controls.gd` |
| D-17 | Visão dos zumbis à noite | Provisório | Alcance de visão ×0,75 à noite (mas a população dobra). | `scripts/ai/zombie.gd` (`can_see`) |
