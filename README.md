# BrickBurrow

**Break. Bounce. Explore.**

An Android-first, free and open-source brick breaker built with Godot 4.3. Break through orbital mazes, diagonal structures and spirals. No ads, tracking, accounts or network permissions.

## Android alpha 0.9.0 — Trap recovery and continue

- Per-ball motion watchdog detects repeated bounces in narrow paths, chooses a deflection with wall clearance and briefly suspends hunt steering. It can locally recover a ball embedded in a wall.
- No automatic timed multiball. Extra balls come from multiplier bricks or the upper paddle's multiball power, with an on-screen source notification. Rescue pulses do not create extra balls.
- Game over offers continuing the current level with five lives, remaining bricks and score intact, or restarting at level 1 with score reset. The record is preserved. The choice survives closing the app.

### Earlier changes (0.8.0) — Faster endings

- Split bricks (×2, ×3, rare ×5) spawn permanent extra balls up to nine in total. Temporary top-paddle multiball remains distinct; a life is lost only when every ball is lost.
- At 95% destruction (or one remaining brick), armour weakens and can be removed with three ball impacts. It never counts towards completion.
- Hunt steering starts with five or fewer bricks. Active play without destruction triggers a trajectory nudge at 15 seconds, four-second knife at 45, stronger hunt at 60 and, for five or fewer remaining bricks, a one-brick rescue pulse at 90. Destruction resets the timer; pauses do not advance it.
- Split bricks, permanent balls, armour damage and stall timers persist with the session. Old saves retain their current layout.

### Earlier changes (0.7.0) — Armoured mazes

- Eight maze families: fortress, twin chambers, serpentine, four rooms, spine, inner fortress, citadel and switchback. Later cycles mirror the layouts.
- Grey permanent walls, amber destructible gates and dense excavatable interiors. Walls reflect the ball, including in knife mode, and never count towards level completion or score. Shockwave cannot destroy them.
- Normal-size corridors and gates retain their physical widths after the fine grid unlocks. Previously saved levels keep their original layout until the next level.
- Headless maze topology and wall-immunity checks run before APK export.

### Earlier changes (0.6.0)

- Double ball diameter (16 game units), with simultaneous contact damage and wider passages in newly generated fine-grid mazes.
- Classic mode: up to nine lives. Every 50 bricks destroyed without touching the player's paddle grants an extra life; odd-numbered levels feature a three-hit vital heart brick. Piercing and shockwave powers may destroy it directly. No falling prizes.
- Combo and vital brick state are saved locally; existing v0.5 saves remain readable. An old ball position may be relocated to the paddle if the larger ball overlaps the level.

- Portrait touch controls: hold in the dedicated touch zone below the paddle to launch, drag to move, release to pause.
- Classic mode (five lives) and relaxed mode (unlimited lives).
- Procedural levels, three brick strengths, local high score.
- Autonomous upper paddle cycles through a growing set of power-up colors every 1.4 seconds; hitting it activates the current effect. No falling prizes. Synthesized sound effects and immersive fullscreen.
- The former third maze is now level 1; the original orbital maze is level 2. Bricks are twice as wide and tall (24 units) through level 5 and return to 12 units from level 6.
- New powers unlock every two levels from 5 to 25, alternating positive and negative until the final regeneration power.
- Local automatic save and resume, with separate classic and relaxed sessions; saves on release, backgrounding and every two seconds of play.
- Effects: directional bounce (3 s), piercing (4 s), 1.50× / 1.75× / 2× / 2.25× speed (4 s), 0.50× / 0.75× speed (6 s). Randomized cycles favor alternating effect categories.
- English and Spanish UI.
- Package: `io.github.usertion.brickburrow`.

### Install

