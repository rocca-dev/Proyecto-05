# Pruebas de interfaz y sonidos (Etapa 8)

## Compilación en Linux x86-64

```sh
make clean
make
```

## Casos manuales esperados

| Caso | Acción | Resultado esperado |
|---|---|---|
| Menú | Iniciar el programa en una terminal compatible con ANSI | Marco cian, opciones en colores y prompt visible |
| Opción inválida | Escribir `8` o texto | Informa entrada inválida y vuelve a mostrar el prompt |
| Victoria | Completar una partida ganada | Mensaje verde y tono ascendente de `victoria.wav` si `aplay` está instalado |
| Derrota de desafío | Agotar intentos | Mensaje rojo y tono descendente de `derrota.wav` si `aplay` está instalado |
| Contrarreloj agotado | Esperar el vencimiento | Mensaje rojo y sonido de derrota |
| Sin `aplay` | Ejecutar en Linux sin el reproductor | La partida continúa; el proceso hijo falla y termina sin detener el juego |
| Recursos ausentes | Renombrar temporalmente un WAV en Linux | El fallo de `execve` no detiene la partida |

Los WAV son PCM mono de 16 bits a 22050 Hz y 0,6 s. Su generación no necesita dependencias en tiempo de ejecución.
