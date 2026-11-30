NASM = nasm
LD = ld
TARGET = tarefa3
OBJECT = tarefa3.o
SOURCE = tarefa3-Grupo9.asm
.PHONY: all run clean test

all: $(TARGET)

$(TARGET): $(OBJECT) 
	$(LD) $(OBJECT) -o $(TARGET)

$(OBJECT): $(SOURCE) 
	$(NASM) -f elf64 $(SOURCE) -o $(OBJECT)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -f $(OBJECT) $(TARGET)

test: $(TARGET)
	@for f in testes/entradas/*.txt; do n=$$(basename $$f .txt); printf "$$f\n/tmp/$${n}_saida.txt\n" | ./$(TARGET) >/dev/null && diff testes/saidas_esperadas/$${n}_saida.txt /tmp/$${n}_saida.txt || exit 1; done