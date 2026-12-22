# Pruebas de entrada y validación (Etapa 3)

## Compilación en Linux x86-64

Desde la raíz `Proyecto-05`:

```sh
make clean
make
```

## Casos cubiertos dentro del juego

Ejecutar `./build/adivinanza` y usar cada uno de estos valores en el campo que se indica:

| Entrada | Resultado esperado |
|---|---|
| límite inferior `0` y superior `0` | Acepta rango unitario y continúa |
| semilla `2147483647` | Acepta el máximo permitido |
| `2147483648` en un campo | Rechaza y vuelve a pedir ese valor |
| línea vacía | Rechaza y vuelve a pedir el valor |
| `12a` o `-4` | Rechaza y vuelve a pedir el valor |
| más de 127 caracteres | Descarta el resto de la línea y vuelve a pedir el valor |

Estos son resultados esperados, no pruebas interactivas ejecutadas. NASM ensambló los módulos como objetos ELF64 y `objdump` confirmó su formato. El enlazador disponible aquí es MinGW y solo ofrece PE/COFF; WSL negó acceso. Por eso no se pudo enlazar ni ejecutar el binario Linux en este entorno.
