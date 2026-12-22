# Arquitectura — Proyecto 05

## Alcance

Este documento registra el diseño de la Etapa 1. Está basado en el enunciado suministrado; `Proyecto-05.pdf` no estaba presente en el espacio de trabajo al planificar.

## Estructura

```text
src/main.asm                         Coordinación y ciclo principal
src/interfaz/menu.asm               Menú, colores y mensajes
src/entrada/validaciones.asm        Lectura de líneas y validación numérica
src/generador/aleatorio.asm         Semilla, RDTSC y mapeo al rango
src/juego/modo_clasico.asm          Partida sin límite especial
src/juego/modo_contrareloj.asm      Partida limitada por tiempo
src/juego/modo_desafio.asm          Partida limitada por intentos
src/tiempo/temporizador.asm         Reloj monotónico y espera de entrada
src/estadisticas/archivos.asm       Persistencia en data/puntos.txt
src/estadisticas/puntuaciones.asm   Registro y presentación
src/estadisticas/ordenamiento.asm   Orden por métricas de modalidad
src/interfaz_sonido/sonidos.asm     Reproducción opcional de WAV
src/comunes/constantes.inc          Tamaños, estados y códigos compartidos
src/comunes/macros.inc              Ayudas de ensamblado pequeñas
src/comunes/memoria.asm             Utilidades compartidas de buffers, si aplica
```

## Dependencias y flujo

`main` despacha las opciones del menú. Los tres modos comparten generación, validación e interfaz; contrarreloj agrega temporizador. Los modos entregan un registro de partida al módulo de puntuaciones, que delega persistencia y ordenamiento. La reproducción de sonido es posterior al resultado y no debe impedir el retorno al menú si falla.

El diseño inicial consideró llamar a `clock_gettime(CLOCK_MONOTONIC)` y `poll` mediante libc. La Etapa 6 eligió syscalls directas para mantener el ejecutable independiente de libc y definió la política de entrada parcial y expiración.

**Actualización de Etapa 6:** se implementó la alternativa con syscalls Linux directas (`clock_gettime` número 228, `poll` número 7, `ioctl` número 16), sin libc. `leer_linea_tiempo(buffer, capacidad, deadline_ms)` devuelve longitud en `RAX` y estado en `RDX`; `leer_entero_tiempo(prompt, longitud, mínimo, máximo, deadline_ms)` devuelve valor validado o el estado de expiración. El modo Contrarreloj comienza el deadline después de la configuración y comprueba vencimiento mientras espera la línea.

**Actualización de Etapa 8:** `interfaz/menu.asm` dibuja el menú ANSI y `interfaz_sonido/sonidos.asm` lanza `aplay` opcional con WAV separados para victoria/derrota. El ejecutable no depende de una shell ni de libc para audio.

## Convención de llamada

Los procedimientos siguen System V AMD64. Los seis primeros argumentos se pasan en `RDI, RSI, RDX, RCX, R8, R9`; enteros y punteros de retorno en `RAX`. `RBX`, `RBP`, `R12`, `R13`, `R14` y `R15` deben conservarse si el procedimiento los modifica. Los registros restantes son caller-saved. En cada llamada se mantiene la alineación de pila requerida por ABI. Las interfaces implementadas se describen en el README y en los comentarios de cada fuente.

## Puntuaciones

La clasificación se separa por modalidad para no comparar unidades incompatibles. En cada modo se ordenan victorias antes que derrotas y luego por menos intentos; en Contrarreloj, más segundos restantes desempata. El registro persiste fecha/hora como segundos Unix UTC, rango y resultado. El formato implementado es `modalidad;intentos;metrica;inferior;superior;resultado;epoch_utc`.

## Decisiones pendientes

1. Confirmar requisitos contra el PDF.
2. Probar la persistencia y el ordenamiento en Linux con el archivo real.
3. Revisar si el límite de 25 registros y la presentación epoch UTC satisfacen la pauta del curso.

## Método de entrega por etapas

El proyecto se desarrollará en diez etapas: (1) análisis y arquitectura; (2) estructura y convenciones; (3) E/S y validaciones; (4) generador y clásico; (5) desafío; (6) temporizador y contrarreloj; (7) persistencia, estadísticas y ordenamiento; (8) interfaz y sonidos; (9) integración y pruebas; (10) documentación final. Cada etapa debe explicar conceptos, listar archivos, entregar contenido completo de los archivos modificados, describir procedimientos y memoria, y dar comandos y resultados esperados para comprobarlo. No se avanzará dando por integrado un módulo sin verificación.

**Estado de Etapa 9:** ensamblado estricto de los 12 fuentes, formato ELF64 y cierre estático de referencias revisados. Falta enlazar y ejecutar las rutas funcionales porque no hay toolchain Linux de desarrollo disponible en el entorno actual.

La documentación de memoria deberá corresponder al código concreto: secciones `.data`, `.bss` y `.text`, pila y ABI, punteros, buffers con capacidad/contenido/uso, reutilización y límites, además de distinguir memoria del proceso y archivo persistente. Se explicarán `RSP`, `RBP`, `PUSH`, `POP`, `CALL` y `RET` cuando aparezcan en la implementación.
