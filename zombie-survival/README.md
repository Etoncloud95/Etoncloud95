# Vila da Última Luz (título provisório)

Jogo mobile de sobrevivência zumbi em **Godot 4.7** (GDScript, 3D, personagens pixelados 2.5D,
câmera em terceira pessoa, 100% offline). Android primeiro; projeto preparado para iOS.

![dia](docs/screenshots/dia.png)

## Estado

Etapas 1 (estrutura e protótipo) e 2 (combate) concluídas e testadas (51 testes automatizados).
Detalhes em [`docs/STATUS.md`](docs/STATUS.md). Arte e áudio são **provisórios** (gerados em código).

## Documentos

- [`docs/STATUS.md`](docs/STATUS.md): o que está pronto, parcial e pendente
- [`docs/DECISIONS.md`](docs/DECISIONS.md): decisões provisórias e pendências de design
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): pastas, módulos e como substituir os assets provisórios
- [`docs/PERFORMANCE.md`](docs/PERFORMANCE.md): perfis de aparelho e metas de desempenho

## Rodar (na nuvem do Claude Code ou em qualquer Linux)

```bash
bash ../tools/godot-cloud/setup.sh                       # instala o Godot (uma vez por sessão)
godot --headless --import --path .                       # importa recursos e traduções
godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn   # testes
```

Controles no PC (para depuração): WASD mover · Shift correr · J atacar · K/botão direito mirar ·
E interagir · Espaço esquivar · Q trocar arma · R recarregar · I mochila · Esc pausa.
