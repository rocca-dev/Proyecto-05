# Pruebas de persistencia y clasificación (Etapa 7)

## Compilación en Linux x86-64

```sh
make clean
make
```

## Casos manuales esperados

| Caso | Acción | Resultado esperado |
|---|---|---|
| Archivo inexistente | Iniciar y elegir puntuaciones antes de jugar | Mensaje de lista vacía; no termina el programa |
| Persistencia | Ganar una partida Clásica, salir y ejecutar de nuevo | Registro `C;...` sigue presente en `data/puntos.txt` |
| Desafío | Completar una victoria y una derrota | Se guardan ambas con resultado 1/0 |
| Contrarreloj | Ganar y dejar que venza otra partida | Se guardan métrica de segundos restantes y 0 en derrota |
| Orden clásico/desafío | Guardar partidas con distintos intentos | Dentro de cada modalidad aparecen victorias primero y menos intentos antes |
| Orden contrarreloj | Guardar resultados T con mismos intentos y distinto restante | Mayor tiempo restante desempata primero |
| Línea corrupta | Añadir una línea inválida entre registros | Se ignora la línea incorrecta y continúan los registros válidos |
| Archivo vacío | Crear `data/puntos.txt` vacío | Se muestra lista vacía |
| Capacidad | Más de 25 líneas válidas o archivo mayor a 4096 bytes | Se procesa un prefijo acotado y no se escribe fuera de buffers |

Formato de línea: `modalidad;intentos;metrica;inferior;superior;resultado;epoch_utc`. Los registros usan hora Unix UTC en segundos; puede convertirse a fecha y hora con `date -u -d @<epoch>`.

Las pruebas son esperadas y requieren ejecución Linux. Los módulos NASM se ensamblan en el entorno actual, pero no se puede enlazar o ejecutar allí.
