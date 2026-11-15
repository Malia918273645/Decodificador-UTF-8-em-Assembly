NASM      := nasm
NASMFLAGS := -f elf64 -g -F dwarf
SRC       := tarefa3-Grupo11.asm
EXE       := tarefa3
OBJ       := build/tarefa3.o

.PHONY: all test clean

all: $(EXE)

$(EXE): $(OBJ)
	ld $(OBJ) -o $(EXE)

$(OBJ): $(SRC) | build
	$(NASM) $(NASMFLAGS) $(SRC) -o $(OBJ)

build:
	mkdir -p build

test: $(EXE)
	./testar.sh entradas saidas_esperadas ./$(EXE)
	./testar.sh testes_extra/entradas testes_extra/saidas_esperadas ./$(EXE)

clean:
	rm -rf build $(EXE)