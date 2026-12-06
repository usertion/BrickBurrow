# BrickBurrow

**Break. Bounce. Explore.**

An Android-first, free and open-source brick breaker built with Godot 4.3. Break through orbital mazes, diagonal structures and spirals. No ads, tracking, accounts or network permissions.

## Android alpha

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
