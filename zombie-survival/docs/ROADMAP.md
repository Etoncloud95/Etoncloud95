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
| Mais armas (revólver, submetralhadora, arco, besta, explosivos) | ⏳ | Basta adicionar a `data/weapons.json` (fogo) ou implementar projéteis (arco/besta/explosivos) |
| Exportação iOS | 🟡 | Preset pronto; exige macOS + Xcode + conta Apple |
| Medições em aparelhos dos 3 perfis | ⏳ | Metas em `PERFORMANCE.md` |

## Próximo ciclo (proposta)

1. Testar o APK num celular e ajustar controles e desempenho (perfis baixo, médio e alto).
2. Decidir D-01, D-02, D-03 e D-10 e aplicar.
3. Arte final: sprites dos personagens e zumbis e modelos do cenário; sons e música.
4. Grupos humanos (comerciante e bando hostil).
5. Segunda região + carregamento por setores.
