; Serialización y acceso append/read del archivo persistente de puntuaciones.
%include "src/comunes/constantes.inc"

section .data
    ruta_puntos db "data/puntos.txt", 0

section .bss
    buffer_registro resb TAM_LINEA_PUNTOS
    buffer_digitos resb 32
    buffer_archivo resb TAM_BUFFER_ARCHIVO

section .text
global registrar_partida, cargar_archivo_puntos, buffer_archivo

; registrar_partida(modalidad,intentos,metrica,inferior,superior,resultado)
; Modalidad: 'C','D' o 'T'; resultado: 1 victoria, 0 derrota.
; Devuelve RAX=0 al guardar, negativo ante error de syscall.
registrar_partida:
    push    rbp
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    sub     rsp, 40                 ; 40 bytes locales y RSP alineado antes de CALL.
    mov     rbp, rdi                ; Modalidad.
    mov     rbx, rsi                ; Intentos consumidos.
    mov     [rsp + 8], rdx          ; Guardar métrica en espacio local.
    mov     [rsp + 16], rcx         ; Guardar límite inferior.
    mov     [rsp + 24], r8          ; Guardar límite superior.
    mov     [rsp + 32], r9          ; Guardar resultado.
    mov     eax, SYS_TIME
    xor     edi, edi                ; time(NULL): segundos Unix UTC.
    syscall
    mov     [rsp], rax              ; Conservar fecha/hora mientras se serializa.
    xor     r12d, r12d              ; R12 pasa a ser cursor del buffer de texto.
    mov     byte [rel buffer_registro], bpl
    inc     r12
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, rbx
    call    agregar_numero
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, [rsp + 8]
    call    agregar_numero
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, [rsp + 16]
    call    agregar_numero
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, [rsp + 24]
    call    agregar_numero
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, [rsp + 32]
    call    agregar_numero
    mov     dil, ';'
    call    agregar_caracter
    mov     rdi, [rsp]
    call    agregar_numero
    mov     dil, 10
    call    agregar_caracter

    mov     eax, SYS_OPENAT
    mov     rdi, -100               ; AT_FDCWD: ruta relativa al directorio actual.
    lea     rsi, [rel ruta_puntos]
    mov     edx, O_WRONLY | O_CREAT | O_APPEND
    mov     r10d, 420               ; Permiso inicial 0644, sujeto a umask.
    syscall
    test    rax, rax
    js      .fin_archivo
    mov     r14, rax                ; Descriptor abierto.
    lea     r13, [rel buffer_registro]
    mov     r15, r12                ; Longitud de la línea construida.
.escribir_registro:
    test    r15, r15
    jz      .cerrar_archivo
    mov     eax, SYS_WRITE
    mov     rdi, r14
    mov     rsi, r13
    mov     rdx, r15
    syscall
    test    rax, rax
    js      .error_escritura
    jz      .error_sin_progreso
    add     r13, rax
    sub     r15, rax
    jmp     .escribir_registro
.cerrar_archivo:
    mov     eax, SYS_CLOSE
    mov     rdi, r14
    syscall
    xor     eax, eax
    jmp     .salir
.error_sin_progreso:
    mov     rax, -5
.error_escritura:
    push    rax                     ; Guardar error mientras se cierra descriptor.
    mov     eax, SYS_CLOSE
    mov     rdi, r14
    syscall
    pop     rax
    jmp     .salir
.fin_archivo:
.salir:
    add     rsp, 40
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    pop     rbp
    ret

; agregar_caracter(DIL=byte) añade un byte al buffer_registro.
agregar_caracter:
    lea     r11, [rel buffer_registro]
    mov     [r11 + r12], dil
    inc     r12
    ret

; agregar_numero(RDI=uint64) convierte el entero a ASCII y lo anexa al registro.
agregar_numero:
    lea     r9, [rel buffer_digitos + 32]
    xor     r8d, r8d
    mov     r10d, 10
    test    rdi, rdi
    jnz     .convertir
    dec     r9
    mov     byte [r9], '0'
    inc     r8
    jmp     .copiar
.convertir:
    mov     rax, rdi
    xor     edx, edx
    div     r10
    add     dl, '0'
    dec     r9
    mov     [r9], dl
    inc     r8
    mov     rdi, rax
    test    rdi, rdi
    jnz     .convertir
.copiar:
    lea     rdi, [rel buffer_registro]
    add     rdi, r12
    mov     rsi, r9
    mov     rcx, r8
    rep     movsb
    add     r12, r8
    ret

; cargar_archivo_puntos() -> RAX=bytes cargados, RDX=estado.
; Lee como máximo TAM_BUFFER_ARCHIVO bytes; ENOENT representa lista vacía válida.
cargar_archivo_puntos:
    push    r12
    mov     eax, SYS_OPENAT
    mov     rdi, -100
    lea     rsi, [rel ruta_puntos]
    xor     edx, edx                ; O_RDONLY.
    xor     r10d, r10d
    syscall
    cmp     rax, -2                ; ENOENT: todavía no hay resultados.
    je      .sin_archivo
    test    rax, rax
    js      .error_carga
    mov     r8, rax                 ; Descriptor.
    lea     r9, [rel buffer_archivo]
    xor     r12d, r12d              ; Bytes acumulados.
.leer_archivo:
    mov     eax, SYS_READ
    mov     rdi, r8
    lea     rsi, [r9 + r12]
    mov     rdx, TAM_BUFFER_ARCHIVO
    sub     rdx, r12
    jz      .limite_archivo
    syscall
    test    rax, rax
    js      .error_lectura
    jz      .cerrar_lectura
    add     r12, rax
    jmp     .leer_archivo
.cerrar_lectura:
    mov     eax, SYS_CLOSE
    mov     rdi, r8
    syscall
    mov     rax, r12
    xor     edx, edx
    pop     r12
    ret
.limite_archivo:
    mov     eax, SYS_CLOSE
    mov     rdi, r8
    syscall
    mov     eax, TAM_BUFFER_ARCHIVO
    mov     edx, ESTADO_BUFFER_LLENO
    pop     r12
    ret
.error_lectura:
    push    rax
    mov     eax, SYS_CLOSE
    mov     rdi, r8
    syscall
    pop     rax
.error_carga:
    mov     rdx, ESTADO_ERROR
    pop     r12
    ret
.sin_archivo:
    xor     eax, eax
    xor     edx, edx
    pop     r12
    ret
