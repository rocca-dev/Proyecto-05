; Lectura validada, parseo de registros y presentación de clasificación.
%include "src/comunes/constantes.inc"

section .data
    sin_puntos db "Todavia no hay puntuaciones registradas.", 10
    sin_puntos_len equ $ - sin_puntos
    error_archivo db "Error al acceder a data/puntos.txt.", 10
    error_archivo_len equ $ - error_archivo
    titulo_clasico db 10, "-- Modo Clasico --", 10
    titulo_clasico_len equ $ - titulo_clasico
    titulo_desafio db 10, "-- Modo Desafio --", 10
    titulo_desafio_len equ $ - titulo_desafio
    titulo_reloj db 10, "-- Modo Contrarreloj --", 10
    titulo_reloj_len equ $ - titulo_reloj
    color_verde db 27, "[32m"
    color_amarillo db 27, "[33m"
    color_rojo db 27, "[31m"
    reset_color db 27, "[0m"
    etiqueta_intentos db "  Intentos="
    etiqueta_intentos_len equ $ - etiqueta_intentos
    etiqueta_metrica db " metrica="
    etiqueta_metrica_len equ $ - etiqueta_metrica
    etiqueta_rango db " rango="
    etiqueta_rango_len equ $ - etiqueta_rango
    separador_rango db ".."
    resultado_ganado db " resultado=ganada"
    resultado_ganado_len equ $ - resultado_ganado
    resultado_perdido db " resultado=perdida"
    resultado_perdido_len equ $ - resultado_perdido
    etiqueta_fecha db " epoch_utc="
    etiqueta_fecha_len equ $ - etiqueta_fecha
    nueva_linea db 10
    prefijo_mejor db "MEJOR PUNTAJE: "
    prefijo_mejor_len equ $ - prefijo_mejor
    prefijo_peor db "PEOR PUNTAJE: "
    prefijo_peor_len equ $ - prefijo_peor
    modo_c db "Modo Clasico - "
    modo_c_len equ $ - modo_c
    modo_d db "Modo Desafio - "
    modo_d_len equ $ - modo_d
    modo_t db "Modo Contrarreloj - "
    modo_t_len equ $ - modo_t
    campo_intentos db "Intentos: "
    campo_intentos_len equ $ - campo_intentos
    campo_promedio db " - Promedio: "
    campo_promedio_len equ $ - campo_promedio
    sufijo_intentos db "i"
    sufijo_segundos db "s"
    campo_fecha db " - Fecha: "
    campo_fecha_len equ $ - campo_fecha
    campo_rango db " - Rango: "
    campo_rango_len equ $ - campo_rango
    campo_resultado db " - Resultado: "
    campo_resultado_len equ $ - campo_resultado
    texto_ganada db "Ganada"
    texto_ganada_len equ $ - texto_ganada
    texto_perdida db "Perdida"
    texto_perdida_len equ $ - texto_perdida
    separador_guion db "-"
    separador_barra db "/"
    separador_dos_puntos db ":"
    espacio db " "
    mes_dias db 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31

section .bss
    registros resb MAX_REGISTROS * TAM_REGISTRO_MEMORIA
    cantidad_registros resq 1
    buffer_dos_digitos resb 2

section .text
global mostrar_puntuaciones, cargar_registros_parseados, advertir_error_guardado
extern cargar_archivo_puntos, ordenar_registros
extern escribir, imprimir_entero, parsear_entero
extern buffer_archivo

; cargar_registros_parseados() -> RAX=cantidad de registros válidos.
; Ignora líneas corruptas y nunca guarda más de MAX_REGISTROS.
cargar_registros_parseados:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    call    cargar_archivo_puntos
    cmp     edx, ESTADO_ERROR
    je      .ninguno
    mov     r13, rax                ; Cantidad de bytes disponibles.
    lea     r12, [rel buffer_archivo]
    xor     r14d, r14d              ; Cursor dentro del bloque leído.
    xor     r15d, r15d              ; Registros válidos agregados.
.nueva_linea:
    cmp     r14, r13
    jae     .fin_parseo
    cmp     r15, MAX_REGISTROS
    jae     .fin_parseo
    ; Se ignoran líneas vacías y CR sueltos antes del identificador.
    cmp     byte [r12 + r14], 10
    je      .saltar_byte
    cmp     byte [r12 + r14], 13
    je      .saltar_byte
    mov     al, [r12 + r14]
    cmp     al, 'C'
    je      .modo_valido
    cmp     al, 'D'
    je      .modo_valido
    cmp     al, 'T'
    jne     .registro_malo
