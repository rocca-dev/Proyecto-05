# Pruebas del modo clásico (Etapa 4)

## Compilación en Linux x86-64

```sh
make clean
make
```

## Casos manuales esperados

| Caso | Entradas / acciones | Resultado esperado |
|---|---|---|
| Objetivo fijo | inferior `7`, superior `7`, semilla `123`, intento `7` y luego Enter | Acierto en 1 intento; muestra objetivo 7 y espera Enter |
| Pistas | rango `1..20`; probar un valor menor y otro mayor que el secreto, luego acertar | Pistas mayor/menor; cuenta solo intentos dentro de rango |
| Rango invertido | inferior `20`, superior `10`, luego superior `30` | Repite solicitud del superior y continúa |
| Semilla fuera de límite | semilla `2147483648`, luego `5` | Rechaza la primera y vuelve a pedirla |
| Intento inválido | escribir `abc` o un valor fuera del rango | Informa error, repite y no incrementa intentos válidos |
| Rango máximo | `0..2147483647`, varias semillas | Objetivo dentro del rango |

La fuente se ensambló a ELF64 con NASM. El enlace y ejecución deben repetirse en Linux; este entorno no tiene un enlazador Linux accesible.
