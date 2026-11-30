# Histórico de alterações

## [0.8.0] — 2026-11-30 · Objetivo final, casas e paisagem
### Adicionado (pedidos do usuário)
- **Objetivo final aleatório:** cada jogo sorteia um destino (Heliponto de Resgate, Antena de Rádio, Barco de
  Fuga, Comboio Militar, Bunker de Emergência, Posto Militar Avançado ou Sinalizador de Resgate), longe do
  início e diferente do jogo anterior. Aparece na história, como **ponto amarelo** no mapa e no minimapa
  (na borda quando está longe), no HUD e na seta guia (depois da base). Chegar lá **zera o jogo**: tela de
  vitória com tempo, nível e mortes; dá para continuar explorando.
- **Botão CORRER** próprio. O andar agora tem a velocidade da antiga corrida (7 m/s); a corrida nova é mais
  rápida (10 m/s) e gasta fôlego mais devagar (7/s em vez de 12/s).
- **Casas:** todas têm entrada (piso no nível do chão, porta aberta de 1,6 × 2,4 m) e móveis; visual com
  varanda coberta, venezianas, janelas tapadas com tábuas, alicerce de pedra, quinas, floreiras e chaminé.
- **Coletáveis em destaque:** ícone do item flutuando e anel amarelo pulsando no chão.
- **Mais objetos na paisagem:** postes com fios, placas, cones, barreiras, caixas de correio, sacos de lixo,
  caçambas, trator, poço, carrinho de mão, paletes, bancos, sacos de areia, fogueiras apagadas, pneus e papéis.
### Mudado
- **Esquiva não gasta fôlego.**
- **Munição:** começa com 100 balas de pistola (12 + 88) e toda munição encontrada vem com 50.
- **Chefe (Brutamontes):** cai com 15 tiros de pistola (vida 330).
- **Início:** passa por todas as 7 áreas antes de repetir uma.
### Corrigido
- Não dava para entrar na maioria das casas: o piso tinha 30 cm (o personagem não sobe degrau) e algumas
  tinham porta fechada.

## [0.7.0] — 2026-11-30 · Visual e primeiros minutos
### Adicionado (pedidos do usuário)
- **Correr para frente mostra as costas:** vistas de frente e de costas de verdade para os 3 personagens
  (costas de Clara e Toro pintadas; Marcos usa a da referência), com ciclos de andar e correr.
- **10 novos visuais de zumbi:** policial, médica, operário, fazendeiro, mulher de vestido, executivo,
  presidiário, corredor de agasalho, soldado e bombeiro, sorteados por tipo (`variants`).
- **Paisagem mais elaborada:** árvores com copas de folhas sombreadas, pinheiros em camadas, carvalho e
  bétula novos, samambaias, flores, pedras, tocos e troncos caídos; grama com touceiras e trevos; terra com
  pedrinhas; pedra em facetas; nuvens no céu.
- **Início em área diferente a cada jogo:** 7 áreas; evita as 4 últimas e fica a 60 m ou mais do início
  anterior. A história mostra o mapa inteiro e, no fim, dá zoom no local de início com o nome da área.
- **Seta até a Base Segura** com a distância, e **dicas** nos primeiros minutos.
- **Início calmo:** 2 minutos com bem menos zumbis e nenhum zumbi fixo perto do acidente.
- **Projéteis visíveis** (flecha, virote, pedra) com sons próprios; o dano acontece quando acertam.
- **Indicador da direção do dano** e **vibração** ao levar dano (desligável nas configurações).
- **Ícones pixel art** nos botões, na arma do HUD e no inventário.
### Corrigido
- Árvores apareciam e sumiam: a vegetação era cortada em blocos de 96 m. Agora cada planta some
  aos poucos com a distância, e a planta que tapa o personagem abre um buraco redondo em volta dele.
- Objetos agrupados por bloco também sumiam perto do jogador.