.modo_valido:
    mov     rax, r15
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rbx, [rel registros]
    add     rbx, rax
    mov     al, [r12 + r14]
    mov     [rbx + REC_MODALIDAD], al
    inc     r14
    cmp     r14, r13
    jae     .registro_malo
    cmp     byte [r12 + r14], ';'
    jne     .registro_malo
    inc     r14

    ; Cada campo numérico debe terminar en ';', salvo epoch, que termina en LF.
    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     r9b, ';'
    jne     .registro_malo
    mov     [rbx + REC_INTENTOS], rax
    add     r14, rcx

    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     r9b, ';'
    jne     .registro_malo
    mov     [rbx + REC_METRICA], rax
    add     r14, rcx

    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     r9b, ';'
    jne     .registro_malo
    mov     [rbx + REC_INFERIOR], rax
    add     r14, rcx

    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     r9b, ';'
    jne     .registro_malo
    mov     [rbx + REC_SUPERIOR], rax
    add     r14, rcx

    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     rax, 1
    ja      .registro_malo
    cmp     r9b, ';'
    jne     .registro_malo
    mov     [rbx + REC_RESULTADO], al
    add     r14, rcx

    call    leer_campo
    cmp     edx, ESTADO_OK
    jne     .registro_malo
    cmp     r9b, 10
    jne     .registro_malo
    mov     [rbx + REC_EPOCH], rax
    add     r14, rcx
    cmp     qword [rbx + REC_INTENTOS], MIN_INTENTOS
    jb      .registro_completo_invalido
    mov     rax, [rbx + REC_INFERIOR]
    cmp     rax, [rbx + REC_SUPERIOR]
    ja      .registro_completo_invalido
    inc     r15
    jmp     .nueva_linea
.registro_completo_invalido:
    ; La línea ya se consumió; continuar directamente con el próximo registro.
    jmp     .nueva_linea
.registro_malo:
    ; Saltar hasta LF. Si no hay LF por truncamiento, avanzar al fin del buffer.
.saltar_linea:
    cmp     r14, r13
    jae     .fin_parseo
    cmp     byte [r12 + r14], 10
    je      .saltar_byte
    inc     r14
    jmp     .saltar_linea
.saltar_byte:
    inc     r14
    jmp     .nueva_linea
.fin_parseo:
    mov     [rel cantidad_registros], r15
    mov     rax, r15
    xor     edx, edx                ; Filas corruptas se omiten, no son fallo de I/O.
    jmp     .salida
.ninguno:
    mov     qword [rel cantidad_registros], 0
    xor     eax, eax
.salida:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; leer_campo(R12=base,R13=longitud,R14=cursor) -> RAX valor, RDX estado,
; RCX bytes consumidos incluyendo delimitador y R9B carácter delimitador.
leer_campo:
    push    rbx
    mov     rdi, r12
    add     rdi, r14
    mov     rsi, r13
    sub     rsi, r14
    xor     r8d, r8d
.buscar_delimitador:
    cmp     r8, rsi
    jae     .campo_invalido
    mov     r9b, [rdi + r8]
    cmp     r9b, ';'
    je      .encontrado
    cmp     r9b, 10
    je      .encontrado
    inc     r8
    jmp     .buscar_delimitador
.encontrado:
    test    r8, r8
    jz      .campo_invalido
    lea     rbx, [r8 + 1]
    mov     rsi, r8
    call    parsear_entero
    mov     rcx, rbx
    pop     rbx
    ret
.campo_invalido:
    xor     eax, eax
    mov     edx, ESTADO_ERROR
    xor     ecx, ecx
    xor     r9d, r9d
    pop     rbx
    ret

; mostrar_puntuaciones() ordena globalmente por intentos y colorea extremos.
mostrar_puntuaciones:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    call    cargar_registros_parseados
    cmp     edx, ESTADO_ERROR
    je      .error_lista
    test    rax, rax
    jz      .vacio
    mov     r12, rax                ; Cantidad total de registros válidos.
    lea     rdi, [rel registros]
    mov     rsi, r12
    call    ordenar_registros

    lea     rdi, [rel prefijo_mejor]
    mov     esi, prefijo_mejor_len
    call    escribir
    lea     rdi, [rel color_verde]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel registros]
    call    imprimir_registro
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir

    cmp     r12, 1
    je      .unico_peor             ; Un registro ocupa ambos extremos.
    mov     r13, 1                  ; Los intermedios empiezan en índice 1.
