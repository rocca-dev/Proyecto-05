; Orden estable de registros por modalidad y criterio propio de cada modalidad.
%include "src/comunes/constantes.inc"

section .bss
    registro_temporal resb TAM_REGISTRO_MEMORIA

section .text
global ordenar_registros

; ordenar_registros(RDI=array, RSI=cantidad) ordena in-place mediante inserción.
; C/D: victorias primero, luego menos intentos. T: victorias, menos intentos,
; y más segundos restantes como desempate. No mezcla métricas entre modos.
ordenar_registros:
    push    rbx
    push    r12
    push    r13
    push    r14
    push    r15
    mov     r12, rdi                ; Base del vector de registros de 48 bytes.
    mov     r13, rsi                ; Cantidad validada, como máximo MAX_REGISTROS.
    mov     r14, 1                  ; Índice del registro a insertar.
.siguiente:
    cmp     r14, r13
    jae     .fin_ordenamiento
    mov     rax, r14
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rsi, [r12 + rax]
    lea     rdi, [rel registro_temporal]
    mov     ecx, TAM_REGISTRO_MEMORIA
    rep     movsb                   ; Copia completa para abrir espacio al insertar.
    mov     r15, r14                ; j = i.
.comparar:
    test    r15, r15
    jz      .insertar
    mov     rax, r15
    dec     rax
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rbx, [r12 + rax]        ; Registro anterior al hueco actual.
    mov     al, [rel registro_temporal + REC_MODALIDAD]
    cmp     al, [rbx + REC_MODALIDAD]
    jb      .desplazar
    ja      .insertar
    mov     al, [rel registro_temporal + REC_RESULTADO]
    cmp     al, [rbx + REC_RESULTADO]
    ja      .desplazar              ; Victoria (1) antes que derrota (0).
    jb      .insertar
    mov     rax, [rel registro_temporal + REC_INTENTOS]
    cmp     rax, [rbx + REC_INTENTOS]
    jb      .desplazar              ; Menos intentos es mejor dentro del grupo.
    ja      .insertar
    cmp     byte [rel registro_temporal + REC_MODALIDAD], 'T'
    jne     .insertar              ; Clásico/Desafío quedan estables en empate.
    mov     rax, [rel registro_temporal + REC_METRICA]
    cmp     rax, [rbx + REC_METRICA]
    ja      .desplazar              ; En reloj, más segundos restantes desempata.
    jmp     .insertar
.desplazar:
    mov     rax, r15
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rdi, [r12 + rax]
    mov     rsi, rbx
    mov     ecx, TAM_REGISTRO_MEMORIA
    rep     movsb
    dec     r15
    jmp     .comparar
.insertar:
    mov     rax, r15
    imul    rax, TAM_REGISTRO_MEMORIA
    lea     rdi, [r12 + rax]
    lea     rsi, [rel registro_temporal]
    mov     ecx, TAM_REGISTRO_MEMORIA
    rep     movsb
    inc     r14
    jmp     .siguiente
.fin_ordenamiento:
    pop     r15
    pop     r14
    pop     r13
    pop     r12
    pop     rbx
    ret