Open [GitHub Actions](https://github.com/usertion/BrickBurrow/actions), select a successful **Android APK** run and download the BrickBurrow Android artifact. Unzip it and install the APK. This is an experimental debug build, not a stable release. Debug signing keys generated per run are not suitable for updates; uninstall the previous alpha if Android reports a signature mismatch (local data will be lost).

### Build from source

Use Godot 4.3 stable with its matching export templates, Java 17 and the Android SDK. Import `project.godot`, open the Android export preset and export with debug signing. See [Godot Android export documentation](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html).

## Español

**0.9.0:** detección individual de bolas atrapadas y corrección de trayectoria; se elimina la multiplicación automática por tiempo y se indica el origen de cada multiplicación. Al perder todas las vidas, se puede continuar el nivel con cinco vidas, conservando puntuación y ladrillos destruidos, o reiniciar desde el nivel 1. Se conserva el récord.

**0.8.0:** ladrillos multiplicadores ×2, ×3 y ×5 (hasta nueve bolas permanentes en total); no se pierde una vida hasta perder todas las bolas. Al destruir el 95 % del nivel (o quedar un ladrillo), el blindaje se debilita y cede tras tres impactos sin añadir objetivos. Modo caza con cinco ladrillos o menos. Ayudas tras 15/45/60 segundos sin destruir: ajuste de trayectoria, cuchillo y caza intensa; a los 90 segundos, con cinco ladrillos o menos, pulso que elimina un ladrillo. El contador solo avanza jugando. Guardado compatible con la partida anterior.

**0.7.0:** ocho familias de laberintos blindados: fortaleza, cámaras gemelas, serpentina, cuatro cámaras, espina, fortaleza interior, ciudadela y zigzag. Muros grises irrompibles y puertas ámbar rompibles. Los muros no puntúan ni cuentan para terminar el nivel y resisten al cuchillo y la onda expansiva. Los niveles guardados conservan su diseño anterior hasta pasar al siguiente. Pruebas automáticas de conectividad y resistencia de los muros antes de exportar el APK.

Desde la v0.6, bola de doble diámetro, impactos simultáneos contra ladrillos vecinos y pasadizos más anchos en nuevos laberintos de cuadrícula fina. En modo clásico: máximo de nueve vidas, una vida por cada racha de 50 ladrillos destruidos sin tocar tu pala y un ladrillo vital de tres impactos en los niveles impares (el cuchillo y la onda expansiva pueden destruirlo directamente). Se guardan también las rachas y el ladrillo vital; se mantienen las partidas v0.5 si la instalación conserva los datos.

BrickBurrow es un rompeladrillos libre para Android. Mantén pulsada la zona táctil bajo la pala y arrastra para moverla; al soltar, la partida se pausa. La pala superior automática cambia de color cada 1,4 segundos y activa el efecto correspondiente cuando la bola impacta en ella. Sin premios que caigan. El antiguo tercer laberinto pasa al nivel 1 y el orbital al nivel 2. Ladrillos de tamaño doble hasta el nivel 5; tamaño original a partir del 6. Se desbloquea un nuevo poder cada dos niveles desde el 5 hasta el 25. Guardado automático local, con partidas independientes en modo clásico y relajado. Efectos: rebote direccional (3 s), cuchillo (4 s), aceleraciones 1,50× / 1,75× / 2× / 2,25× (4 s) y ralentizaciones 0,50× / 0,75× (6 s). Orden aleatorio que favorece la alternancia de categorías. Sonido y pantalla completa. Incluye modo clásico y relajado, niveles procedurales, ladrillos resistentes, récord local y textos en español e inglés. Sin publicidad ni rastreo.

Para probarlo, descarga el artefacto de una compilación correcta en [Actions](https://github.com/usertion/BrickBurrow/actions), descomprímelo e instala el APK. Es una versión alfa de pruebas; todavía no está validada en dispositivos reales. La firma de depuración puede cambiar entre compilaciones, por lo que quizá debas desinstalar la anterior.

## Roadmap / Hoja de ruta

- [x] Core gameplay / Mecánica principal
- [x] Original level generation / Generación original de niveles
- [x] First Android device test / Primera prueba en Android (0.1.0)
- [x] Hold-to-play, cycling power paddle, introductory levels and sound / Control por pulsación, pala de poderes, niveles iniciales y sonido
- [x] Multiball, progressive powers and local session saves / Multibola, poderes progresivos y guardado local
- [ ] Validate new powers and save/resume on Android / Validar nuevos poderes y guardado en Android
- [ ] Stable signed releases and F-Droid / Versiones firmadas estables y F-Droid

## License / Licencia

GPL-3.0-or-later. See [LICENSE](LICENSE). Godot Engine is distributed under its own MIT license.
