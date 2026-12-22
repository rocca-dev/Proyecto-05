; Constantes compartidas del juego.
; Se incluyen desde archivos NASM con: %include "src/comunes/constantes.inc"
; Los tamaños se expresan en bytes y se respetan al leer/escribir buffers.

; --- ABI Linux x86-64: números de syscall ---
%define SYS_READ                0
%define SYS_WRITE               1
%define SYS_OPEN                 2
%define SYS_CLOSE                3
%define SYS_POLL                  7
%define SYS_IOCTL                16
%define SYS_TIME                201
%define SYS_CLOCK_GETTIME       228
%define SYS_OPENAT              257
%define SYS_EXIT                60

; --- Descriptores estándar ---
%define FD_STDIN                 0
%define FD_STDOUT                1
%define FD_STDERR                2

; --- Límites de memoria de la aplicación (bytes) ---
%define TAM_BUFFER_ENTRADA     128
%define TAM_BUFFER_SALIDA      512
%define TAM_BUFFER_ARCHIVO    4096
%define TAM_LINEA_PUNTOS       160
%define MAX_REGISTROS           25

; --- Estados devueltos por rutinas internas ---
%define ESTADO_OK                0
%define ESTADO_ERROR             1
%define ESTADO_FIN_ENTRADA       2
%define ESTADO_BUFFER_LLENO      3
%define ESTADO_TIEMPO_AGOTADO    4

%define CLOCK_MONOTONIC           1
%define POLLIN                    1
%define TCFLSH               0x540B
%define TCIFLUSH                  0

; --- Registro parseado de puntuación (48 bytes) ---
%define REC_MODALIDAD             0
%define REC_RESULTADO             1
%define REC_INTENTOS              8
%define REC_METRICA              16
%define REC_INFERIOR             24
%define REC_SUPERIOR             32
%define REC_EPOCH                40
%define TAM_REGISTRO_MEMORIA     48

%define O_WRONLY                  1
%define O_CREAT                  64
%define O_APPEND               1024

; --- Colores ANSI para salida de terminal ---
%define ANSI_RESET       27, "[0m"
%define ANSI_VERDE       27, "[32m"
%define ANSI_AMARILLO    27, "[33m"
%define ANSI_ROJO        27, "[31m"
%define ANSI_CIAN        27, "[36m"

; --- Límites semánticos ---
%define MIN_INTENTOS             1
%define MAX_RANGO_JUEGO  2147483647
