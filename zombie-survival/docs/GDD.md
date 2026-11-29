# GDD: Vila da Última Luz (título provisório)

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

```
explorar → coletar recursos → combater zumbis (XP, moedas) → ativar/usar a base
   ↑            (loja, armazém, oficina, descanso)                          │
   └── missões (exploração, combate, horda) → recompensas e desbloqueios ◄──┘
morrer (modo normal) → metade dos itens fica num ponto de recuperação → voltar para buscar
```

## 3. Personagens

- Três sobreviventes disponíveis desde o início, escolhidos numa tela própria: Rafa, Nina e Theo.
- **Atributos idênticos por enquanto** (D-01), configuráveis por multiplicadores em `characters.json`.
- Cada um tem visual próprio (paleta) e todas as animações: parado, andar, correr, atacar, dano, morte,
  escalar e nadar, em 3 vistas.
- Movimento em 360° relativo à câmera, além de corrida, escalada (escadas, laterais de contêiner),
  natação (lagos), esquiva e interação.

## 4. Câmera e controles

- Terceira pessoa atrás do personagem. Gira sozinha conforme o movimento, não atravessa paredes
  (SpringArm) e treme com tiros e dano.
- Paisagem. Joystick flutuante à esquerda; à direita ATACAR, MIRA, CORRER, ESQUIVA, USAR, RECARREGAR, TROCA
  e HABIL.; no topo MAPA, MOCHILA e pausa. Arrastar no lado direito gira a câmera ou, com MIRA pressionado,
  ajusta a mira.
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
- Mira automática: escolhe um alvo dentro de um cone, com linha de visão livre, e mostra um marcador na
  tela. O ajuste manual (arrasto) gira o cone; a força é configurável e pode ser desligada.
- Feedback: traçante, clarão, sangue, tremor de câmera e sons (provisórios).
- O ruído dos tiros atrai zumbis.

## 7. Inimigos

| Tipo | Papel |
|---|---|
| Andarilho | comum, equilibrado |
| Corredor | comum, rápido e frágil |
| Brutamontes | comum, lento, resistente, dano alto |
| Gritador (especial) | ao ver o jogador, grita e atrai os zumbis próximos |
| Colosso (chefe) | muita vida, faz investidas; guarda o rifle no campo nordeste |

- A IA é uma máquina de estados: patrulha → investiga ruído → persegue → ataca → procura (ao perder o
  jogador de vista) → volta a patrulhar. Na horda, ataca o gerador.
- Percepção: visão (alcance, cone e paredes bloqueiam; reduzida à noite) e audição (raio × sensibilidade).
- Surgimento dinâmico: ~10 zumbis de dia e ~22 à noite (limite máximo de 40), longe e fora da visão da
  câmera, nunca dentro da zona segura da base. Zumbis mortos são reaproveitados (pool) e os distantes têm
  a IA reduzida.

## 8. Mundo

- Região da **Vila**: casa de tijolos com interior e telhado acessível por escada, pátio de contêineres
  (escalável), lago com rampa, estrada, posto de gasolina (a base), carros destruídos para vasculhar e o
  campo do Colosso.
- **Arredores do Leste:** pátio murado, bloqueado por uma barricada até concluir a missão do Colosso.
- Seis locais descobríveis, que dão XP na primeira visita. Itens limitados ou renováveis (reaparecem
  depois de um tempo).
- Ciclo de dia e noite (12 min por dia). Muda a luz, o céu e a neblina; à noite há mais zumbis, eles
  enxergam menos, a lanterna e os postes acendem e a música muda.
- Veículos: só destroços para vasculhar (não há veículos dirigíveis no MVP).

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

- O **Abrigo do Posto** é ativado com recursos (sucata e tecido). Depois disso funciona como zona segura e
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
| Reconhecimento da Vila | exploração (começa ativa) | descobrir 4 locais | XP, moedas, água e comida |
| Caçada ao Colosso | combate (requer base) | abater o Colosso + 8 zumbis | XP, moedas, munição, kits e **desbloqueio dos Arredores do Leste** |
| Defenda o Abrigo | horda (requer base) | aviso claro, 45 s de preparação e 3 ondas atacando o gerador | XP, moedas, escopeta, munição e kit |

As hordas só acontecem nessa missão, nunca como ondas constantes no mundo. O personagem e os
equipamentos são os mesmos do mundo normal.

## 13. Interface

Tela inicial (Continuar / Novo jogo), seleção de personagem, HUD (vida, energia, arma e munição, nível,
XP, moedas, relógio, missões, minimapa, avisos), mapa completo, inventário, base (armazém, loja, oficina,
descanso e missões), missões, pausa (salvar, configurações, posicionar botões), tela de morte e tela de
recuperação. Tudo em português e inglês, via sistema de tradução.

## 14. Áudio

Música de dia e de noite, passos, zumbis, ataques, tiros, coleta, interação e vento. Todos os sons são
**provisórios sintetizados** e são trocados automaticamente ao colocar arquivos com o mesmo nome em
`assets/`. Os volumes de música e de efeitos são separados.

## 15. Salvamento

Salvamento automático (a cada 60 s, em eventos importantes e quando o app vai para segundo plano) e manual
(pausa e base). O formato é versionado, com checksum, backup e migração. Ver `ARCHITECTURE.md`.

## 16. Direção de arte

Personagens pixelados (sprites com contorno escuro) dentro de cenários 3D low-poly com texturas
pixeladas de 16×16; estética cartunesca com cores saturadas; noite azulada com luz quente de lanternas
e postes. **Toda a arte atual é provisória**, feita para validar o estilo.
