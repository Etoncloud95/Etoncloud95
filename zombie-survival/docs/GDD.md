# GDD: Apocalipse Zumbi: Última Luz (título provisório)

Documento de design do jogo. Ele reflete o que está **implementado**; o que ainda depende de decisão está em
[`PENDING_DECISIONS.md`](PENDING_DECISIONS.md). Os números ficam em `data/*.json`, não aqui.

## 1. Conceito

Jogo mobile (Android primeiro, iOS preparado) de sobrevivência zumbi em terceira pessoa, num mundo 3D com
personagens pixelados em estilo 2.5D. O foco do ciclo inicial é **sobreviver, explorar e ficar mais forte**:
sem campanha narrativa extensa e sem história sobre a cura. Funciona 100% offline; não tem multiplayer,
anúncios nem monetização.

Pilares: tensão (noite, hordas, perda de itens), diversão (combate arcade com mira assistida) e casualidade
(sessões curtas, salvamento automático, controles simples).

## 2. Ciclo principal

**Como zerar:** cada jogo sorteia um **objetivo final** (heliponto, antena, barco, comboio, bunker, posto
militar ou sinalizador), marcado com ponto amarelo no mapa. Chegar até ele vence o jogo.


```
explorar → coletar recursos → combater zumbis (XP, moedas) → ativar/usar a base
   ↑            (loja, armazém, oficina, descanso)                          │
   └── missões (exploração, combate, horda) → recompensas e desbloqueios ◄──┘
morrer (modo normal) → metade dos itens fica num ponto de recuperação → voltar para buscar
```

## 3. Personagens

Arte definida pelo usuário em `assets/reference/personagens.jpg`.

| Personagem | Título | Visual | Armas inatas (infinitas) |
|---|---|---|---|
| **Marcos** | O Sobrevivente | jaqueta vermelha, mochila, taco de beisebol | taco + arco |
| **Clara** | A Atiradora | jaqueta verde, boné, besta e aljava | facão + besta |
| **Toro** | O Combatente | máscara de solda, regata, chaves inglesas | chave inglesa + estilingue |

- Os três estão disponíveis desde o início e são escolhidos numa tela própria.
- **Atributos idênticos por enquanto** (D-01); os títulos sugerem papéis para um balanceamento futuro.
- Animações **desenhadas** (folhas enviadas pelo usuário em `assets/reference/anim_*.jpg`): parado, andar,
  correr, queda e ataque (vista de lado). Frente e costas com ciclos próprios (D-39): correndo para frente
  o personagem fica de costas para a câmera. Levantar (abertura) é a queda ao contrário.
  Escalar e nadar continuam provisórias. **Não há agachar.**
