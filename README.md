# Decodificador UTF-8 em Assembly (NASM x86-64)

Programa em Assembly NASM para Linux de 64 bits que lê um arquivo de texto codificado em UTF-8 e grava em outro arquivo o *code point* Unicode de cada caractere, em hexadecimal, um por linha.

Exemplo: se `entrada.txt` contém `ABç` seguido de uma quebra de linha, a saída é

```
0x41
0x42
0xE7
0xA
```

## Estrutura do repositório

```
.
├── .gitattributes
├── Makefile                  # montar, ligar e testar
├── README.md                 
├── relatorio/
│   └── main.tex              # relatório
├── tarefa3-Grupo9.asm        # código-fonte
└── testes/
    ├── entradas/             # arquivos de entrada fornecidos
    └── saidas_esperadas/     # saídas de referência
```

## Como montar e ligar

Com o Makefile:

```bash
make
```

Ou manualmente:

```bash
nasm -f elf64 tarefa3-Grupo9.asm -o tarefa3.o
ld tarefa3.o -o tarefa3
```

## Como executar

```bash
./tarefa3
```

O programa pede dois nomes de arquivo (caminhos relativos ao diretório atual):

```
Digite o nome do arquivo de entrada: testes/entradas/teste1_ascii.txt
Digite o nome do arquivo de saída: minha_saida.txt
```

Se o arquivo de entrada não puder ser aberto (ou ocorrer outro erro de E/S), o programa encerra com código de saída `1`, sem mensagem. Em caso de sucesso, o código de saída é `0`.

## Como testar

Compare a saída gerada com a de referência. Se o `diff` não imprimir nada, os arquivos são iguais.

```bash
./tarefa3-Grupo9   # entrada: testes/entradas/teste1_ascii.txt
                   # saída:   minha_saida.txt
diff testes/saidas_esperadas/teste1_ascii_saida.txt minha_saida.txt
```

## Como funciona

Algoritmo para cada caractere:

1. Lê o primeiro byte e identifica o tamanho pelos bits mais altos.
2. Remove os bits de controle, mantendo só os bits de dados.
3. Para cada byte de continuação, lê o byte, descartando o prefixo `10` (mantém 6 bits), desloca o acumulador 6 bits à esquerda e junta (`shl` + `or`).
4. Converte o valor para hexadecimal maiúsculo com prefixo `0x`, acrescenta LF e grava no arquivo de saída (sem o NUL).
5. Repete até `sys_read` retornar 0 (fim do arquivo).

Exemplo: `F0 9F 98 8E` → `000` + `011111` + `011000` + `001110` = `U+1F60E`.

## Funções obrigatórias

Todos os parâmetros são passados pela pilha (8 bytes cada); o **primeiro
parâmetro é empilhado por último**. O retorno fica em `RAX`.

| Função | Descrição |
|--------|-----------|
| `le_string(char* buffer, int tam_max)` | Lê uma linha da entrada padrão (`sys_read`) até ENTER ou `tam_max-1` caracteres; grava a string com NUL e devolve a quantidade lida |
| `escreve_string(char* buffer)` | Escreve na saída padrão uma string terminada em NUL (`sys_write`) |
| `abre_arquivo(char* nome, int modo)` | Abre com `sys_open`; modo `0` = leitura, `577` = escrita/criação/truncamento; permissões `438`. Devolve o descritor ou `-1` |
| `fecha_arquivo(int descritor)` | Fecha com `sys_close`; devolve `0` ou `-1` |
| `le_byte_arquivo(int descritor, char* byte_arq)` | Lê 1 byte; devolve `1` (leu), `0` (fim do arquivo) ou valor negativo (erro) |
| `grava_string_arquivo(int descritor, char* buffer)` | Grava a string com LF, sem o NUL |
| `gera_string_hexadecimal(int valor, char* buffer)` | Converte o valor para `0x...` maiúsculo, acrescenta LF e NUL |