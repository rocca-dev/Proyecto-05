# Pruebas del modo Contrarreloj (Etapa 6)

## Compilación en Linux x86-64

```sh
make clean
make
```

## Casos manuales esperados

| Caso | Entradas / acciones | Resultado esperado |
|---|---|---|
| Victoria | Tiempo `30`, rango unitario `4..4`, semilla `1`, intento `4`, luego Enter | Acierto, intentos, segundos restantes, objetivo y pausa |
| Vencimiento esperando | Tiempo `2`, rango amplio; no ingresar intento hasta que venza, luego Enter | Termina sin bloqueo, muestra objetivo, 0 intentos y 0 segundos restantes; espera Enter |
| Entrada parcial | Tiempo `2`, escribir algunos dígitos sin Enter y esperar | Vence; `TCIFLUSH` descarta la entrada parcial antes del menú |
| Error numérico | Dentro del plazo, escribir `abc` | Rechaza y vuelve a solicitar intento; el plazo sigue corriendo |
| Límite inválido | Tiempo `0` o `86401`, luego `5` | Rechaza el límite y vuelve a solicitarlo antes de iniciar reloj |
| Timeout mientras se escribe | Tiempo `2`, empezar una línea y no completar antes de vencer | Termina por timeout y no espera bloqueado por `read` |

El `poll` de stdin se comprueba byte a byte contra un deadline de `CLOCK_MONOTONIC`; en modo canónico de terminal el kernel notifica normalmente al completar la línea. Las pruebas son esperadas, no ejecutadas: solo se ensamblaron los objetos ELF64 en este entorno Windows.