.siguiente_intermedio:
    lea     rax, [r12 - 1]
    cmp     r13, rax
    jae     .mostrar_peor
    lea     rdi, [rel color_amarillo]
    mov     esi, 5
    call    escribir
    mov     rax, r13
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rdi, [rel registros]
    add     rdi, rax
    call    imprimir_registro
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    inc     r13
    jmp     .siguiente_intermedio
.mostrar_peor:
    lea     rdi, [rel prefijo_peor]
    mov     esi, prefijo_peor_len
    call    escribir
    lea     rdi, [rel color_rojo]
    mov     esi, 5
    call    escribir
    lea     rax, [r12 - 1]
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rdi, [rel registros]
    add     rdi, rax
    call    imprimir_registro
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    xor     eax, eax
    jmp     .salida_lista
.unico_peor:
    lea     rdi, [rel prefijo_peor]
    mov     esi, prefijo_peor_len
    call    escribir
    lea     rdi, [rel color_rojo]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel registros]
    call    imprimir_registro
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    xor     eax, eax
    jmp     .salida_lista
.vacio:
    lea     rdi, [rel sin_puntos]
    mov     esi, sin_puntos_len
    call    escribir
    xor     eax, eax
    jmp     .salida_lista
.error_lista:
    lea     rdi, [rel error_archivo]
    mov     esi, error_archivo_len
    call    escribir
    mov     eax, ESTADO_ERROR
.salida_lista:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; advertir_error_guardado() informa que no se pudo persistir un resultado.
advertir_error_guardado:
    lea     rdi, [rel error_archivo]
    mov     esi, error_archivo_len
    jmp     escribir

; imprimir_registro(RDI=registro) genera la fila legible solicitada.
imprimir_registro:
    push    rbx
    mov     rbx, rdi
    cmp     byte [rbx + REC_MODALIDAD], 'C'
    je      .modo_clasico
    cmp     byte [rbx + REC_MODALIDAD], 'D'
    je      .modo_desafio
    lea     rdi, [rel modo_t]
    mov     esi, modo_t_len
    jmp     .imprimir_modo
.modo_clasico:
    lea     rdi, [rel modo_c]
    mov     esi, modo_c_len
    jmp     .imprimir_modo
.modo_desafio:
    lea     rdi, [rel modo_d]
    mov     esi, modo_d_len
.imprimir_modo:
    call    escribir
    lea     rdi, [rel campo_intentos]
    mov     esi, campo_intentos_len
    call    escribir
    mov     rdi, [rbx + REC_INTENTOS]
    call    imprimir_entero
    lea     rdi, [rel campo_promedio]
    mov     esi, campo_promedio_len
    call    escribir
    cmp     byte [rbx + REC_MODALIDAD], 'T'
    jne     .promedio_intentos
    mov     rdi, [rbx + REC_METRICA]
    call    imprimir_entero
    lea     rdi, [rel sufijo_segundos]
    jmp     .sufijo_promedio
.promedio_intentos:
    mov     rdi, [rbx + REC_INTENTOS]
    call    imprimir_entero
    lea     rdi, [rel sufijo_intentos]
.sufijo_promedio:
    mov     esi, 1
    call    escribir
    lea     rdi, [rel campo_fecha]
    mov     esi, campo_fecha_len
    call    escribir
    mov     rdi, [rbx + REC_EPOCH]
    call    imprimir_fecha_utc
    lea     rdi, [rel campo_rango]
    mov     esi, campo_rango_len
    call    escribir
    mov     rdi, [rbx + REC_INFERIOR]
    call    imprimir_entero
    lea     rdi, [rel separador_guion]
    mov     esi, 1
    call    escribir
    mov     rdi, [rbx + REC_SUPERIOR]
    call    imprimir_entero
    lea     rdi, [rel campo_resultado]
    mov     esi, campo_resultado_len
    call    escribir
    cmp     byte [rbx + REC_RESULTADO], 0
    je      .resultado_perdido
    lea     rdi, [rel texto_ganada]
    mov     esi, texto_ganada_len
    jmp     .imprimir_resultado
