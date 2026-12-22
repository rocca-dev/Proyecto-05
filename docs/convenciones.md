# Estructura y convenciones de programación

Esta es la Etapa 2. Se preparan carpetas e includes comunes; todavía no contiene los procedimientos funcionales del juego.

## Estructura creada

```text
src/
├── main.asm
├── interfaz/menu.asm
├── juego/{modo_clasico,modo_contrareloj,modo_desafio}.asm
├── generador/aleatorio.asm
├── entrada/validaciones.asm
├── tiempo/temporizador.asm
├── estadisticas/{archivos,puntuaciones,ordenamiento}.asm
├── interfaz_sonido/sonidos.asm
└── comunes/{memoria.asm,constantes.inc,macros.inc}
```

Los directorios de módulos se crean junto con esta etapa. Los archivos `.asm` se añadirán con su implementación en las etapas correspondientes para que no haya módulos vacíos que parezcan funcionales.

## Convenciones

- Sintaxis NASM, destino `ELF64`, sistema Linux x86-64.
- Etiquetas y procedimientos en `snake_case`; constantes en mayúsculas con prefijo contextual cuando convenga.
- Comentarios en español explican el propósito de bloques e instrucciones delicadas.
- Una rutina documenta argumentos en registros, resultado, registros modificados/preservados y efectos sobre memoria.
- Convención System V AMD64 para llamadas internas y externas. `RDI, RSI, RDX, RCX, R8, R9` llevan los primeros argumentos; `RAX` lleva el retorno entero.
- El procedimiento que modifica `RBX`, `RBP` o `R12–R15` debe restaurarlos antes de retornar. `RAX`, `RCX`, `RDX`, `RSI`, `RDI` y `R8–R11` son temporales y pueden ser modificados.
- Antes de `call` a una función ABI, `RSP` debe cumplir la alineación de 16 bytes requerida en el punto de llamada. El prólogo/epílogo de cada rutina se explicará junto con su uso real.
- Syscalls Linux usan `RAX` para el número y `RDI, RSI, RDX, R10, R8, R9` para argumentos. `syscall` puede modificar `RCX` y `R11`; se comprobarán retornos negativos como errores.
- El temporizador usa syscalls directas de Linux x86-64: `poll` (7), `ioctl` (16) y `clock_gettime` (228). Sus estructuras (`pollfd` de 8 bytes y `timespec` de 16 bytes) tienen tamaño reservado explícitamente en `.bss`.
- Una lectura nunca se supone completa: se procesa el número real de bytes devuelto. Cada buffer tiene capacidad declarada y se valida el índice antes de escribir.
- Las macros `LEER` y `ESCRIBIR` solo preparan y ejecutan un syscall. No garantizan transferencia completa, validación de parámetros ni preservación de registros.
- La memoria reservada en `.bss` pertenece al proceso y no persiste al terminar. `data/puntos.txt` es almacenamiento externo persistente.
- Los registros de puntuación se leen en un bloque acotado de 4096 bytes y hasta 25 filas parseadas. Cada fila debe contener siete campos delimitados; cualquier campo fuera de formato se ignora hasta el siguiente salto de línea.

## Constantes y buffers iniciales

`src/comunes/constantes.inc` centraliza números de syscall, descriptores, estados y capacidades. Se plantean 128 bytes para una entrada, 512 para salida, 4096 para lectura de archivo y hasta 25 registros parseados de 160 bytes por línea. Estos límites se revisarán al implementar el formato y el parser; nunca deben tratarse como una invitación a leer más bytes de los reservados.

`src/comunes/macros.inc` define envoltorios de lectura y escritura. Por expansión, no reservan memoria y no crean un `CALL`/`RET`; el buffer apuntado por RSI debe existir previamente.

## Inclusión de archivos

Desde la raíz `Proyecto-05`, los fuentes incluirán los archivos compartidos con rutas estables, por ejemplo:

```nasm
%include "src/comunes/constantes.inc"
%include "src/comunes/macros.inc"
```

NASM se ejecutará desde la raíz del proyecto para que las rutas relativas se resuelvan igual en todos los módulos. El Makefile de integración fijará ese directorio de trabajo.

## Comprobación de esta etapa

No hay ejecutable que probar todavía. En Linux, se puede inspeccionar la estructura con `find Proyecto-05 -maxdepth 4 -type f`. La compilación de los includes se comprobará al crear el primer módulo ejecutable.
