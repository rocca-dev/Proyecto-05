; Modo desafío: el jugador dispone de un máximo de intentos válidos.
%include "src/comunes/constantes.inc"

section .data
    p_inferior db "Limite inferior (0..2147483647): "
    p_inferior_len equ $ - p_inferior
    p_superior db "Limite superior (0..2147483647): "
    p_superior_len equ $ - p_superior
    p_semilla db "Semilla (0..2147483647): "
    p_semilla_len equ $ - p_semilla
    p_maximo db "Maximo de intentos (1..1000000): "
    p_maximo_len equ $ - p_maximo
    p_intento db "Tu intento: "
    p_intento_len equ $ - p_intento
    msg_rango db "El limite superior debe ser igual o mayor. Repite.", 10
    msg_rango_len equ $ - msg_rango
    msg_mayor db "El numero secreto es mayor.", 10
    msg_mayor_len equ $ - msg_mayor
    msg_menor db "El numero secreto es menor.", 10
    msg_menor_len equ $ - msg_menor
    msg_restantes db "Intentos restantes: "
    msg_restantes_len equ $ - msg_restantes
    msg_ganaste db "Adivinaste. Intentos usados: "
    msg_ganaste_len equ $ - msg_ganaste
    msg_perdiste db "Se agotaron los intentos. Intentos usados: "
    msg_perdiste_len equ $ - msg_perdiste
    msg_numero db "Numero generado: "
    msg_numero_len equ $ - msg_numero
    color_victoria db 27, "[32m"
    color_derrota db 27, "[31m"
    reset_color db 27, "[0m"
    salto db 10

section .text
global jugar_desafio
extern escribir, validar_rango, generar_aleatorio
extern leer_entero_rango, imprimir_entero, registrar_partida, advertir_error_guardado
extern reproducir_sonido
extern mostrar_numero_intento, esperar_enter

; jugar_desafio() -> RAX=ESTADO_OK tras completar victoria o derrota.
; RBX objetivo, R12 inferior, R13 superior, R14 semilla,
; R15 máximo de intentos y RBP intentos consumidos. Conserva todos en pila.
jugar_desafio:
    push    rbp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8                   ; Compensa los seis registros y alinea cada CALL.
    xor     ebp, ebp

    lea     rdi, [rel p_inferior]
    mov     esi, p_inferior_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r12, rax

.superior:
    lea     rdi, [rel p_superior]
    mov     esi, p_superior_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r13, rax
    cmp     r13, r12
    jae     .rango_listo
    lea     rdi, [rel msg_rango]
    mov     esi, msg_rango_len
    call    escribir
    jmp     .superior
.rango_listo:
    lea     rdi, [rel p_semilla]
    mov     esi, p_semilla_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r14, rax

    lea     rdi, [rel p_maximo]
    mov     esi, p_maximo_len
    mov     edx, MIN_INTENTOS
    mov     ecx, 1000000
    call    leer_entero_rango
    mov     r15, rax

    mov     rdi, r12
    mov     rsi, r13
    mov     rdx, r14
    call    generar_aleatorio
    mov     rbx, rax

.ronda:
    lea     rdi, [rel msg_restantes]
    mov     esi, msg_restantes_len
    call    escribir
    mov     rdi, r15
    sub     rdi, rbp
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    mov     rdi, rbp
    inc     rdi
    call    mostrar_numero_intento
    lea     rdi, [rel p_intento]
    mov     esi, p_intento_len
    mov     rdx, r12
    mov     rcx, r13
    call    leer_entero_rango
    inc     rbp                     ; Solo suma entradas numéricas válidas.
    cmp     rax, rbx
    je      .victoria
    jb      .pista_mayor
    lea     rdi, [rel msg_menor]
    mov     esi, msg_menor_len
    call    escribir
    jmp     .comprobar_restantes
.pista_mayor:
    lea     rdi, [rel msg_mayor]
    mov     esi, msg_mayor_len
    call    escribir
.comprobar_restantes:
    cmp     rbp, r15
    jb      .ronda

    xor     edi, edi
    call    reproducir_sonido
    lea     rdi, [rel color_derrota]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel msg_perdiste]
    mov     esi, msg_perdiste_len
    call    escribir
    mov     rdi, rbp
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_numero]
    mov     esi, msg_numero_len
    call    escribir
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    mov     edi, 'D'
    mov     rsi, rbp
    xor     edx, edx
    mov     rcx, r12
    mov     r8, r13
    xor     r9d, r9d
    call    registrar_partida
    test    rax, rax
    jns     .registro_perdida_ok
    call    advertir_error_guardado
.registro_perdida_ok:
    jmp     .fin_linea
.victoria:
    mov     edi, 1
    call    reproducir_sonido
    lea     rdi, [rel color_victoria]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel msg_ganaste]
    mov     esi, msg_ganaste_len
    call    escribir
    mov     rdi, rbp
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_numero]
    mov     esi, msg_numero_len
    call    escribir
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    mov     edi, 'D'
    mov     rsi, rbp
    xor     edx, edx
    mov     rcx, r12
    mov     r8, r13
    mov     r9d, 1
    call    registrar_partida
    test    rax, rax
    jns     .fin_linea
    call    advertir_error_guardado
.fin_linea:
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    call    esperar_enter
    xor     eax, eax
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret
