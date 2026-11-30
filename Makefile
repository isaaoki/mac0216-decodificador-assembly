NASM = nasm
LD = ld
TARGET = tarefa3
OBJECT = tarefa3.o
SOURCE = tarefa3-Grupo9.asm

all: $(TARGET)

$(TARGET): $(OBJECT) 
	$(LD) $(OBJECT) -o $(TARGET)

$(OBJECT): $(SOURCE) 
	$(NASM) -f elf64 $(SOURCE) -o $(OBJECT)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -f $(OBJECT) $(TARGET)