; Reloj monotónico y entrada con fecha límite, usando syscalls Linux directas.
%include "src/comunes/constantes.inc"

section .bss
    reloj_ts resq 2                ; struct timespec: tv_sec y tv_nsec.
    descriptor_poll resd 1
    eventos_poll resw 1
    retorno_poll resw 1
    byte_tiempo resb 1
    buffer_tiempo_numero resb TAM_BUFFER_ENTRADA

section .data
    error_tiempo_numero db "Entrada invalida; intenta de nuevo.", 10
    error_tiempo_numero_len equ $ - error_tiempo_numero

section .text
global tiempo_actual_ms, leer_linea_tiempo, leer_entero_tiempo
extern escribir, parsear_entero, validar_rango

; tiempo_actual_ms() -> RAX=milisegundos monotónicos, RDX=estado.
; CLOCK_MONOTONIC no retrocede por ajustes del reloj civil.
tiempo_actual_ms:
    mov     eax, SYS_CLOCK_GETTIME
    mov     edi, CLOCK_MONOTONIC
    lea     rsi, [rel reloj_ts]
    syscall
    test    rax, rax
    js      .error_reloj
    mov     rax, [rel reloj_ts]    ; Segundos desde origen monotónico.
    imul    rax, rax, 1000
    mov     rcx, [rel reloj_ts + 8]
    mov     rdx, 0
    mov     r8, 1000000
    mov     rax, rcx
    div     r8                     ; Nanosegundos / 1e6 = milisegundos parciales.
    mov     r9, rax
    mov     rax, [rel reloj_ts]
    imul    rax, rax, 1000
    add     rax, r9
    xor     edx, edx
    ret
.error_reloj:
    mov     rdx, ESTADO_ERROR
    ret

; leer_linea_tiempo(RDI=buffer, RSI=capacidad, RDX=fecha_limite_ms)
; -> RAX=longitud, RDX=estado. A diferencia de read bloqueante, poll espera solo
; hasta el límite y vuelve a comprobar el reloj antes de cada byte de la línea.
leer_linea_tiempo:
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 8                  ; Cuatro PUSH dejan RSP desalineado para CALL.
    mov     r12, rdi               ; Destino propiedad del llamador.
    mov     r13, rsi               ; Capacidad incluyendo terminador NUL.
    mov     r15, rdx               ; Deadline monotónico en milisegundos.
    xor     r14d, r14d             ; Longitud actual.
    test    r13, r13
    jz      .error_entrada
.esperar_byte:
    ; Obtener tiempo monotónico sin llamar a otra rutina ni bloquear.
    mov     eax, SYS_CLOCK_GETTIME
    mov     edi, CLOCK_MONOTONIC
    lea     rsi, [rel reloj_ts]
    syscall
    test    rax, rax
    js      .error_entrada
    mov     rcx, [rel reloj_ts + 8]
    mov     rax, rcx
    xor     edx, edx
    mov     r8, 1000000
    div     r8
    mov     r9, rax
    mov     rax, [rel reloj_ts]
    imul    rax, rax, 1000
    add     rax, r9
    cmp     rax, r15
    jae     .tiempo_agotado
    mov     r9, r15
    sub     r9, rax                ; Timeout restante para poll, en ms.
    mov     dword [rel descriptor_poll], FD_STDIN
    mov     word [rel eventos_poll], POLLIN
    mov     word [rel retorno_poll], 0
    mov     eax, SYS_POLL
    lea     rdi, [rel descriptor_poll]
    mov     esi, 1
    mov     edx, r9d
    syscall
    test    rax, rax
    js      .error_entrada
    jz      .esperar_byte          ; Timeout calculado: comprobar reloj exacto otra vez.
    mov     eax, SYS_READ
    xor     edi, edi
    lea     rsi, [rel byte_tiempo]
    mov     edx, 1
    syscall
    test    rax, rax
    js      .error_entrada
    jz      .fin_entrada
    cmp     byte [rel byte_tiempo], 10
    je      .linea_lista
    lea     rax, [r13 - 1]
    cmp     r14, rax
    jae     .drenar_linea          ; Conserva NUL y consume resto sin bloquear.
    mov     al, byte [rel byte_tiempo]
    mov     byte [r12 + r14], al
    inc     r14
    jmp     .esperar_byte
.drenar_linea:
    ; El byte actual ya fue consumido. Sigue usando poll hasta LF o deadline.
    cmp     byte [rel byte_tiempo], 10
    je      .linea_llena
.drenar_siguiente:
    call    esperar_y_leer_byte
    test    rdx, rdx
    jnz     .propagar_estado
    cmp     byte [rel byte_tiempo], 10
    jne     .drenar_siguiente
.linea_llena:
    mov     byte [r12 + r13 - 1], 0
    lea     rax, [r13 - 1]
    mov     edx, ESTADO_BUFFER_LLENO
    jmp     .salida
.linea_lista:
    test    r14, r14
    jz      .terminar
    cmp     byte [r12 + r14 - 1], 13
    jne     .terminar
    dec     r14
.terminar:
    mov     byte [r12 + r14], 0
    mov     rax, r14
    xor     edx, edx
    jmp     .salida
.fin_entrada:
    xor     eax, eax
    mov     edx, ESTADO_FIN_ENTRADA
    jmp     .salida
.tiempo_agotado:
    mov     rax, r14
    mov     edx, ESTADO_TIEMPO_AGOTADO
    jmp     .salida
.error_entrada:
    mov     rax, -1
    mov     edx, ESTADO_ERROR
    jmp     .salida
.propagar_estado:
    ; esperar_y_leer_byte devuelve estado en RDX y bytes acumulados no se exponen.
    mov     rax, r14
.salida:
    add     rsp, 8
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    ret

; Rutina interna que espera hasta deadline y consume un byte en byte_tiempo.
; Es llamada solo al drenar una línea larga; usa el mismo pollfd y reloj estático.
esperar_y_leer_byte:
    ; La ruta de desborde es poco frecuente. Se reutiliza leer_linea_tiempo con
    ; capacidad 1 para esperar una línea completa, evitando espera bloqueante.
    ; La llamada no puede servir para descartar byte a byte; se implementa la
    ; espera aquí explícitamente para conservar la fecha límite original.
    mov     eax, SYS_CLOCK_GETTIME
    mov     edi, CLOCK_MONOTONIC
    lea     rsi, [rel reloj_ts]
    syscall
    test    rax, rax
    js      .error_drenaje
    mov     rax, [rel reloj_ts]
    imul    rax, rax, 1000
    mov     rcx, [rel reloj_ts + 8]
    mov     rdx, 0
    mov     r8, 1000000
    mov     rax, rcx
    div     r8
    mov     r9, rax
    mov     rax, [rel reloj_ts]
    imul    rax, rax, 1000
    add     rax, r9
    cmp     rax, r15
    jae     .timeout_drenaje
    mov     r9, r15
    sub     r9, rax
    mov     dword [rel descriptor_poll], FD_STDIN
    mov     word [rel eventos_poll], POLLIN
    mov     eax, SYS_POLL
    lea     rdi, [rel descriptor_poll]
    mov     esi, 1
    mov     edx, r9d
    syscall
    test    rax, rax
    js      .error_drenaje
    jz      esperar_y_leer_byte
    mov     eax, SYS_READ
    xor     edi, edi
    lea     rsi, [rel byte_tiempo]
    mov     edx, 1
    syscall
    test    rax, rax
    js      .error_drenaje
    jz      .eof_drenaje
    xor     edx, edx
    ret
.timeout_drenaje:
    mov     edx, ESTADO_TIEMPO_AGOTADO
    ret
.eof_drenaje:
    mov     edx, ESTADO_FIN_ENTRADA
    ret
.error_drenaje:
    mov     edx, ESTADO_ERROR
    ret

; leer_entero_tiempo(prompt,len,min,max,deadline_ms) -> RAX=valor y RDX=estado.
; Si se vence el tiempo mientras espera o ante una entrada inválida, se mantiene
; el deadline original: los reintentos también consumen tiempo.
leer_entero_tiempo:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    mov     r12, rdi               ; Texto de prompt.
    mov     r13, rsi               ; Longitud de prompt.
    mov     r14, rdx               ; Límite mínimo.
    mov     r15, rcx               ; Límite máximo.
    mov     rbx, r8                ; Fecha límite monotónica absoluta.
.reintentar:
    mov     rdi, r12
    mov     rsi, r13
    call    escribir
    lea     rdi, [rel buffer_tiempo_numero]
    mov     esi, TAM_BUFFER_ENTRADA
    mov     rdx, rbx
    call    leer_linea_tiempo
    cmp     edx, ESTADO_TIEMPO_AGOTADO
    je      .retornar_estado
    cmp     edx, ESTADO_FIN_ENTRADA
    je      .retornar_estado
    cmp     edx, ESTADO_ERROR
    je      .retornar_estado
    cmp     edx, ESTADO_OK
    jne     .entrada_mala
    mov     rsi, rax
    lea     rdi, [rel buffer_tiempo_numero]
    call    parsear_entero
    cmp     edx, ESTADO_OK
    jne     .entrada_mala
    mov     rdi, rax
    mov     rsi, r14
    mov     rdx, r15
    call    validar_rango
    test    rax, rax
    jnz     .entrada_mala
    ; El valor tiene que volver en RAX; parsearlo de nuevo evita buffer temporal
    ; de valor y mantiene simples los datos vivos entre procedimientos.
    lea     rdi, [rel buffer_tiempo_numero]
    mov     rsi, TAM_BUFFER_ENTRADA
    call    longitud_decimal
    lea     rdi, [rel buffer_tiempo_numero]
    mov     rsi, rax
    call    parsear_entero
    xor     edx, edx
    jmp     .retornar
.entrada_mala:
    lea     rdi, [rel error_tiempo_numero]
    mov     esi, error_tiempo_numero_len
    call    escribir
    jmp     .reintentar
.retornar_estado:
    ; RDX conserva el estado temporal de leer_linea_tiempo.
.retornar:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret

; longitud_decimal(buffer, capacidad) -> RAX longitud hasta NUL.
; Solo se invoca sobre buffer_tiempo_numero, que leer_linea_tiempo termina en NUL.
longitud_decimal:
    xor     eax, eax
.buscar_nul:
    cmp     rax, rsi
    jae     .fin_longitud
    cmp     byte [rdi + rax], 0
    je      .fin_longitud
    inc     rax
    jmp     .buscar_nul
.fin_longitud:
    ret
