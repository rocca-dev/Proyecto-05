; Macros pequeñas para evitar repetir la preparación de syscalls frecuentes.
; Son expansiones de ensamblado: no crean procedimientos ni marcos de pila.

; Escribe RDX bytes desde RSI al descriptor indicado en RDI.
; Al regresar, RAX conserva el resultado del syscall (bytes o error negativo).
; El llamador debe comprobar escrituras parciales y reintentar si corresponde.
%macro ESCRIBIR 3
    mov     rax, SYS_WRITE
    mov     rdi, %1
    mov     rsi, %2
    mov     rdx, %3
    syscall
%endmacro

; Lee como máximo %3 bytes desde el descriptor %1 al buffer %2.
; RAX devuelve bytes leídos, cero ante EOF o un error negativo.
; El llamador debe reservar al menos %3 bytes en el destino.
%macro LEER 3
    mov     rax, SYS_READ
    mov     rdi, %1
    mov     rsi, %2
    mov     rdx, %3
    syscall
%endmacro
