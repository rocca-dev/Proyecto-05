; Implementación del modo clásico. Lee parámetros, genera objetivo y da pistas.
%include "src/comunes/constantes.inc"

section .data
    p_inferior db "Limite inferior (0..2147483647): "
    p_inferior_len equ $ - p_inferior
    p_superior db "Limite superior (0..2147483647): "
    p_superior_len equ $ - p_superior
    p_semilla db "Semilla (0..2147483647): "
    p_semilla_len equ $ - p_semilla
    p_adivina db "Tu intento: "
    p_adivina_len equ $ - p_adivina
    msg_mayor db "El numero secreto es mayor.", 10
    msg_mayor_len equ $ - msg_mayor
    msg_menor db "El numero secreto es menor.", 10
    msg_menor_len equ $ - msg_menor
    msg_rango db "El limite superior debe ser igual o mayor. Repite.", 10
    msg_rango_len equ $ - msg_rango
    msg_ganaste db "Correcto. Intentos: "
    msg_ganaste_len equ $ - msg_ganaste
    msg_numero db "Numero generado: "
    msg_numero_len equ $ - msg_numero
    color_victoria db 27, "[32m"
    reset_color db 27, "[0m"
    fin_linea db 10

section .text
global jugar_clasico
extern escribir, validar_rango, generar_aleatorio
extern leer_entero_rango, imprimir_entero, registrar_partida, advertir_error_guardado
extern reproducir_sonido
extern mostrar_numero_intento, esperar_enter

; jugar_clasico() -> RAX=ESTADO_OK al completar la partida.
; RBX objetivo, R12 inferior, R13 superior, R14 semilla y R15 intentos.
; Los cinco registros preservados se guardan para cumplir ABI y alinear CALL.
jugar_clasico:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    xor     r15d, r15d

    lea     rdi, [rel p_inferior]
    mov     esi, p_inferior_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r12, rax

.pedir_superior:
    lea     rdi, [rel p_superior]
    mov     esi, p_superior_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r13, rax
    mov     rdi, r13
    mov     rsi, r12
    mov     rdx, r13
    call    validar_rango           ; Confirma también que inferior <= superior.
    test    rax, rax
    jnz     .rango_invertido
    jmp     .superior_valido
.rango_invertido:
    lea     rdi, [rel msg_rango]
    mov     esi, msg_rango_len
    call    escribir
    jmp     .pedir_superior
.superior_valido:

    lea     rdi, [rel p_semilla]
    mov     esi, p_semilla_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r14, rax

    mov     rdi, r12
    mov     rsi, r13
    mov     rdx, r14
    call    generar_aleatorio
    mov     rbx, rax

.intento:
    mov     rdi, r15
    inc     rdi
    call    mostrar_numero_intento
    lea     rdi, [rel p_adivina]
    mov     esi, p_adivina_len
    mov     rdx, r12
    mov     rcx, r13
    call    leer_entero_rango
    inc     r15
    cmp     rax, rbx
    je      .acierto
    jb      .secreto_mayor
    lea     rdi, [rel msg_menor]
    mov     esi, msg_menor_len
    call    escribir
    jmp     .intento
.secreto_mayor:
    lea     rdi, [rel msg_mayor]
    mov     esi, msg_mayor_len
    call    escribir
    jmp     .intento
.acierto:
    mov     edi, 1
    call    reproducir_sonido
    lea     rdi, [rel color_victoria]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel msg_ganaste]
    mov     esi, msg_ganaste_len
    call    escribir
    mov     rdi, r15
    call    imprimir_entero
    lea     rdi, [rel fin_linea]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_numero]
    mov     esi, msg_numero_len
    call    escribir
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel fin_linea]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    mov     edi, 'C'
    mov     rsi, r15
    xor     edx, edx
    mov     rcx, r12
    mov     r8, r13
    mov     r9d, 1
    call    registrar_partida
    test    rax, rax
    jns     .salir
    call    advertir_error_guardado
    xor     eax, eax
    jmp     .salir
.salir:
    call    esperar_enter
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

