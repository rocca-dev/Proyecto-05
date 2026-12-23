; Rutinas de consola y validación decimal para Linux x86-64. Sin dependencia de libc.
%include "src/comunes/constantes.inc"

section .bss
    byte_temporal resb 1           ; Byte de trabajo de leer_linea; rutina no reentrante.
    buffer_numero resb TAM_BUFFER_ENTRADA
    buffer_decimal resb 32

section .data
    error_numero db "Entrada invalida; intenta de nuevo.", 10
    error_numero_len equ $ - error_numero
    texto_intento db "Intento: "
    texto_intento_len equ $ - texto_intento
    texto_enter db "Presione ENTER para continuar..."
    texto_enter_len equ $ - texto_enter
    salto_linea db 10

section .text
global escribir, leer_linea, parsear_entero, validar_rango
global leer_entero_rango, imprimir_entero, mostrar_numero_intento, esperar_enter

; escribir(RDI=puntero, RSI=longitud) -> RAX=0 o error negativo.
; Repite write ante escrituras parciales. R8/R9 son temporales caller-saved.
escribir:
    mov     r8, rdi
    mov     r9, rsi
.bucle:
    test    r9, r9
    jz      .completo
    mov     eax, SYS_WRITE
    mov     edi, FD_STDOUT
    mov     rsi, r8
    mov     rdx, r9
    syscall
    test    rax, rax
    js      .error
    jz      .sin_progreso
    add     r8, rax
    sub     r9, rax
    jmp     .bucle
.completo:
    xor     eax, eax
    ret
.sin_progreso:
    mov     rax, -5                ; EIO: evita un ciclo infinito si no avanza.
.error:
    ret

; leer_linea(RDI=buffer, RSI=capacidad) -> RAX=longitud, RDX=estado.
; Se reserva un byte para NUL. Si la línea excede el espacio, se consume hasta LF.
leer_linea:
    push    r12
    push    r13
    push    r14
    mov     r12, rdi               ; Base del buffer del llamador.
    mov     r13, rsi               ; Capacidad total, incluido el NUL final.
    xor     r14d, r14d             ; Longitud acumulada.
    test    r13, r13
    jz      .error_linea
.leer:
    xor     eax, eax               ; SYS_READ
    xor     edi, edi               ; FD_STDIN
    lea     rsi, [rel byte_temporal]
    mov     edx, 1
    syscall                        ; Un byte: permite detenerse justo en LF.
    test    rax, rax
    js      .error_linea
    jz      .eof
    cmp     byte [rel byte_temporal], 10
    je      .fin
    lea     rax, [r13 - 1]         ; Un slot queda reservado para el terminador NUL.
    cmp     r14, rax
    jae     .drenar                ; Buffer lleno: descartar el byte actual y resto.
    mov     al, byte [rel byte_temporal]
    mov     byte [r12 + r14], al
    inc     r14
    jmp     .leer
.eof:
    test    r14, r14
    jz      .fin_entrada
    jmp     .fin                   ; Acepta última línea si EOF llega sin LF.
.drenar:
    ; El byte que disparó el desbordamiento ya está en byte_temporal.
    cmp     byte [rel byte_temporal], 10
    je      .llena
.drenar_restante:
    xor     eax, eax
    xor     edi, edi
    lea     rsi, [rel byte_temporal]
    mov     edx, 1
    syscall
    test    rax, rax
    js      .error_linea
    jz      .llena
    cmp     byte [rel byte_temporal], 10
    jne     .drenar_restante
.llena:
    mov     byte [r12 + r13 - 1], 0
    lea     rax, [r13 - 1]
    mov     edx, ESTADO_BUFFER_LLENO
    jmp     .salida
.fin:
    ; Quita CR de CRLF para que la conversión numérica vea solo dígitos.
    test    r14, r14
    jz      .terminar
    cmp     byte [r12 + r14 - 1], 13
    jne     .terminar
    dec     r14
.terminar:
    mov     byte [r12 + r14], 0   ; r14 < capacidad: escritura dentro del buffer.
    mov     rax, r14
    mov     edx, ESTADO_OK
    jmp     .salida
.fin_entrada:
    xor     eax, eax
    mov     edx, ESTADO_FIN_ENTRADA
    jmp     .salida
.error_linea:
    mov     rax, -1
    mov     edx, ESTADO_ERROR
.salida:
    pop     r14
    pop     r13
    pop     r12
    ret