.resultado_perdido:
    lea     rdi, [rel texto_perdida]
    mov     esi, texto_perdida_len
.imprimir_resultado:
    call    escribir
    lea     rdi, [rel nueva_linea]
    mov     esi, 1
    call    escribir
    pop     rbx
    ret

; imprimir_fecha_utc(RDI=epoch segundos) -> DD/MM/YYYY HH:MM:SS en UTC.
imprimir_fecha_utc:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 32                 ; Guarda componentes y conserva alineación.
    mov     rax, rdi
    xor     edx, edx
    mov     r8d, 86400
    div     r8                      ; Días completos y segundos del día.
    mov     r13, rax                ; Días desde 01/01/1970.
    mov     r14, rdx                ; Segundos transcurridos hoy.
    mov     r12d, 1970              ; Año civil inicial UTC.
.calcular_anio:
    mov     r8d, 365
    mov     eax, r12d
    xor     edx, edx
    mov     ecx, 4
    div     rcx
    test    rdx, rdx
    jnz     .dias_anio_listos
    mov     eax, r12d
    xor     edx, edx
    mov     ecx, 100
    div     rcx
    test    rdx, rdx
    jnz     .anio_bisiesto
    mov     eax, r12d
    xor     edx, edx
    mov     ecx, 400
    div     rcx
    test    rdx, rdx
    jnz     .dias_anio_listos
.anio_bisiesto:
    mov     r8d, 366
.dias_anio_listos:
    cmp     r13, r8
    jb      .anio_encontrado
    sub     r13, r8
    inc     r12d
    jmp     .calcular_anio
.anio_encontrado:
    mov     [rsp + 24], r8d        ; 366 marca año bisiesto para febrero.
    mov     r15d, 1                ; Mes 1..12.
.calcular_mes:
    lea     rbx, [rel mes_dias]
    movzx   ebx, byte [rbx + r15 - 1]
    cmp     r15, 2
    jne     .dias_mes_listos
    cmp     dword [rsp + 24], 366
    jne     .dias_mes_listos
    inc     ebx
.dias_mes_listos:
    cmp     r13, rbx
    jb      .mes_encontrado
    sub     r13, rbx
    inc     r15
    jmp     .calcular_mes
.mes_encontrado:
    inc     r13
    mov     [rsp], r13             ; Día del mes.
    mov     rax, r14
    xor     edx, edx
    mov     r8d, 3600
    div     r8
    mov     [rsp + 8], rax         ; Hora.
    mov     rax, rdx
    xor     edx, edx
    mov     r8d, 60
    div     r8
    mov     [rsp + 16], rax        ; Minuto.
    mov     [rsp + 24], rdx        ; Segundo.

    mov     rdi, [rsp]
    call    imprimir_dos_digitos
    lea     rdi, [rel separador_barra]
    mov     esi, 1
    call    escribir
    mov     rdi, r15
    call    imprimir_dos_digitos
    lea     rdi, [rel separador_barra]
    mov     esi, 1
    call    escribir
    mov     rdi, r12
    call    imprimir_entero
    lea     rdi, [rel espacio]
    mov     esi, 1
    call    escribir
    mov     rdi, [rsp + 8]
    call    imprimir_dos_digitos
    lea     rdi, [rel separador_dos_puntos]
    mov     esi, 1
    call    escribir
    mov     rdi, [rsp + 16]
    call    imprimir_dos_digitos
    lea     rdi, [rel separador_dos_puntos]
    mov     esi, 1
    call    escribir
    mov     rdi, [rsp + 24]
    call    imprimir_dos_digitos
    add     rsp, 32
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; imprimir_dos_digitos(RDI=0..99) conserva ceros iniciales en fecha/hora.
imprimir_dos_digitos:
    mov     rax, rdi
    xor     edx, edx
    mov     ecx, 10
    div     rcx
    add     al, '0'
    add     dl, '0'
    mov     [rel buffer_dos_digitos], al
    mov     [rel buffer_dos_digitos + 1], dl
    sub     rsp, 8                  ; Alinea antes de llamar a escribir.
    lea     rdi, [rel buffer_dos_digitos]
    mov     esi, 2
    call    escribir
    add     rsp, 8
    ret
