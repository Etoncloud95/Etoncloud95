# Roteiro de desenvolvimento

Legenda: ✅ implementado e testado · 🟡 parcial · ⏳ não iniciado · ❓ aguarda decisão (`PENDING_DECISIONS.md`)

## Etapas do MVP (seção 28)

| Etapa | Situação | Conteúdo entregue |
|---|---|---|
| 1. Estrutura e protótipo | ✅ | Projeto Godot 4.7, pastas, cenas, personagem, movimento, câmera, colisões, controles mobile |
| 2. Combate | ✅ | 3 armas de fogo, 2 corpo a corpo, munição, recarga, dano, mira assistida, 5 tipos de inimigo, IA |
| 3. Sobrevivência | ✅ ❓ | Vida, energia, inventário, coleta, morte, depósitos múltiplos, recuperação, mortes sucessivas (regra exata: D-02/D-03) |
| 4. Mundo | ✅ 🟡 | Planície Central no layout do mapa do usuário, estruturas acessíveis, recursos, dia/noite, distribuição de zumbis, locais, área bloqueada. Carregamento por setores: D-26 |
| 5. Base e progressão | ✅ | Ativação, armazém, descanso, loja, oficina, XP, níveis, moedas, bônus, habilidades |
| 6. Missões | ✅ | Exploração, combate, horda (aviso, preparação, ondas, defesa), recompensas, desbloqueio |
| 7. Conteúdo e apresentação | ✅ 🟡 | 3 personagens, especial, chefe, HUD, minimapa, mapa, PT/EN. Áudio: sistema completo, **sons provisórios** |
| 8. Testes e otimização | ✅ 🟡 | Salvar/carregar, offline, desempenho da lógica, **APK exportado no CI** (57,8 MB, Android 7.0+), preset iOS. Medição em aparelho real: pendente |

## Fora do MVP ou pendente

| Item | Situação | Observação |
|---|---|---|
| Grupos humanos (amigável/hostil) | ⏳ | Opcional no MVP ("se couber"); próximo ciclo (D-25) |
| Carregamento por setores | ⏳ | Necessário quando houver mais de uma região (D-26) |
| Modo Sobreviva completo | ❓ | Só a perda total está definida (D-10) |
| Diferenças entre personagens | ❓ | D-01 |
| Clima (chuva, neblina, tempestade) | ⏳ | Ganchos prontos no `DayNightCycle` (D-08) |
| Arte e áudio finais | ⏳ | Pontos de substituição documentados em `ARCHITECTURE.md` |
| Mais armas (revólver, submetralhadora, explosivos) | ⏳ | Arco, besta e estilingue já existem como armas inatas (tiro instantâneo; projétil visível é melhoria futura) |
| Exportação iOS | 🟡 | Preset pronto; exige macOS + Xcode + conta Apple |
| Medições em aparelhos dos 3 perfis | ⏳ | Metas em `PERFORMANCE.md` |

## Melhorias da fase inicial (análise de 2026-11-30)

Pedidas pelo usuário e **entregues na versão 0.6.0**:

| # | Melhoria | Situação |
|---|---|---|
| 1 | Cena de abertura com história (pode pular) | ✅ |
| 2 | Música e ambiente no menu | ✅ provisórios |
| 3 | Vista aérea do mapa e zoom até o jogador | ✅ |
| 4 | Acordar entre destroços, em local diferente e longe do jogo anterior | ✅ |
| 5 | Arma corpo a corpo padrão infinita por personagem | ✅ |
| 6 | Arma à distância infinita (arco, besta, estilingue), mais fraca | ✅ |
| 7 | Armas padrão não se perdem e não ocupam o inventário | ✅ |
| 8 | Munição sempre visível | ✅ |
| 9 | Só os botões necessários | ✅ |
| 10 | Mais caixas de equipamento e suprimentos | ✅ (+ itens deixados por zumbis) |
| 11 | Reação a dano sem cair (piscar vermelho) | ✅ (+ recuo e clarão) |
| 12 | Animações das folhas enviadas, sem agachar | ✅ |

Recomendadas para completar a fase inicial (em ordem de prioridade):

| # | Melhoria | Por quê |
|---|---|---|
| 13 | **Descobrir por que o jogo fechou no celular** | Precisa do modelo do aparelho e do momento em que fecha; o modo seguro já baixa a qualidade sozinho |
| 14 | ✅ 0.7.0 — Seta até a Base Segura e dicas nos primeiros minutos | |
| 15 | ✅ 0.7.0 — Primeiros 2 minutos mais calmos | |
| 16 | ✅ 0.7.0 — Projétil visível (flecha, virote, pedra) e sons próprios | |
| 17 | ✅ 0.7.0 — Indicador da direção do dano e vibração opcional | |
| 18 | ✅ 0.7.0 — Ícones nos botões, na arma e nos itens | |
| 19 | Opção para canhotos (inverter os lados dos controles) | Acessibilidade |
| 20 | ✅ 0.7.0 — Frente e costas dos 3 personagens (costas de Clara e Toro pintadas; folhas desenhadas pelo usuário substituem) | |
| 21 | Animações desenhadas para os zumbis (andar, atacar, morrer) | Os zumbis ainda usam animações geradas (há 15 visuais diferentes desde a 0.7.0) |
| 22 | Sons e músicas finais | Os atuais são sintetizados |
| 23 | Decidir atributos dos personagens (D-01) e regras de morte (D-02, D-03) | Balanceamento |

## Versão 0.8.0 (pedidos do usuário)

✅ esquiva sem fôlego · ✅ andar/correr novos + botão CORRER · ✅ 100 balas no início, 50 por coleta ·
✅ chefe com 15 tiros · ✅ área nova a cada jogo · ✅ objetivo final aleatório (ponto amarelo) e vitória ·
✅ casas melhores e todas com entrada · ✅ coletáveis em destaque · ✅ mais objetos na paisagem

## Próximo ciclo (proposta)

1. Testar o APK num celular e ajustar controles e desempenho (perfis baixo, médio e alto).
2. Decidir D-01, D-02, D-03 e D-10 e aplicar.
3. Arte final: sprites dos personagens e zumbis e modelos do cenário; sons e música.
4. Grupos humanos (comerciante e bando hostil).
5. Segunda região + carregamento por setores.
