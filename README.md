# Proyecto 05 — Juego de adivinanza NASM x86-64

## Estado del desarrollo

El trabajo se organiza en etapas. Las etapas 1 y 2 definieron arquitectura, estructura y convenciones. Las etapas 3 a 7 implementan validaciones, generación aleatoria, los tres modos y persistencia de puntuaciones.

La carpeta de trabajo no contenía `Proyecto-05.pdf` al iniciar el análisis. Por ello, este diseño se basa en el enunciado recibido y deberá contrastarse con el PDF cuando esté disponible.

## Objetivo

Implementar un juego de adivinanza modular para Linux x86-64, ensamblado con NASM en formato ELF64, con tres modalidades, persistencia de resultados y documentación didáctica del manejo de memoria.

## Estructura del proyecto

La estructura solicitada se conserva, con una ampliación pequeña: `estadisticas/ordenamiento.asm` tendrá la responsabilidad explícita de ordenar registros sin mezclarla con entrada/salida de archivos. `comunes/` contendrá convenciones y definiciones compartidas, no lógica específica de un modo.

```text
Proyecto-05/
├── README.md
├── Makefile
├── .gitignore
├── src/
│   ├── main.asm
│   ├── interfaz/menu.asm
│   ├── juego/{modo_clasico,modo_contrareloj,modo_desafio}.asm
│   ├── generador/aleatorio.asm
│   ├── entrada/validaciones.asm
│   ├── tiempo/temporizador.asm
│   ├── estadisticas/{archivos,puntuaciones,ordenamiento}.asm
│   ├── interfaz_sonido/sonidos.asm
│   └── comunes/{constantes.inc,macros.inc}
├── build/                 # objetos y ejecutable generados
├── data/puntos.txt        # datos persistentes; creado si falta
├── recursos/{victoria,derrota}.wav
├── tests/{pruebas_entrada,pruebas_clasico,pruebas_contrareloj,pruebas_desafio,
│         pruebas_puntuaciones,pruebas_interfaz_sonido,pruebas_integracion}.md
└── docs/{arquitectura,manejo_memoria}.md
```

No se creó `comunes/memoria.asm`: las reservas actuales son estáticas y cada buffer tiene un propietario claro; no hay asignación/liberación dinámica que centralizar. Los directorios `build/` y `data/` se usan relativos a la raíz del proyecto.

Las convenciones para llamadas, registros, macros, límites de buffer e inclusión de archivos están en [docs/convenciones.md](docs/convenciones.md). `validaciones.asm` ofrece entrada y conversión compartidas; `temporizador.asm` implementa reloj monotónico y lectura con `poll`; las modalidades están en `src/juego/`. El menú ANSI permite elegir los tres modos. Casos: [Clásico](tests/pruebas_clasico.md), [Desafío](tests/pruebas_desafio.md), [Contrarreloj](tests/pruebas_contrareloj.md) e [interfaz/sonidos](tests/pruebas_interfaz_sonido.md).

El análisis de memoria de esta etapa, con capacidades y accesos concretos, está en [docs/manejo_memoria.md](docs/manejo_memoria.md).

## Requisitos, compilación y ejecución

Se requiere Linux x86-64, NASM, GNU Make y GNU binutils (`ld`). `aplay` es opcional para escuchar los WAV. Desde la raíz del proyecto:

```sh
cd Proyecto-05
make
./build/adivinanza
```

El menú ofrece Clásico, Desafío, Contrarreloj, Puntuaciones y Salir. Ejecuta desde esta carpeta porque las rutas `data/puntos.txt` y `recursos/*.wav` son relativas.

### Ejemplo de uso esperado

```text
Opcion: 1
Limite inferior (0..2147483647): 1
Limite superior (0..2147483647): 10
Semilla (0..2147483647): 42
Tu intento: 5
El numero secreto es mayor.
Tu intento: ...
Correcto. Intentos: 2
Numero generado: 8
Presione ENTER para continuar...
```

El objetivo concreto cambia con `RDTSC`; las entradas y salidas anteriores ilustran el flujo, no una partida ejecutada en este entorno.

## Responsabilidades y dependencias

