# BrickBurrow

**Break. Bounce. Explore.**

An Android-first, free and open-source brick breaker built with Godot 4.3. Break through orbital mazes, diagonal structures and spirals. No ads, tracking, accounts or network permissions.

## Android alpha

- Portrait touch controls: tap to launch and drag to move the paddle.
- Classic mode (five lives) and relaxed mode (unlimited lives).
- Procedural levels, three brick strengths, local high score.
- English and Spanish UI.
- Package: `io.github.usertion.brickburrow`.

### Install

Open [GitHub Actions](https://github.com/usertion/BrickBurrow/actions), select a successful **Android APK** run and download the BrickBurrow Android artifact. Unzip it and install the APK. This is an experimental debug build, not a stable release. Debug signing keys generated per run are not suitable for updates; uninstall the previous alpha if Android reports a signature mismatch (local data will be lost).

### Build from source

Use Godot 4.3 stable with its matching export templates, Java 17 and the Android SDK. Import `project.godot`, open the Android export preset and export with debug signing. See [Godot Android export documentation](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html).

## Español

BrickBurrow es un rompeladrillos libre para Android. Toca para lanzar y arrastra para mover la pala. Incluye modo clásico y relajado, niveles procedurales, ladrillos resistentes, récord local y textos en español e inglés. Sin publicidad ni rastreo.

Para probarlo, descarga el artefacto de una compilación correcta en [Actions](https://github.com/usertion/BrickBurrow/actions), descomprímelo e instala el APK. Es una versión alfa de pruebas; todavía no está validada en dispositivos reales. La firma de depuración puede cambiar entre compilaciones, por lo que quizá debas desinstalar la anterior.

## Roadmap / Hoja de ruta

- [x] Core gameplay / Mecánica principal
- [x] Original level generation / Generación original de niveles
- [ ] Android device testing / Pruebas en dispositivos Android
- [ ] Multiball, sound and effects / Multibola, sonido y efectos
- [ ] Stable signed releases and F-Droid / Versiones firmadas estables y F-Droid

## License / Licencia

GPL-3.0-or-later. See [LICENSE](LICENSE). Godot Engine is distributed under its own MIT license.
