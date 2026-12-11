# Fase 17 (pulido final): estado para seguir en otro chat

> Rama `fase-17-habilidades`. **No está en `main`**: el servidor se actualiza solo desde `main`, así que solo se fusiona cuando todo esté probado.
> Entrega: viernes que viene. Presentación: 18/12/2026.

## Lo que pidió Miquel (09/12/2026)

> "tengo que entregar el trabajo finiquitado el viernes que viene … todavía el diseño no me acaba de gustar, mi compañero no ha podido hacer todo el tema del online, así que ponme las cosas fáciles, mejora el juego y que quede un trabajo limpio. Estuve probando el .exe y está súper verde, no se disfruta nada jugando, lo veo un caos con el tema de las monedas, no se siente nada bien recoger monedas ni tirar habilidades. Que el dash no quite vida. Añade más habilidades, más cofres, y que únicamente se puedan usar las habilidades que tenga cada personaje: unas habilidades de base que se puedan tirar con el ratón, tipo apuntar, para que no sea point and click; [los hechizos] solo los que salen en los cofres. Los personajes: rehazlos, mucho más nítidos, no tan cartoon, más 3D."

## Hecho en esta rama (compila, tests pasan, falta jugarlo a fondo)

### Habilidades por personaje (`core/skill_rules.gd`, `core/match_sim.gd`)
Clic izquierdo = principal, clic derecho = secundaria. Se apuntan con el ratón (o el stick derecho; sin stick, apunta hacia delante con ayuda al rival más cercano).

| Personaje | Clic izq. | Clic der. |
|---|---|---|
| Mago (Brasa) | **Bola de brasa**: proyectil recto, 640 px/s, alcance 560, CD 1,5 s | **Salto de llama**: teletransporte hasta 210 px hacia la mira + llamarada al llegar, CD 6 s |
| Trol (Colmillo) | **Hachazo**: cono delante (92 px, ±58°), empuja, CD 1,15 s | **Rugido**: radio 150, empuja y frena, deshace proyectiles enemigos, no quita doblones, CD 7 s |
| Gnomo (Tuerca) | **Llave bumerán**: va 380 px y vuelve, golpea a todos los que cruza y **se trae los doblones que toca**, CD 2,2 s | **Mina de muelle**: se coloca en la mira (≤ 260), se arma en 0,6 s, explota al pasar un rival, máx. 2, CD 5,5 s |
| Nigromante (Cripta) | **Calavera errante**: proyectil que gira un poco hacia el rival y lo frena, CD 1,6 s | **Fosa de almas**: aviso de 0,6 s y luego atrapa 1 s y **roba 2 doblones directos** a cada uno, CD 7,5 s |

- Los golpes quitan una parte de los doblones (tabla `SkillRules.HITS`), más al líder (×1,4) y a quien lleva el anillo (×1,6).
- **El dash ya no golpea.** Es solo movilidad y **esquiva**: mientras dura, las habilidades no te dan (evento `near_miss` → medalla "Por los pelos").
- Invulnerabilidad tras un golpe: 1,1 s (antes 1,5).
- Codicia 2v2: un golpe tira la mitad de lo que llevas (antes todo).
- Supervivencia: cada golpe de habilidad quita una costura (el rugido no).
- Los proyectiles de brasa y calavera encienden los barriles.

### Cofres y hechizos
- Cofre cada 5 s, hasta 3 a la vez (antes 8 s y 2).
- Hechizos nuevos: **Bomba de Brea** (se lanza a la mira, explota al caer, radio 110) y **Lluvia de Oro** (caen 5 doblones alrededor). Tabla de probabilidades en `core/item_table.gd` (suman 100).
- El **alfiler** ahora sale hacia la mira, y los hechizos apuntados salen siempre (antes no salían si no había nadie cerca).

### Monedas menos caóticas
- Pequeño imán al acercarte (radio 66 px) en `_vacuum_coins`.
- Las monedas que vuelan al marcador, las chispas y el anillo grande son **solo de tus monedas**; las de los rivales hacen un destello pequeño y suenan bajito.
- Al recibir un golpe sale solo "-3" (sin el nombre de la trampa) y los doblones caen más cerca (45-100 px).

### Vista (`scenes/main/main.gd`)
- Mira propia (el cursor del sistema se esconde en partida) y puntos hacia donde saldrá la habilidad.
- Proyectiles con brillo y estela, minas que parpadean, aviso de fosa, bomba en parábola con zona de impacto, tajo del hachazo, ondas del rugido, explosiones, almas.
- Pose de lanzar (fila `dash`) y el muñeco mira hacia donde apunta.
- HUD: dos ranuras de habilidad (`ui/skill_slot.gd`) con barrido de recarga, segundos y destello al estar lista. El hechizo del cofre se ha movido a la derecha (`GameConfig.HUD_SPELL_X`).
- Sonidos nuevos sintetizados en `autoload/sfx.gd`: fire, swing, roar, throw, click, boom, hiss, rumble, poof.