| Módulo | Responsabilidad | Depende de |
|---|---|---|
| `main.asm` | Arranque, bucle principal y despacho de opción | menú, juegos, puntuaciones |
| `interfaz/menu.asm` | Mostrar menú, solicitar opción y presentar mensajes | validaciones, constantes |
| `entrada/validaciones.asm` | Lectura de línea, conversión decimal y validación de rango | llamadas Linux `read`/`write` |
| `generador/aleatorio.asm` | Semilla del usuario + `RDTSC`, número dentro de límites | constantes |
| `juego/modo_*.asm` | Reglas y ciclo de cada modalidad | entrada, generador, tiempo (si aplica), puntuaciones |
| `tiempo/temporizador.asm` | Tiempo monotónico y lectura con deadline mediante `poll` | syscalls Linux directas |
| `estadisticas/archivos.asm` | Abrir, leer/escribir y cerrar `data/puntos.txt` | buffers, llamadas Linux |
| `estadisticas/ordenamiento.asm` | Orden estable por métrica comparable | registros en memoria |
| `estadisticas/puntuaciones.asm` | Registrar y presentar clasificación | archivos, ordenamiento |
| `interfaz_sonido/sonidos.asm` | Intentar reproducir sonidos de resultado | recursos y herramienta externa opcional |
| `comunes/*.inc` | Constantes, macros y contrato compartido | — |

## Contrato entre módulos

Se usa la ABI System V AMD64 para procedimientos internos: argumentos enteros/punteros en `RDI, RSI, RDX, RCX, R8, R9`; retorno entero en `RAX`. Los registros `RBX, RBP, R12–R15` son preservados por quien los use; los demás son temporales. Cada fuente incluye `constantes.inc` y declara `global`/`extern` según corresponda.

Contratos principales implementados:

- `leer_entero_rango(prompt, longitud, mínimo, máximo)` repite hasta obtener un valor válido y lo devuelve en `RAX`.
- `leer_entero_tiempo(prompt, longitud, mínimo, máximo, deadline_ms)` devuelve el valor en `RAX` y estado en `RDX` (éxito, timeout, EOF o error).
- `generar_aleatorio(inferior, superior, semilla)` retorna un entero inclusivo en `[inferior, superior]`; el llamador valida `inferior <= superior`.
- Cada `jugar_*` gestiona sus reglas y llama a persistencia al concluir; devuelve estado en `RAX`.
- `registrar_partida(modalidad, intentos, metrica, inferior, superior, resultado)` anexa una línea con epoch UTC y cierra el descriptor.
- `cargar_archivo_puntos()` informa bytes en `RAX` y estado en `RDX`; `cargar_registros_parseados()` valida hasta 25 filas antes de ordenar.

La implementación usa syscalls Linux directas y no enlaza libc. Para `clock_gettime`/`poll`, los números están definidos para Linux x86-64 y documentados en `constantes.inc`.

## Flujo general y modalidades

1. Inicializar estado y mostrar el menú.
2. Validar la opción; los modos piden límites y semilla, además de tiempo o intentos donde aplica.
3. Generar un objetivo inclusivo y ejecutar el ciclo de intentos, mostrando pistas.
4. En contrarreloj, medir tiempo con reloj monotónico y comprobar entrada con espera no bloqueante/`poll` para que el vencimiento se detecte durante la espera.
5. En desafío, detenerse al acertar o alcanzar el máximo de intentos.
6. Mostrar resultado; cada modo persiste sus resultados registrados en `data/puntos.txt` (Clásico registra la victoria; Desafío y Contrarreloj registran victoria o derrota).
7. La opción 4 carga, valida, ordena y colorea registros; la opción 5 termina.

Clásico repite intentos válidos hasta acertar y da pistas de mayor/menor. Desafío termina al acertar o alcanzar el máximo configurado (1–1 000 000). Contrarreloj fija un límite de 1–86 400 segundos después de la configuración; `poll` y `CLOCK_MONOTONIC` evitan que la espera del intento bloquee el timeout.

## Generación aleatoria

`generar_aleatorio` recibe mínimo, máximo y semilla en `RDI`, `RSI`, `RDX`. `RDTSC` devuelve el contador de ciclos en `EDX:EAX`; el módulo lo compone en 64 bits, mezcla la semilla con XOR, calcula el residuo respecto al tamaño inclusivo del intervalo y suma el mínimo. El intervalo unitario produce divisor 1, nunca cero. La técnica no es criptográfica y `% tamaño` puede introducir sesgo; el generador solo sirve para este juego.

## Persistencia y clasificación

Cada línea usa `modalidad;intentos;metrica;inferior;superior;resultado;epoch_utc`. El último campo contiene segundos Unix UTC, una fecha/hora precisa y portable que se puede convertir a texto con `date -u -d @<epoch>`. El lector acepta hasta 4096 bytes y 25 registros válidos; descarta líneas mal formadas. Si `puntos.txt` falta, la lista se considera vacía.