; parsear_entero(RDI=buffer, RSI=longitud) -> RAX=valor y RDX=estado.
; Acepta dígitos ASCII sin signo y limita el resultado a MAX_RANGO_JUEGO.
parsear_entero:
    xor     eax, eax
    xor     ecx, ecx               ; Índice de lectura, siempre menor que RSI.
    test    rsi, rsi
    jz      .invalido
.digito:
    movzx   r8d, byte [rdi + rcx]
    sub     r8d, '0'
    cmp     r8d, 9
    ja      .invalido
    imul    rax, rax, 10
    jo      .invalido
    add     rax, r8
    cmp     rax, MAX_RANGO_JUEGO
    ja      .invalido
    inc     rcx
    cmp     rcx, rsi
    jb      .digito
    xor     edx, edx
    ret
.invalido:
    xor     eax, eax
    mov     edx, ESTADO_ERROR
    ret

; validar_rango(RDI=valor, RSI=inferior, RDX=superior) -> RAX=estado.
validar_rango:
    cmp     rsi, rdx
    ja      .fuera
    cmp     rdi, rsi
    jb      .fuera
    cmp     rdi, rdx
    ja      .fuera
    xor     eax, eax
    ret
.fuera:
    mov     eax, ESTADO_ERROR
    ret

; leer_entero_rango(prompt, longitud, minimo, maximo) -> RAX valor validado.
; Reutiliza un buffer interno de 128 bytes y no retorna hasta recibir valor válido.
leer_entero_rango:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    mov     r12, rdi               ; Prompt a conservar entre llamadas.
    mov     r13, rsi               ; Longitud del prompt.
    mov     r14, rdx               ; Límite mínimo inclusivo.
    mov     r15, rcx               ; Límite máximo inclusivo.
.repetir_lectura:
    mov     rdi, r12
    mov     rsi, r13
    call    escribir
    lea     rdi, [rel buffer_numero]
    mov     esi, TAM_BUFFER_ENTRADA
    call    leer_linea
    cmp     edx, ESTADO_OK
    jne     .valor_invalido
    mov     rsi, rax
    lea     rdi, [rel buffer_numero]
    call    parsear_entero
    cmp     edx, ESTADO_OK
    jne     .valor_invalido
    mov     rbx, rax
    mov     rdi, rbx
    mov     rsi, r14
    mov     rdx, r15
    call    validar_rango
    test    rax, rax
    jz      .valor_correcto
.valor_invalido:
    lea     rdi, [rel error_numero]
    mov     esi, error_numero_len
    call    escribir
    jmp     .repetir_lectura
.valor_correcto:
    mov     rax, rbx
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; imprimir_entero(RDI=entero sin signo) convierte a decimal y escribe.
; Usa como máximo 20 dígitos, dentro de los 32 bytes reservados en buffer_decimal.
imprimir_entero:
    push    rbx
    push    r12
    push    r13
    mov     rax, rdi
    lea     r12, [rel buffer_decimal + 32]
    mov     ebx, 10
    xor     r13d, r13d
    test    rax, rax
    jnz     .convertir_decimal
    dec     r12
    mov     byte [r12], '0'
    inc     r13
    jmp     .escribir_decimal
.convertir_decimal:
    xor     edx, edx
    div     rbx
    add     dl, '0'
    dec     r12
    mov     byte [r12], dl
    inc     r13
    test    rax, rax
    jnz     .convertir_decimal
.escribir_decimal:
    mov     rdi, r12
    mov     rsi, r13
    call    escribir
    pop     r13
    pop     r12
    pop     rbx
    ret

; mostrar_numero_intento(RDI=n) imprime el ordinal de la siguiente jugada.
mostrar_numero_intento:
    push    rbx
    mov     rbx, rdi
    lea     rdi, [rel texto_intento]
    mov     esi, texto_intento_len
    call    escribir
    ; RBX conserva el ordinal mientras las rutinas de salida usan RDI/RSI.
    mov     rdi, rbx
    call    imprimir_entero
    lea     rdi, [rel salto_linea]
    mov     esi, 1
    call    escribir
    pop     rbx
    ret

; esperar_enter() conserva visibles los mensajes finales hasta que llegue una línea.
esperar_enter:
    push    rbx
    lea     rdi, [rel texto_enter]
    mov     esi, texto_enter_len
    call    escribir
    lea     rdi, [rel buffer_numero]
    mov     esi, TAM_BUFFER_ENTRADA
    call    leer_linea
    pop     rbx
    ret
