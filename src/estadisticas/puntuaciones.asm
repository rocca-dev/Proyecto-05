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

section .bss
    registros resb MAX_REGISTROS * TAM_REGISTRO_MEMORIA
    cantidad_registros resq 1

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

; mostrar_puntuaciones() carga, valida, ordena y colorea cada grupo independiente.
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
    lea     rdi, [rel registros]
    mov     rsi, rax
    call    ordenar_registros
    mov     dil, 'C'
    lea     rsi, [rel titulo_clasico]
    mov     edx, titulo_clasico_len
    call    mostrar_grupo
    mov     dil, 'D'
    lea     rsi, [rel titulo_desafio]
    mov     edx, titulo_desafio_len
    call    mostrar_grupo
    mov     dil, 'T'
    lea     rsi, [rel titulo_reloj]
    mov     edx, titulo_reloj_len
    call    mostrar_grupo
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

; mostrar_grupo(RDI=modalidad, RSI=título, RDX=longitud).
mostrar_grupo:
    push    rbp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 24                 ; locals first/last y alineación antes de CALL.
    mov     r12, rdi                ; Modalidad seleccionada.
    mov     r13, rsi                ; Título.
    mov     r14, rdx                ; Longitud del título.
    mov     qword [rsp], -1         ; Índice inicial (sentinela).
    mov     qword [rsp + 8], 0      ; Último índice del grupo.
    xor     r15d, r15d
.buscar_grupo:
    cmp     r15, [rel cantidad_registros]
    jae     .grupo_encontrado
    mov     rax, r15
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rbx, [rel registros]
    add     rbx, rax
    cmp     byte [rbx + REC_MODALIDAD], r12b
    jne     .siguiente_registro
    cmp     qword [rsp], -1
    jne     .actualizar_ultimo
    mov     [rsp], r15
.actualizar_ultimo:
    mov     [rsp + 8], r15
.siguiente_registro:
    inc     r15
    jmp     .buscar_grupo
.grupo_encontrado:
    cmp     qword [rsp], -1
    je      .fin_grupo
    mov     rdi, r13
    mov     rsi, r14
    call    escribir
    mov     r15, [rsp]
.mostrar_registro:
    mov     rax, r15
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rbx, [rel registros]
    add     rbx, rax
    cmp     r15, [rsp]
    je      .mejor
    cmp     r15, [rsp + 8]
    je      .peor
    lea     rdi, [rel color_amarillo]
    mov     esi, 5
    jmp     .color
.mejor:
    lea     rdi, [rel color_verde]
    mov     esi, 5
    jmp     .color
.peor:
    lea     rdi, [rel color_rojo]
    mov     esi, 5
.color:
    call    escribir
    mov     rdi, rbx
    call    imprimir_registro
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    cmp     r15, [rsp + 8]
    jae     .fin_grupo
    inc     r15
    jmp     .mostrar_registro
.fin_grupo:
    add     rsp, 24
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

; imprimir_registro(RDI=puntero a registro de 48 bytes).
imprimir_registro:
    push    rbx
    mov     rbx, rdi
    lea     rdi, [rel etiqueta_intentos]
    mov     esi, etiqueta_intentos_len
    call    escribir
    mov     rdi, [rbx + REC_INTENTOS]
    call    imprimir_entero
    lea     rdi, [rel etiqueta_metrica]
    mov     esi, etiqueta_metrica_len
    call    escribir
    mov     rdi, [rbx + REC_METRICA]
    call    imprimir_entero
    lea     rdi, [rel etiqueta_rango]
    mov     esi, etiqueta_rango_len
    call    escribir
    mov     rdi, [rbx + REC_INFERIOR]
    call    imprimir_entero
    lea     rdi, [rel separador_rango]
    mov     esi, 2
    call    escribir
    mov     rdi, [rbx + REC_SUPERIOR]
    call    imprimir_entero
    cmp     byte [rbx + REC_RESULTADO], 0
    je      .perdida
    lea     rdi, [rel resultado_ganado]
    mov     esi, resultado_ganado_len
    jmp     .resultado
.perdida:
    lea     rdi, [rel resultado_perdido]
    mov     esi, resultado_perdido_len
.resultado:
    call    escribir
    lea     rdi, [rel etiqueta_fecha]
    mov     esi, etiqueta_fecha_len
    call    escribir
    mov     rdi, [rbx + REC_EPOCH]
    call    imprimir_entero
    lea     rdi, [rel nueva_linea]
    mov     esi, 1
    call    escribir
    pop     rbx
    ret
