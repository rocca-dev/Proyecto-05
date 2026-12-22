# Compilación ELF64 de las modalidades actualmente implementadas.
NASM ?= nasm
LD ?= ld
BUILD := build
OBJ := $(BUILD)/main.o $(BUILD)/menu.o $(BUILD)/sonidos.o $(BUILD)/validaciones.o $(BUILD)/aleatorio.o $(BUILD)/temporizador.o $(BUILD)/archivos.o $(BUILD)/puntuaciones.o $(BUILD)/ordenamiento.o $(BUILD)/modo_clasico.o $(BUILD)/modo_desafio.o $(BUILD)/modo_contrareloj.o
BIN := $(BUILD)/adivinanza

.PHONY: all clean
all: $(BIN)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/main.o: src/main.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/menu.o: src/interfaz/menu.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/sonidos.o: src/interfaz_sonido/sonidos.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/validaciones.o: src/entrada/validaciones.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/aleatorio.o: src/generador/aleatorio.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/temporizador.o: src/tiempo/temporizador.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/archivos.o: src/estadisticas/archivos.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/puntuaciones.o: src/estadisticas/puntuaciones.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/ordenamiento.o: src/estadisticas/ordenamiento.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/modo_clasico.o: src/juego/modo_clasico.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/modo_desafio.o: src/juego/modo_desafio.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BUILD)/modo_contrareloj.o: src/juego/modo_contrareloj.asm src/comunes/constantes.inc | $(BUILD)
	$(NASM) -f elf64 -I ./ -o $@ $<

$(BIN): $(OBJ)
	$(LD) -o $@ $(OBJ)

clean:
	rm -f $(OBJ) $(BIN)
