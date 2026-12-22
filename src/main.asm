; Punto de entrada Linux x86-64: despacha los módulos de interfaz y juego.

%include "src/comunes/constantes.inc"

section .text
global _start
extern leer_opcion_menu, jugar_clasico, jugar_desafio, jugar_contrareloj
extern mostrar_puntuaciones

_start:
 .menu_principal:
    call    leer_opcion_menu
    test    rax, rax
    jz      .salir
    cmp     rax, 1
    je      .clasico
    cmp     rax, 2
    je      .desafio
    cmp     rax, 3
    je      .contrareloj
    call    mostrar_puntuaciones
    jmp     .menu_principal
.contrareloj:
    call    jugar_contrareloj
    jmp     .menu_principal
.desafio:
    call    jugar_desafio
    jmp     .menu_principal
.clasico:
    call    jugar_clasico
    jmp     .menu_principal
.salir:
    xor     edi, edi
    mov     eax, SYS_EXIT
    syscall
