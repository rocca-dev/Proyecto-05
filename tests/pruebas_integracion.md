# Integración y verificación final

## Comprobaciones estáticas realizadas en el entorno de desarrollo

- Los 12 archivos `.asm` se ensamblaron con NASM a ELF64.
- El ensamblado estricto con `-w+all -Werror` terminó sin advertencias.
- `readelf` confirmó clase ELF64, máquina x86-64 y tipo relocatable en los objetos.
- Todas las referencias externas entre objetos tienen una definición global dentro del conjunto del Makefile.
- Los WAV se validaron como PCM mono de 16 bits a 22050 Hz.

## Comprobaciones funcionales pendientes en Linux x86-64

En la raíz del proyecto, ejecutar:

```sh
make clean
make
./build/adivinanza
```

Luego comprobar cada ruta:

1. Menú: opciones inválidas, retorno al menú y salida con `5`.
2. Clásico: ordinal de intento, rango unitario, pistas, objetivo final, pausa Enter y persistencia.
3. Desafío: restantes antes de cada jugada, ordinal, victoria/derrota, objetivo final, pausa y persistencia.
4. Contrarreloj: ordinal/temporizador, victoria y timeout con objetivo, pausa, entrada parcial y limpieza de terminal.
5. Puntuaciones: archivo ausente/vacío, registro corrupto, orden global por intentos, rótulos, fecha legible y colores.
6. Sonido: con y sin `/usr/bin/aplay`.

## Restricción del entorno actual

Este espacio de trabajo corre en Windows. NASM genera objetos ELF64 y se pudo revisar el cierre estático de símbolos. WSL solo expone aquí la distribución `docker-desktop`, sin `make`, NASM ni `ld`; además, el Docker daemon no está iniciado. El enlazador Windows disponible es MinGW (PE/COFF). Por eso no se afirma que `make` haya enlazado ni que se hayan ejecutado las pruebas interactivas. La integración funcional sigue pendiente de ejecutar estos casos en un Linux de desarrollo.
