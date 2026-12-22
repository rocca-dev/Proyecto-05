; Menú de consola con marco y jerarquía visual mediante secuencias ANSI.
%include "src/comunes/constantes.inc"

section .data
    menu_completo db 27, "[36m"
        db "+------------------------------------------+", 10
        db "|          JUEGO DE ADIVINANZA             |", 10
        db "+------------------------------------------+", 10
        db 27, "[0m", 27, "[32m", "  1. Modo clasico", 10
        db 27, "[33m", "  2. Modo desafio", 10
        db 27, "[35m", "  3. Modo contrarreloj", 10
        db 27, "[36m", "  4. Mostrar puntuaciones", 10
        db 27, "[31m", "  0. Salir", 10
        db 27, "[0m"
    menu_completo_len equ $ - menu_completo
    prompt_opcion db "Opcion: "
    prompt_opcion_len equ $ - prompt_opcion

section .text
global mostrar_menu, leer_opcion_menu
extern escribir, leer_entero_rango

; mostrar_menu() dibuja el bloque completo y devuelve el resultado de write.
mostrar_menu:
    lea     rdi, [rel menu_completo]
    mov     esi, menu_completo_len
    jmp     escribir                ; Tail call: reutiliza retorno del llamador.

; leer_opcion_menu() muestra el menú y acepta exclusivamente 0..4.
; Devuelve la opción validada en RAX; entradas incorrectas se vuelven a pedir.
leer_opcion_menu:
    push    rbx                     ; Alinea RSP para las llamadas ABI.
    call    mostrar_menu
    lea     rdi, [rel prompt_opcion]
    mov     esi, prompt_opcion_len
    xor     edx, edx
    mov     ecx, 4
    call    leer_entero_rango
    pop     rbx
    ret
