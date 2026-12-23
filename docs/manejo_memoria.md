# Manejo de memoria: etapa 3

Este documento explica la memoria que ya existe en `src/main.asm`, `src/entrada/validaciones.asm`, `src/generador/aleatorio.asm` y ambos modos implementados. Se actualizará con cada etapa; no describe buffers o rutinas que todavía no se implementaron.

## Secciones del proceso

- `.data` en `main.asm` contiene tres mensajes constantes. `equ` calcula sus longitudes al ensamblar, por lo que no se duplica una longitud escrita a mano.
- `.bss` en `main.asm` reserva `TAM_BUFFER_ENTRADA`, actualmente 128 bytes. La entrada válida ocupa hasta 127 caracteres y un byte final NUL.
- `.bss` en `validaciones.asm` reserva `byte_temporal` (1 byte), usado para recibir cada carácter antes de copiarlo al buffer del llamador. Es memoria del proceso, no forma parte de `puntos.txt`.
- `.bss` en `temporizador.asm` reserva `reloj_ts` (16 bytes como `timespec`), `descriptor_poll` (4 bytes), dos campos de 16 bits para eventos/resultado, un byte temporal y un buffer de entrada temporizada de 128 bytes.
- `.bss` en `estadisticas/archivos.asm` reserva 160 bytes para serializar una línea, 32 bytes para dígitos temporales y 4096 bytes para leer el archivo.
- `.bss` en `estadisticas/puntuaciones.asm` reserva `25 × 48 = 1200` bytes para registros parseados. `ordenamiento.asm` reserva un registro temporal de 48 bytes para inserción estable.
- `estadisticas/puntuaciones.asm` añade `buffer_dos_digitos` de 2 bytes para emitir día, mes, hora, minuto y segundo con cero inicial cuando corresponde.
- `interfaz/menu.asm` y `interfaz_sonido/sonidos.asm` guardan cadenas y vectores `argv` en `.data`; los punteros `dq` de `execve` apuntan a rutas terminadas en NUL. No reservan buffers grandes ni usan asignación dinámica.
- `.data` en `modo_clasico.asm` contiene prompts y mensajes con longitudes calculadas por `equ`.
- Los modos no reservan buffers propios: usan `buffer_numero` (128 bytes) y `buffer_decimal` (32 bytes) centrales dentro de `validaciones.asm`. Eso evita duplicar reservas; el programa llama estas rutinas secuencialmente.
- `.text` contiene instrucciones ejecutables y no se usa para almacenar datos editables.

## Acceso y límites del buffer

`leer_linea` recibe `RDI = buffer` y `RSI = capacidad`. Guarda esos valores en `R12` y `R13`, y mantiene la longitud en `R14`. En cada syscall, el kernel deposita un byte en `byte_temporal`. LF termina la línea. Un byte normal se copia a `[R12 + R14]` solo si `R14 < capacidad - 1`; así queda espacio para el NUL. La suma `R12 + R14` avanza una posición por carácter. Si se completa el espacio, descarta hasta LF y devuelve `ESTADO_BUFFER_LLENO`; la próxima lectura comienza con una línea limpia.

Este esquema evita escribir fuera del buffer incluso si el usuario pega una línea larga. Con capacidad 128, la rutina puede conservar 127 caracteres más NUL. La memoria se reutiliza en cada llamada; el contenido anterior deja de ser válido cuando se sobrescribe. El buffer de entrada pertenece al llamador y la rutina no lo libera.

`parsear_entero` recibe la dirección y longitud explícita, lee `[RDI + RCX]` solo mientras `RCX < RSI`, y no depende de encontrar un NUL. Acumula el decimal en `RAX`, comprueba dígitos y limita el valor a `MAX_RANGO_JUEGO`. Al fallar devuelve `ESTADO_ERROR` en `RDX`.

## Memoria y registros del modo clásico

`jugar_clasico` conserva inferior, superior, objetivo, semilla e intentos en `R12`, `R13`, `RBX`, `R14` y `R15`. Al entrar guarda esos cinco registros con `PUSH`; esto deja `RSP` alineado para sus llamadas; los restaura en orden inverso antes de `RET`. `leer_entero_rango` también salva cinco registros para mantener vivos el prompt y los límites mientras llama a las rutinas de E/S. No necesita reservar variables locales en stack.

`imprimir_entero` escribe los dígitos hacia atrás desde el final de `texto_numero`: cada división por 10 deja el resto decimal en `RDX`, que se convierte a ASCII y se almacena una posición antes. El puntero inicial y la longitud resultante se pasan a `escribir`; el contenido fuera de ese tramo no se lee.

El generador no reserva buffers. `RDTSC` entrega el contador de ciclos en `EDX:EAX`; el código lo combina en `RAX`, mezcla la semilla y divide por el tamaño del intervalo inclusivo. El residuo en `RDX` está entre cero y tamaño menos uno, y al sumarle el límite inferior queda dentro del rango. Si los límites son iguales, el divisor es 1, así que no hay división por cero.

