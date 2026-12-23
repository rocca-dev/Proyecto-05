# Pruebas del modo Desafío (Etapa 5)

## Compilación en Linux x86-64

```sh
make clean
make
```

## Casos manuales esperados

| Caso | Entradas / acciones | Resultado esperado |
|---|---|---|
| Victoria inmediata | rango `9..9`, semilla `1`, máximo `1`, intento `9`, luego Enter | Victoria, 1 intento usado, revela objetivo y espera Enter |
| Derrota | rango `1..2147483647`, máximo `2`, ingresar dos valores distintos arbitrarios | Termina tras 2 fallos, muestra intentos usados y objetivo (probabilidad de acierto accidental muy baja) |
| Pistas y restantes | rango `1..50`, máximo `3`, fallar una vez | Pista mayor/menor y muestra 2 restantes |
| Máximo inválido | máximo `0` o `1000001`, luego `4` | Rechaza y vuelve a solicitar el máximo |
| Intento no numérico | escribir `x`, luego un número | Repite entrada; `x` no consume intento |
| Límites invertidos | inferior `30`, superior `20`, luego `40` | Solicita superior nuevamente |

Los casos son guías de ejecución manual. Los módulos fueron ensamblados a ELF64; enlace y ejecución requieren Linux x86-64.
