; Modo contrarreloj: cada lectura de intento se limita a un deadline monotónico.
%include "src/comunes/constantes.inc"

section .data
    p_inferior db "Limite inferior (0..2147483647): "
    p_inferior_len equ $ - p_inferior
    p_superior db "Limite superior (0..2147483647): "
    p_superior_len equ $ - p_superior
    p_semilla db "Semilla (0..2147483647): "
    p_semilla_len equ $ - p_semilla
    p_tiempo db "Tiempo limite en segundos (1..86400): "
    p_tiempo_len equ $ - p_tiempo
    p_intento db "Intento: "
    p_intento_len equ $ - p_intento
    msg_rango db "El limite superior debe ser igual o mayor. Repite.", 10
    msg_rango_len equ $ - msg_rango
    msg_mayor db "El numero secreto es mayor.", 10
    msg_mayor_len equ $ - msg_mayor
    msg_menor db "El numero secreto es menor.", 10
    msg_menor_len equ $ - msg_menor
    msg_restante db "Segundos restantes: "
    msg_restante_len equ $ - msg_restante
    msg_ganaste db "Correcto. Intentos: "
    msg_ganaste_len equ $ - msg_ganaste
    msg_tiempo_agotado db "Tiempo agotado. Intentos: "
    msg_tiempo_agotado_len equ $ - msg_tiempo_agotado
    msg_restante_final db "Tiempo restante (segundos): "
    msg_restante_final_len equ $ - msg_restante_final
    msg_objetivo db "Numero generado: "
    msg_objetivo_len equ $ - msg_objetivo
    color_victoria db 27, "[32m"
    color_derrota db 27, "[31m"
    reset_color db 27, "[0m"
    salto db 10

section .text
global jugar_contrareloj
extern escribir, validar_rango, generar_aleatorio, imprimir_entero
extern leer_entero_rango, leer_entero_tiempo, tiempo_actual_ms, registrar_partida
extern advertir_error_guardado
extern reproducir_sonido
extern mostrar_numero_intento, esperar_enter

; jugar_contrareloj() -> RAX=ESTADO_OK si gana o se agota el tiempo.
; RBX objetivo, R12 inferior, R13 superior, R14 semilla, R15 deadline,
; RBP intentos. Se guarda alineación explícita tras conservar seis registros.
jugar_contrareloj:
    push    rbp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8
    xor     ebp, ebp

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
    cmp     r13, r12
    jae     .rango_listo
    lea     rdi, [rel msg_rango]
    mov     esi, msg_rango_len
    call    escribir
    jmp     .pedir_superior
.rango_listo:
    lea     rdi, [rel p_semilla]
    mov     esi, p_semilla_len
    xor     edx, edx
    mov     ecx, MAX_RANGO_JUEGO
    call    leer_entero_rango
    mov     r14, rax

    lea     rdi, [rel p_tiempo]
    mov     esi, p_tiempo_len
    mov     edx, 1
    mov     ecx, 86400
    call    leer_entero_rango
    imul    r15, rax, 1000         ; Tiempo límite expresado en milisegundos.
    call    tiempo_actual_ms
    add     r15, rax               ; Deadline monotónico absoluto.

    mov     rdi, r12
    mov     rsi, r13
    mov     rdx, r14
    call    generar_aleatorio
    mov     rbx, rax

.ronda:
    mov     rdi, r15
    call    mostrar_restante
    mov     rdi, rbp
    inc     rdi
    call    mostrar_numero_intento
    lea     rdi, [rel p_intento]
    mov     esi, p_intento_len
    mov     rdx, r12
    mov     rcx, r13
    mov     r8, r15
    call    leer_entero_tiempo
    cmp     edx, ESTADO_TIEMPO_AGOTADO
    je      .timeout
    cmp     edx, ESTADO_OK
    jne     .timeout               ; EOF/error no debe dejar una lectura infinita.
    inc     rbp
    cmp     rax, rbx
    je      .victoria
    jb      .secreto_mayor
    lea     rdi, [rel msg_menor]
    mov     esi, msg_menor_len
    call    escribir
    jmp     .comprobar_reloj
.secreto_mayor:
    lea     rdi, [rel msg_mayor]
    mov     esi, msg_mayor_len
    call    escribir
.comprobar_reloj:
    call    tiempo_actual_ms
    cmp     rax, r15
    jae     .timeout
    jmp     .ronda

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
    lea     rdi, [rel reset_color]
    mov     esi, 4
    call    escribir
    lea     rdi, [rel msg_restante_final]
    mov     esi, msg_restante_final_len
    call    escribir
    mov     rdi, r15
    call    segundos_restantes
    mov     rdi, rax
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_objetivo]
    mov     esi, msg_objetivo_len
    call    escribir
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    mov     rdi, r15
    call    segundos_restantes
    mov     edi, 'T'
    mov     rsi, rbp
    mov     rdx, rax
    mov     rcx, r12
    mov     r8, r13
    mov     r9d, 1
    call    registrar_partida
    test    rax, rax
    jns     .terminar
    call    advertir_error_guardado
    jmp     .terminar

.timeout:
    ; Vacía caracteres parciales que el terminal aún conserve al vencer el plazo.
    mov     eax, SYS_IOCTL
    mov     edi, FD_STDIN
    mov     esi, TCFLSH
    mov     edx, TCIFLUSH
    syscall
    xor     edi, edi
    call    reproducir_sonido
    lea     rdi, [rel color_derrota]
    mov     esi, 5
    call    escribir
    lea     rdi, [rel msg_tiempo_agotado]
    mov     esi, msg_tiempo_agotado_len
    call    escribir
    mov     rdi, rbp
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_restante_final]
    mov     esi, msg_restante_final_len
    call    escribir
    xor     edi, edi
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    lea     rdi, [rel msg_objetivo]
    mov     esi, msg_objetivo_len
    call    escribir
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    mov     edi, 'T'
    mov     rsi, rbp
    xor     edx, edx
    mov     rcx, r12
    mov     r8, r13
    xor     r9d, r9d
    call    registrar_partida
    test    rax, rax
    jns     .terminar
    call    advertir_error_guardado
.terminar:
    lea     rdi, [rel reset_color]
    mov     esi, 4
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

; mostrar_restante(deadline) imprime una cuenta regresiva redondeada hacia arriba.
mostrar_restante:
    push    r12                     ; Un PUSH alinea la pila para las llamadas.
    mov     r12, rdi
    lea     rdi, [rel msg_restante]
    mov     esi, msg_restante_len
    call    escribir
    mov     rdi, r12
    call    segundos_restantes
    mov     rdi, rax
    call    imprimir_entero
    lea     rdi, [rel salto]
    mov     esi, 1
    call    escribir
    pop     r12
    ret

; segundos_restantes(deadline) -> RAX=ceil(max(deadline-ahora,0)/1000).
segundos_restantes:
    push    r12
    mov     r12, rdi
    call    tiempo_actual_ms
    cmp     rax, r12
    jae     .cero
    mov     rdx, r12
    sub     rdx, rax
    lea     rax, [rdx + 999]
    xor     edx, edx
    mov     ecx, 1000
    div     rcx
    jmp     .salida
.cero:
    xor     eax, eax
.salida:
    pop     r12
    ret