`jugar_desafio` conserva el objetivo, límites, semilla, máximo e intentos en registros preservados. Como guarda seis registros al entrar, resta ocho bytes adicionales para recuperar la alineación de pila de 16 bytes antes de llamar a otros procedimientos; libera esa reserva antes de restaurar registros. `RBP` lleva los intentos usados y `R15` el máximo. Tras cada fallo válido calcula restantes como `R15 - RBP`; cuando `RBP == R15`, termina y revela objetivo e intentos usados.

El modo Contrarreloj conserva objetivo (`RBX`), límites (`R12/R13`), semilla (`R14`), deadline (`R15`) e intentos (`RBP`). También salva seis registros y ajusta ocho bytes para alinear la pila durante llamadas. `leer_linea_tiempo` utiliza un `pollfd` estático de 8 bytes (`fd`, eventos y reeventos) y un `timespec` de 16 bytes. Calcula el tiempo monotónico actual, pasa a `poll` solo los milisegundos que faltan y lee un carácter después de que el descriptor esté listo. Comprueba el deadline antes del byte siguiente. Si la línea excede capacidad, descarta el resto mediante el mismo mecanismo con timeout.

Al vencer el tiempo, el modo ejecuta `ioctl(TCFLSH, TCIFLUSH)` para eliminar una línea parcial que el terminal canónico aún mantenga. Si stdin no es una terminal, ese ioctl puede fallar; el resultado se ignora y el juego igualmente retorna al menú. Como en las demás rutinas, buffers estáticos y reloj compartido hacen que esta implementación sea secuencial, no reentrante.

## Archivos y estadísticas

`registrar_partida` construye una línea en `buffer_registro`, cuyo cursor máximo está acotado por 160 bytes. Convierte cada entero en `buffer_digitos` (32 bytes) y copia únicamente los dígitos generados. Después usa `openat` con `O_APPEND`, recorre escrituras parciales con el descriptor, y lo cierra incluso si falla una escritura. El archivo en disco conserva los datos después de salir; los buffers de serialización son temporales del proceso.

`cargar_archivo_puntos` llena `buffer_archivo` hasta 4096 bytes, EOF o capacidad. `cargar_registros_parseados` recorre los bytes devueltos sin asumir NUL, valida modalidad, delimitadores, números y resultado, y solo cuenta una fila después de completar sus siete campos. Los registros se almacenan en slots de 48 bytes: modalidad en offset 0, resultado en 1, intentos en 8, métrica en 16, límites en 24/32 y epoch UTC en 40. El arreglo se ordena in-place; `registro_temporal` conserva una fila durante cada inserción.

El módulo de sonidos llama `fork`; el hijo usa `execve` con `argv` estático para ejecutar `/usr/bin/aplay -q recursos/<sonido>.wav`; el padre usa `wait4` y recupera el PID guardado en `R12`. `R12` se preserva según ABI. Si el reproductor o el WAV no existe, el hijo sale con 127 y el juego continúa. La reproducción dura lo que dura el WAV y por eso el padre espera antes de volver al menú.

`esperar_enter` reutiliza `buffer_numero` después de imprimir el mensaje final; no reserva un segundo buffer. `mostrar_numero_intento` conserva el ordinal en `RBX` mientras imprime el prefijo y el número. La conversión de epoch a fecha civil usa 32 bytes locales del stack en `imprimir_fecha_utc`; mantiene año/mes/día y hora en registros y completa el formato con el buffer de 2 bytes.

## Pila y registros

Linux entrega el control en `_start`; allí no hay prólogo de función C. Las llamadas propias usan la ABI System V AMD64. `CALL` guarda la dirección de retorno en la pila y `RET` la recupera. En `leer_linea`, tres `PUSH` guardan `R12`, `R13` y `R14`; antes de `RET`, los tres `POP` restauran exactamente esos valores. `RSP` señala el tope de la pila. No se usa `RBP` como marco porque esta rutina no necesita variables locales en stack.

`R12–R14` son registros preservados por ABI, por eso la rutina los guarda antes de usarlos. `RAX`, `RCX`, `RDX`, `RDI`, `RSI` y `R8–R11` son temporales. `syscall` usa `RAX` para el número y `RDI, RSI, RDX` para los argumentos; destruye `RCX` y `R11`. `parsear_entero` guarda el índice en `RCX` y solo lo usa entre syscalls, así no lo pierde.

El buffer de entrada y el temporal son memoria estática del proceso. Los valores temporales en registros y pila no persisten al terminar. El futuro archivo `data/puntos.txt` estará en disco y se administrará mediante descriptores aparte.

## Riesgos conocidos en esta etapa

- `byte_temporal` hace que `leer_linea` no sea reentrante: dos llamadas simultáneas compartirían ese byte. El programa actual es secuencial y no crea hilos.
- `read` interrumpido por una señal devuelve error en esta versión; más adelante se puede reintentar ante `-EINTR`.
- La mezcla `RDTSC` + semilla y reducción por residuo no es criptográfica y puede tener sesgo de módulo; no debe usarse para seguridad.
- `escribir` gestiona escrituras parciales y detecta error, pero la demostración no propaga un fallo de salida a un mensaje alternativo.
- El parser acepta solo enteros decimales no negativos. Los límites por modalidad se validarán aparte mediante `validar_rango`.
