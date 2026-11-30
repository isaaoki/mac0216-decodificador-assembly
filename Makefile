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

.PHONY: all run clean test

test: $(TARGET)
	printf 'testes/entradas/teste1_ascii.txt\n/tmp/s1.txt\n' | ./$(TARGET) >/dev/null
	diff testes/saidas_esperadas/teste1_ascii_saida.txt /tmp/s1.txt
	printf 'testes/entradas/teste2_multibyte.txt\n/tmp/s2.txt\n' | ./$(TARGET) >/dev/null
	diff testes/saidas_esperadas/teste2_multibyte_saida.txt /tmp/s2.txt
	printf 'testes/entradas/teste3_misto.txt\n/tmp/s3.txt\n' | ./$(TARGET) >/dev/null
	diff testes/saidas_esperadas/teste3_misto_saida.txt /tmp/s3.txt