- Ao levar dano o personagem **pisca em vermelho e recua** (não cai), e a tela dá um clarão vermelho.
- Movimento em 360° relativo à câmera, além de corrida, escalada (torre de vigia, caixa d'água, contêineres),
  natação (rios e lago), esquiva e interação.

## 4. Câmera e controles

- Terceira pessoa atrás do personagem. Gira sozinha conforme o movimento, não atravessa paredes
  (SpringArm) e treme com tiros e dano.
- Paisagem. **Controles enxutos (D-31):** joystick flutuante à esquerda (empurrado até a borda = correr);
  à direita ATACAR, ESQUIVA e TROCA; USAR só aparece perto de algo interagível e HABIL. só depois de
  desbloquear a habilidade; no topo MAPA, MOCHILA e pausa. Mira automática; arrastar no lado direito gira a
  câmera ou, com ATACAR pressionado, ajusta a mira. Recarga automática.
- Dá para configurar o tamanho, a opacidade, as sensibilidades, a força da assistência de mira, a corrida
  alternada ou segurada e a **posição de cada botão**.

## 5. Vida, energia e sobrevivência

- **Vida:** cai com dano; volta com bandagens, kit médico, comida e descanso na base. Afogamento: perde vida
  na água quando a energia acaba.
- **Energia:** gasta por correr, nadar, escalar, esquivar, atacar corpo a corpo e usar habilidades. Volta
  sozinha após um intervalo sem gasto, com comida e água e com o descanso na base.
- Não há simulação de fome ou sede, de propósito.

## 6. Combate

- Armas de fogo (pistola, escopeta, rifle): atributos **fixos** por tipo, sem raridade nem dano aleatório.
  A escopeta tem um leque de chumbos fixo. Usam munição e recarga; o carregador vazio recarrega
  automaticamente.
- Corpo a corpo (faca, machado): o machado atinge até 3 inimigos; **só essas armas recebem melhorias**,
  feitas na oficina.
- **Armas inatas:** cada personagem começa com uma corpo a corpo e uma à distância de munição infinita
  (arco, besta ou estilingue). Não ocupam o inventário, não são perdidas nem guardadas e são mais fracas
  que faca e pistola (D-32). A corpo a corpo inata pode ser melhorada.
- **Munição em destaque** no centro-baixo da tela (∞ nas armas infinitas; vermelho quando está acabando).
- Mira automática: escolhe um alvo dentro de um cone, com linha de visão livre, e mostra um marcador na
  tela. O ajuste manual (arrasto) gira o cone; a força é configurável e pode ser desligada.
- Feedback: traçante, clarão, sangue, tremor de câmera e sons (provisórios).
- O ruído dos tiros atrai zumbis.

## 7. Inimigos

| Tipo | Papel | Arte |
|---|---|---|
| Zumbi Comum | comum, equilibrado | referência |
| Zumbi Veloz | comum, rápido e frágil | referência |
| Zumbi Robusto | comum, lento, resistente | variação do Comum (D-28) |
| Gritador (especial) | ao ver o jogador, grita e atrai os zumbis próximos | variação do Comum (D-28) |
| **O Brutamontes** (chefe) | muita vida, faz investidas; ronda o lago da Zona de Horda | referência |

- A IA é uma máquina de estados: patrulha → investiga ruído → persegue → ataca → procura → volta a
  patrulhar. Na horda, ataca o gerador da base. Navega pelo navmesh (contorna muros e entra pelos portões).
- Percepção: visão (alcance, cone e paredes bloqueiam; reduzida à noite) e audição.
- Surgimento dinâmico: ~10 zumbis de dia e ~22 à noite (limite de 40), fora da visão da câmera e nunca
  dentro da zona segura da base. Há pool de objetos e LOD de IA.

## 8. Mundo

**Zumbis:** 15 visuais (comum: original, policial, médica, operário, fazendeiro, mulher, executivo,
presidiário; veloz: original, corredor, soldado; robusto: original, bombeiro; gritador; chefe), sorteados
por tipo (D-37).

Layout do **mapa do usuário** (`assets/reference/mapa_do_mundo.jpg`). A região explorável do MVP é a
**Planície Central**:

- **Base Segura Inicial** no centro: paliçada com portões ao norte e ao sul, casa segura acessível, barracas,
  torre de vigia (com escada), fogueira e o gerador, que é o núcleo da base.
- **Estradas** leste-oeste e norte-sul se cruzando ao sul da base, com carros abandonados (congestionamento).
- **Fazendas Abandonadas** a noroeste e a nordeste: celeiros, casas, caixa d'água (escalável), silo,
  plantações, feno.
- **Subúrbios Desertos** a sudoeste e a sudeste: ruas com casas de telhado de duas águas (uma acessível) e o
  pátio de contêineres (escalável).
- **Rio** a oeste e ao sul e **canal** a leste, todos nadáveis, com **pontes**.
- **Floresta de pinheiros** ao norte (com colinas e neve no extremo norte) e **lago** a nordeste, que é a
  **Zona de Horda** onde ronda o Brutamontes.
- **Complexo Industrial**, do outro lado da ponte sul: bloqueado por barricada até concluir a missão do
  Brutamontes.
- **Zona de Quarentena Militar** (ponte oeste) e **Cidade Arruinada** (ponte leste): bloqueadas como
  regiões futuras.
- **Cenário distante:** Montanhas Gélidas ao norte, cânion a oeste e o horizonte da cidade a leste.

- **Saque:** 42 caixas espalhadas (suprimentos, equipamento, remédios) com conteúdo sorteado de
  `data/loot.json`; reaparecem depois de 10 a 15 minutos. Zumbis abatidos deixam um item em ~30% das vezes
  (o chefe sempre); o item some em 90 s.

Ciclo de dia e noite como antes. À noite os postes, a lanterna e uma luz suave ao redor do personagem
acendem.

## 9. Inventário, morte e recuperação

- O inventário guarda as armas (com o nível de melhoria e as balas no carregador), a munição, os
  consumíveis e os materiais. A tela mostra descrições e permite usar e equipar.
- **Modo normal:** ao morrer, metade sorteada dos itens fica num **ponto de recuperação** no local da morte,
  marcado por um feixe de luz e no mapa. Cada morte cria um ponto novo e os anteriores continuam existindo.
  A recuperação pode ser item a item ou "pegar tudo". A regra de divisão é configurável (D-02/D-03).
- **Modo Sobreviva:** perda total, sem ponto de recuperação (regras próprias; o restante do modo está
  pendente, D-10).
- O jogador renasce na base ativa, com vida e energia cheias.

## 10. Base

- A **Base Segura Inicial** é ativada com recursos (sucata e tecido). Depois disso funciona como zona segura e
  ponto de renascimento, e aparece no mapa.
- Serviços:
  - armazém (guardar e retirar itens);
  - descanso (vida e energia completas; o tempo avança);
  - loja (comprar com moedas, vender materiais);
  - oficina (fabricar munição e remédios; melhorar armas corpo a corpo);
  - quadro de missões.

## 11. Progressão

- XP vem de eliminar zumbis, descobrir locais, concluir missões e desbloquear regiões. Há níveis (até o 20),
  cada um com bônus de vida, dano, precisão e velocidade.
- Habilidades simples, sem árvore: Adrenalina no nível 3 (ativa) e Olho de Águia no nível 5 (passiva).
- Moedas vêm de zumbis e missões e são gastas na loja.

## 12. Missões

| Missão | Tipo | Objetivo | Recompensa |
|---|---|---|---|
| Reconhecimento da Planície | exploração (começa ativa) | descobrir as 2 fazendas e os 2 subúrbios | XP, moedas, água e comida |
| Caçada ao Brutamontes | combate (requer base) | abater o Brutamontes + 8 zumbis | XP, moedas, munição, kits e **desbloqueio do Complexo Industrial** |
| Defenda a Base Segura | horda (requer base) | aviso claro, 45 s de preparação e 3 ondas atacando o gerador | XP, moedas, escopeta, munição e kit |

As hordas só acontecem nessa missão, nunca como ondas constantes no mundo. O personagem e os
equipamentos são os mesmos do mundo normal.

## 13. Abertura e interface

**Novo jogo:** cena de história sobre a ilustração do mapa (4 frases, botão Pular) → vista aérea da Planície
Central → a câmera desce até o **local do acidente** (carro de evacuação capotado, destroços, fogo, fumaça e
uma mochila com suprimentos) → o personagem se levanta. Um toque pula. Cada jogo começa numa **área
diferente** (7 áreas; evita as 4 últimas) e a 60 m ou mais do início anterior (D-34). A história mostra o
mapa inteiro e termina com zoom no local de início.

**Primeiros minutos:** seta verde até a Base Segura (com a distância), dicas curtas e 2 minutos de início
calmo (D-36). Indicador vermelho da direção do dano e vibração opcional.


Tela inicial (Continuar / Novo jogo), seleção de personagem, HUD (vida, energia, arma e munição, nível,
XP, moedas, relógio, missões, minimapa, avisos), mapa completo, inventário, base (armazém, loja, oficina,
descanso e missões), missões, pausa (salvar, configurações, posicionar botões), tela de morte e tela de
recuperação. Tudo em português e inglês, via sistema de tradução.

## 14. Áudio

Música do menu (acordes, sino e vento), música de dia e de noite, passos, zumbis, ataques, tiros, coleta, interação e vento. Todos os sons são
**provisórios sintetizados** e são trocados automaticamente ao colocar arquivos com o mesmo nome em
`assets/`. Os volumes de música e de efeitos são separados.

## 15. Salvamento

Salvamento automático (a cada 60 s, em eventos importantes e quando o app vai para segundo plano) e manual
(pausa e base). O formato é versionado, com checksum, backup e migração. Ver `ARCHITECTURE.md`.

## 16. Direção de arte

**Pixel art 2.5D** (no estilo dos jogos "HD-2D"; **não** é voxel nem blocos):

- **Personagens:** sprites pixel art detalhados (folhas geradas da arte de referência) como billboards
  dentro de um mundo 3D.
- **Cenário:** relevo suave contínuo; texturas pintadas de 64 px com pontilhado; construções com telhados
  inclinados, beirais, janelas, portas e alpendres.
- **Vegetação:** sprites pixel art (pinheiros, árvores frondosas e secas, arbustos, grama, plantação).
- **Luz e câmera:** brilho suave, leve aumento de saturação, vinheta e câmera elevada em "diorama".
- **Provisório:** as texturas e a vegetação são geradas por `tools/generate_environment_art.py`, e as
  folhas de animação são derivadas da arte de referência. Tudo pode ser trocado por arte final sem mudar o
  código.