La clasificación se ordena globalmente por intentos ascendentes. En empate pone victorias antes que derrotas, después ordena por modalidad; si siguen empatados en Contrarreloj, más segundos restantes gana. Los segundos no se comparan con intentos. El primer registro se marca verde con “MEJOR PUNTAJE”, los intermedios amarillos y el último rojo con “PEOR PUNTAJE”. La fila imprime modalidad, intentos, promedio con sufijo `i` o segundos con sufijo `s`, fecha UTC legible, rango y resultado.

## Interfaz y sonidos

El menú usa secuencias ANSI y un marco ASCII. Las partidas reproducen los WAV de `recursos/` con `/usr/bin/aplay -q` mediante `fork`/`execve`/`wait4`. `aplay` es opcional: si no está instalado, la partida continúa sin sonido. Ejecuta desde la raíz `Proyecto-05` para que las rutas relativas de datos y recursos se resuelvan correctamente.

## Manejo de memoria

El análisis ampliado está en [docs/manejo_memoria.md](docs/manejo_memoria.md). En esta implementación, `.data` contiene mensajes, colores y rutas; `.bss` reserva buffers y registros temporales; `.text` contiene procedimientos. El stack conserva direcciones de retorno y registros preservados alrededor de `CALL`/`RET`; `RSP` es su tope. Se guardan registros como `RBX`, `RBP` y `R12–R15` cuando las rutinas los usan, y se mantiene alineación de 16 bytes antes de llamadas ABI.

Ejemplo del código real: `buffer_numero` reserva 128 bytes; `leer_entero_rango` permite hasta 127 caracteres y deja un byte para NUL. `buffer_archivo` reserva 4096 bytes, `registros` reserva `25 × 48 = 1200` bytes y el formato de fecha usa 2 bytes reutilizables. Son memoria del proceso y desaparecen al terminar. `data/puntos.txt` es un archivo persistente en disco, manejado con descriptor `openat`/`read`/`write`/`close`.

## Etapas y verificación

1. Análisis, planificación y arquitectura (completada).
2. Estructura de carpetas y convenciones de programación (completada).
3. Entrada, salida y validaciones (implementada).
4. Generación aleatoria y modo clásico (implementada).
5. Modo desafío (implementado).
6. Temporizador y modo contrarreloj (implementados).
7. Archivos, estadísticas y ordenamiento (implementados).
8. **Interfaz y sonidos (implementados; ejecución multimedia pendiente en Linux con aplay).**
9. Integración y revisión estática completadas; enlace y pruebas funcionales pendientes de un Linux de desarrollo.
10. **Documentación técnica final (completada; pendiente ejecutar pruebas funcionales Linux).**

La Etapa 9 completó ensamblado estricto, formato ELF64 y cierre estático de símbolos. El enlace integrado y las pruebas interactivas siguen pendientes: este entorno no tiene toolchain Linux de desarrollo. Los resultados esperados y comandos reproducibles están en [tests/pruebas_integracion.md](tests/pruebas_integracion.md); no se reportan como pruebas ejecutadas.

## Verificación realizada

- NASM 2.16 ensambló las 12 fuentes con `-w+all -Werror` sin advertencias.
- `readelf` confirmó objetos ELF64 para x86-64.
- Se revisó que todas las referencias externas entre objetos tengan definición en el conjunto del Makefile.
- Se verificaron cabeceras y parámetros de ambos WAV.
- No se ejecutó el enlace ELF final ni el programa, por falta de `make`/`ld` en el Linux disponible. Los casos dinámicos están pendientes.

## Enfoque didáctico

El código se comentará en español con la finalidad de instrucciones, registros y decisiones importantes. Para cada procedimiento se documentarán parámetros, registros utilizados y preservados, retorno, dependencias e interacción con memoria. El apartado de memoria distinguirá la memoria del proceso de los datos persistentes en disco e incluirá capacidades, contenido y vida útil de cada buffer, así como ejemplos tomados del código final. Se evitará asignación dinámica salvo que una necesidad concreta la justifique.

## Limitaciones y decisiones por confirmar

- Falta contrastar este diseño con `Proyecto-05.pdf`.
- `RDTSC` no es una fuente criptográficamente segura y el mapeo por residuo puede sesgar ligeramente algunos rangos.
- El archivo de puntuaciones tiene límites estáticos: 4096 bytes por lectura y 25 registros parseados.
- `epoch_utc` es segundos Unix y el parser numérico actual acepta hasta `2147483647`; el formato requiere ampliar el parser antes de enero de 2038.
- `aplay` y un dispositivo de audio son opcionales; la reproducción espera al proceso hijo mientras dura el WAV.
- La ejecución integrada no está validada todavía en Linux; falta completar los casos de [pruebas_integracion.md](tests/pruebas_integracion.md).
- El PDF de referencia no estaba en el workspace y queda pendiente contrastar los requisitos exactos.