## [0.6.0] — 2026-11-30 · Melhorias da fase inicial
### Adicionado (pedidos do usuário)
- **Abertura:** cena de história com a ilustração do mapa (pode pular); vista aérea da região e descida da
  câmera até o jogador; o personagem se levanta entre os **destroços de um carro capotado** (fogo, fumaça,
  mochila com suprimentos). Cada novo jogo começa num local diferente, a 60 m ou mais do anterior.
- **Música e ambiente no menu** (provisórios).
- **Armas inatas infinitas:** Marcos taco + arco, Clara facão + besta, Toro chave inglesa + estilingue.
  Fora do inventário, nunca perdidas; mais fracas que as armas comuns.
- **Munição sempre visível** em destaque (∞ nas armas infinitas).
- **Mais saque:** 42 caixas sorteadas (suprimentos, equipamento, remédios) e itens deixados por zumbis.
- **Animações desenhadas** de Marcos, Clara e Toro a partir das folhas enviadas (sem agachar).
- **Reação a dano:** o personagem pisca em vermelho e recua (não cai) e a tela dá um clarão vermelho.
### Mudado
- **Controles enxutos:** saem MIRA, CORRER e RECARREGAR; o joystick na borda corre; USAR e HABIL. só
  aparecem quando servem.
- A faca saiu do equipamento inicial (agora é saque).
### Corrigido
- Animação de nado mostrava só uma fatia do personagem.

## [0.5.0] — 2026-11-29 · Otimização para celular
### Corrigido / otimizado (relato: "o jogo está fechando sozinho")
- Minimapa redesenhava ~600 formas a cada quadro (~450 chamadas de desenho): agora usa uma imagem
  pré-desenhada e atualiza ~15×/s.
- Geometria estática agrupada (`StaticBatcher`): 1.363 malhas → 174.
- Vegetação num atlas único com shader próprio: 49 lotes → 12 visíveis.
- Navmesh pré-calculado (`tools/bake_navmesh`), sons provisórios pré-gravados (`tools/bake_audio`):
  carregamento 885 → ~330 ms (no servidor) e sem picos de memória no aparelho.
- Qualidade "Automática" (baixa no celular), resolução 3D reduzida, FPS limitado, sombras mais baratas.
- Modo seguro após fechamento inesperado; tela de carregamento.

## [0.4.0] — 2026-11-29 · Direção de arte pixel art 2.5D e mundo do mapa
### Mudado (pedido do usuário: "não quero estilo Minecraft")
- **Personagens da arte de referência** (`assets/reference/personagens.jpg`): Marcos (O Sobrevivente),
  Clara (A Atiradora), Toro (O Combatente); Zumbi Comum, Zumbi Veloz e **O Brutamontes (chefe)**.
  Folhas de animação geradas por `tools/build_character_sheets.py` (8 animações × 3 vistas).
- **Cenário sem blocos:** terreno contínuo com relevo suave (rios, lago, colinas) e transições pontilhadas;
  texturas pintadas de 64 px; vegetação em sprites pixel art (pinheiros, árvores, arbustos, grama, plantação)
  com MultiMesh; casas com telhado de duas águas, celeiros, paliçada, torre de vigia, caixa d'água, silo,
  pontes, carros; água animada; montanhas e cidade ao fundo; brilho, correção de cor e vinheta.
- **Mundo no layout do mapa do usuário** (`assets/reference/mapa_do_mundo.jpg`): Planície Central com Base
  Segura Inicial (paliçada), fazendas abandonadas, subúrbios desertos, rios e canal com pontes, floresta de
  pinheiros, lago da Zona de Horda (chefe), Complexo Industrial bloqueado; Quarentena Militar e Cidade
  Arruinada bloqueadas como regiões futuras. O **mapa completo usa a ilustração**.
- Câmera mais alta ("diorama"), luz suave no personagem à noite, vegetação some perto da câmera.
### Corrigido
- Navegação: atualização síncrona do mapa/região de navegação (com o mapa maior, o navmesh ainda não estava
  disponível quando os zumbis surgiam); zumbis reaproveitados do pool recalculam o caminho; detecção de "preso".
- Desempenho: colisão do terreno com caixas mescladas nas áreas planas (1,8 ms com 30 zumbis perseguindo).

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