### Red
- `Net.intent(seq, action, aim)` ahora lleva el punto de mira; acciones `dash`, `spell`, `skill1`, `skill2` (`core/rpc_rules.gd`, `net/server_main.gd`).
- El snapshot añade `s1_cd`, `s2_cd`, `cast_left`, `slow_left`, `slow_mult` por jugador y los arrays `skill_shots` y `skill_zones` (`net/snapshot_codec.gd`).
- La predicción del cliente tiene en cuenta la ralentización. `PROJECT_VERSION` = 0.17.0 (el servidor y los clientes tienen que coincidir).

### Arte
- `tools/arte/export_fase17.py` (Cairo): iconos de habilidades (`assets/ui/habilidades.png`), hechizos con bomba y lluvia de oro (`assets/items/hechizos.png`, 9 frames) y proyectiles (`assets/items/proyectiles.png`). Vista previa en `docs/media/fase17_iconos.png`.
- `tools/arte/personajes3d.py` (Blender `bpy`, Cycles): **personajes nuevos en 3D**, mismos 4 personajes y mismo formato de hoja (224×256, origen (112,168), filas idle 6, walk 8, dash 2, hurt 2, win 6) para que se puedan cambiar sin tocar código. Vista previa: `docs/fase-17/personajes3d_preview.png` y comparación `personajes3d_antes_despues.png`.

### Probado
- `godot --headless --path . --script res://tests/run_tests.gd` → "All VoodooCombo core tests passed".
- `tests/fase17/sim_probe.gd`: partidas de 90 s solo con bots en los tres modos, sin errores. En Voodoo hay unos 80 golpes por partida (≈ 1 golpe cada 5 s por jugador) y la calavera acierta el 63 %.
- `tests/fase17/capture_skills.gd` (con `xvfb-run`): captura jugando con cada personaje. Ejemplo: `docs/fase-17/captura_mago_habilidades.png`.

## Lo que falta (por orden)

> Actualizado el 11/12/2026: los puntos marcados con ✅ ya están hechos y probados.

1. ✅ **Personajes 3D** (10-11/12/2026): las 16 hojas y los 4 retratos grandes están renderizados y en `assets/characters/`, y los retratos del marcador en `assets/ui/retrato_*` (encuadre por personaje en `tools/arte/retratos3d.py`).
   - El mago es un 12 % más bajo y salta menos al ganar: antes el sombrero se salía del frame en la animación del podio.
   - El trol tiene boca con los colmillos abajo y los ojos más grandes: antes los colmillos, debajo de los ojos, parecían lágrimas.
   - En el juego: escala 0,48 (antes 0,44, porque los 3D son más estrechos), ancla `(112, 184)` para que los pies sigan sobre la sombra y alturas de cabeza nuevas para la corona y el nombre.
   - Comprobado en captura: partida, pantalla de carga, taquilla, podio y retratos.
   - Comando: `/opt/bpyenv/bin/python tools/arte/personajes3d.py --sheets tools/arte/out/sheets3d --samples 32 --skip-existing` (≈ 3 min por hoja en 2 CPU; `--only trol` para repetir uno). Entorno: Python 3.11 con `bpy` 5.0.1 instalado con `uv` en `/opt/bpyenv`.
2. ✅ **Ajustar bots** (ahora pegan demasiado): bajar `SkillRules.SKULL_TURN` (2,4 → 1,6), subir `BOT_SKILL_MIN/MAX_SECONDS` (0,45-1,0 → 0,7-1,4) y `BOT_AIM_ERROR` (30 → 36). Jugarlo y comprobar que se disfruta.
3. ✅ **Pantalla de carga**: añadir "TUS HABILIDADES" con los dos iconos y su descripción (las claves `skills_title`, `skill_*` y `skill_desc_*` ya están en `autoload/i18n.gd`). En la taquilla, enseñar las habilidades de cada personaje.
4. ✅ **Tests** de habilidades en `tests/run_tests.gd`: que el dash no quita doblones, que la bola de brasa golpea, que la fosa roba 2 directos, que la llave devuelve las monedas y que las minas son 2 como máximo.
5. ✅ **Online**: probar con `tools/test-network.sh voodoo ws` y dos clientes reales (habilidades, minas y fosas por red). La reconexión automática (15f) no está: o se deja fuera de la demo o se oculta lo que esté a medias.
6. ✅ Revisar en captura que las fichas del marcador no se monten sobre el reloj cuando cambian de orden.
7. ✅ **Documentación**: `AGENTS.md` §4 (el dash ya no golpea, habilidades, cofres), `CLAUDE.md` (estado y decisiones) y `docs/BITACORA.md` (registro de Claude).
8. ✅ **Entrega** (11/12/2026): .exe de Windows exportado (preset "Windows" → `build/VoodooCombo.exe`, que git no guarda) y rama fusionada a `main` con todos los tests en verde (`run_tests.gd`, `test-network.sh voodoo ws` y `test-skills-network.sh ws`). La web solo hace falta si se monta el servidor: `deploy/actualizar.sh` la exporta sola.
