# PoserKiler

Protótipo jogável de **Beat 'em Up 2D (2.5D belt-scroller)** feito em **Godot 4.8 (GDScript)**.

## Como rodar

1. Abra o **Godot 4.8** (ou Godot 4.x recente).
2. Clique em **Importar** e selecione o arquivo `project.godot` na raiz deste repositório.
3. Pressione **F5** para rodar a cena principal (`scenes/levels/test_street.tscn`).

## Controles

| Ação | Teclado | Controle (Gamepad) |
| --- | --- | --- |
| Mover (X + profundidade Y) | `WASD` ou `Setas` | D-Pad ou Analógico Esquerdo |
| Atacar / Combo (3 golpes) | `J` ou `Z` | Botão `X` / `Quadrado` |
| Pular | `K`, `Espaço` ou `X` | Botão `A` / `X` |
| Voadora (Jump Kick) | `Atacar` no ar | `Atacar` no ar |
| Reiniciar fase | `R` ou `Enter` | `Start` |

## O que já está pronto no protótipo

- **Movimentação 2.5D** com velocidade diferenciada entre eixo horizontal e profundidade, **Y-Sort** automático e limites de faixa (calçada/asfalto).
- **Pulo em altura Z simulada**: o corpo permanece no plano do chão enquanto o sprite/hitbox sobem e a sombra acompanha no solo.
- **Combate com tolerância de profundidade**: golpes só conectam se a `Hitbox` atingir a `Hurtbox` **e** ambos estiverem próximos no eixo Y (faixa) e altura Z.
- **Combo de 3 golpes com input buffer** (`attack_1` -> `attack_2` -> `attack_3` com launch/knockdown) + **voadora**.
- **Game feel**: hitstop nos impactos, flash branco ao levar dano, faísca com número de dano e screen shake na câmera.
- **IA básica de inimigos**: flanqueiam esquerda/direita, alinham profundidade, telegrafam o golpe (`windup`), atacam com cooldown, sofrem hitstun, knockdown e KO.
- **Fase de teste com 2 ondas**, trava de câmera estilo arcade, aviso `GO ->`, HUD completo e tela de `STAGE CLEAR` / `GAME OVER`.

## Como trocar pelos seus sprites

Os personagens usam `AnimatedSprite2D` com recursos `SpriteFrames`:

- Jogador: `assets/sprites/player/player_frames.tres`
- Inimigo base: `assets/sprites/enemies/grunt/grunt_frames.tres`

Você tem **duas formas fáceis** de colocar seus sprites:

### Opção 1 — Pelo Editor do Godot (mais flexível)
1. Coloque suas imagens/spritesheets em `assets/sprites/player/` (ou `assets/sprites/enemies/...`).
2. Abra `scenes/entities/player.tscn` (ou `enemy.tscn`) e selecione o nó `VisualPivot/AnimatedSprite2D`.
3. No painel inferior **SpriteFrames**, substitua os frames mantendo os nomes das animações:
   - **Player**: `idle`, `walk`, `jump`, `jump_attack`, `attack_1`, `attack_2`, `attack_3`, `hurt`, `ko`
   - **Enemy**: `idle`, `walk`, `windup`, `attack`, `hurt`, `ko`
4. Ajuste `AnimatedSprite2D -> Offset` para que os **pés do personagem** fiquem exatamente sobre a sombra (`y = 0`).

### Opção 2 — Substituir os PNGs diretamente
Os placeholders atuais são tiras horizontais com frames **64×64** em:
- `assets/sprites/player/*.png`
- `assets/sprites/enemies/grunt/*.png`

Se seus sprites tiverem outro tamanho ou quantidade de frames, use a **Opção 1** (ou me mande os sprites aqui que eu configuro tudo automaticamente!).

## Estrutura de pastas

```text
poserkiler/
├── project.godot
├── assets/
│   └── sprites/
│       ├── player/          # Spritesheets + player_frames.tres
│       ├── enemies/grunt/   # Spritesheets + grunt_frames.tres
│       └── vfx/             # Sombra e faísca de impacto
├── scenes/
│   ├── entities/            # player.tscn, enemy.tscn
│   ├── levels/              # test_street.tscn (cena principal)
│   ├── ui/                  # hud.tscn
│   └── vfx/                 # hit_spark.tscn
└── scripts/
    ├── camera/              # beat_em_up_camera.gd
    ├── combat/              # attack_data.gd, hitbox.gd, hurtbox.gd
    ├── entities/            # fighter_base.gd, player.gd, enemy.gd
    ├── levels/              # test_street.gd
    ├── ui/                  # hud.gd
    └── vfx/                 # hit_spark.gd
```