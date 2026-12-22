; Generador de un valor inclusivo en un rango usando RDTSC y semilla de usuario.
%include "src/comunes/constantes.inc"

section .text
global generar_aleatorio

; generar_aleatorio(RDI=inferior, RSI=superior, RDX=semilla) -> RAX=objetivo.
; El llamador debe entregar inferior <= superior <= MAX_RANGO_JUEGO.
; RDTSC entrega EDX:EAX. Se mezcla con la semilla y se reduce al tamaño del rango.
generar_aleatorio:
    mov     r8, rdx                ; Guardar semilla antes de que RDTSC reemplace EDX.
    mov     r9, rsi
    sub     r9, rdi
    inc     r9                     ; Tamaño inclusivo, siempre >= 1.
    rdtsc
    shl     rdx, 32
    or      rax, rdx               ; RAX = contador de ciclos de 64 bits.
    xor     rax, r8                ; La semilla del usuario cambia el estado inicial.
    xor     edx, edx
    div     r9                     ; RDX = residuo, dentro de [0, tamaño - 1].
    add     rdx, rdi
    mov     rax, rdx
    ret
