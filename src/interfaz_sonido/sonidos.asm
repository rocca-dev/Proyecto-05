; Reproducción opcional de recursos WAV mediante aplay en un proceso hijo.
; No se usa shell: fork + execve evita interpretar rutas como comandos.
%include "src/comunes/constantes.inc"

%define SYS_FORK                 57
%define SYS_EXECVE               59
%define SYS_WAIT4                61

section .data
    ruta_reproductor db "/usr/bin/aplay", 0
    argumento_silencioso db "-q", 0
    ruta_victoria db "recursos/victoria.wav", 0
    ruta_derrota db "recursos/derrota.wav", 0
    argv_victoria dq ruta_reproductor, argumento_silencioso, ruta_victoria, 0
    argv_derrota dq ruta_reproductor, argumento_silencioso, ruta_derrota, 0
    env_xdg db "XDG_RUNTIME_DIR=/run/user/1000", 0
    entorno_audio dq env_xdg, 0

section .text
global reproducir_sonido

; reproducir_sonido(RDI=1 victoria, RDI=0 derrota) -> RAX=0 si se pudo lanzar.
; El padre espera al hijo para evitar zombies; la partida continúa si falla.
reproducir_sonido:
    push    r12
    mov     r12, rdi                ; Conservar selección mientras fork devuelve PID.
    mov     eax, SYS_FORK
    syscall
    test    rax, rax
    js      .error_fork
    jz      .proceso_hijo
    mov     r12, rax                ; PID del reproductor hijo.
    mov     eax, SYS_WAIT4
    mov     rdi, r12
    xor     esi, esi                ; Sin buffer de estado: no se inspecciona la salida.
    xor     edx, edx                ; Espera bloqueante breve hasta fin del WAV.
    xor     r10d, r10d
    syscall
    xor     eax, eax
    pop     r12
    ret
.proceso_hijo:
    mov     eax, SYS_EXECVE
    lea     rdi, [rel ruta_reproductor]
    test    r12, r12
    jz      .usar_derrota
    lea     rsi, [rel argv_victoria]
    jmp     .ejecutar
.usar_derrota:
    lea     rsi, [rel argv_derrota]
.ejecutar:
    lea     rdx, [rel entorno_audio]
    syscall                        ; Si no existe aplay, execve falla en el hijo.
    mov     eax, SYS_EXIT
    mov     edi, 127
    syscall
.error_fork:
    mov     eax, ESTADO_ERROR
    pop     r12
    ret

