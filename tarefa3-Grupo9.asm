; Decodificador UTF-8 em Assembly (NASM x86-64, Linux)

section .data
    msg_entrada db "Digite o nome do arquivo de entrada: ", 0
    msg_saida   db "Digite o nome do arquivo de saída: ", 0

section .bss
    nome_entrada resb 256 ; nome do arquivo de entrada
    nome_saida   resb 256 ; nome do arquivo de saída 
    byte_arq     resb 1 ; último byte lido do arquivo
    buffer_hex   resb 16 ; "0x" + hex + LF + NUL
    descr_entrada resq 1 ; descritor do arquivo de entrada
    descr_saida   resq 1 ; descritor do arquivo de saída 

section .text
    global _start

; ---------------------------------------------------------------------
; PROGRAMA PRINCIPAL
; Registradores usados:
;   R12 = code point sendo montado
;   R13 = quantidade de bytes de continuação que ainda faltam ler
;   AL/BL = byte atual / temporário para testar os bits de controle
; ---------------------------------------------------------------------
_start:
    ; 1. Solicitar o nome do arquivo de entrada
    push msg_entrada ; 1o parametro (8 bytes)
    call escreve_string
    add rsp, 8 ; Retira parametro da pilha (1 param = 8 bytes)

    ; Ler o nome do arquivo de entrada
    push 256 ; 2o parametro (8 bytes)
    push nome_entrada ; 1o parametro (8 bytes)
    call le_string
    add rsp, 16 ; Retira parametro da pilha (2 param = 16 bytes)

    ; 2. Solicitar o nome do arquivo de saída
    push msg_saida ; 1o parametro (8 bytes)
    call escreve_string
    add rsp, 8 ; Retira parametro da pilha (1 param = 8 bytes)

    ; Ler o nome do arquivo de saída
    push 256 ; 2o parametro (8 bytes)
    push nome_saida ; 1o parametro (8 bytes)
    call le_string
    add rsp, 16 ; Retira parametros da pilha (2 param = 16 bytes)

    ; 3. Abrir os arquivos 
    push 0 ; 2o parametro (abrindo arquivo para leitura)
    push nome_entrada ; 1o parametro (8 bytes)
    call abre_arquivo
    add rsp, 16 ; Retira parametros da pilha (2 param = 16 bytes)
    cmp rax, -1 ; Verifica se houve falha ao abrir
    je erro
    mov [descr_entrada], rax ; Guarda o descritor

    push 577 ; 2o parametro (abrindo arquivo com flag de criação, escrita e truncamento)
    push nome_saida ; 1o parametro (8 bytes)
    call abre_arquivo
    add rsp, 16 ; Retira parametros da pilha (2 param = 16 bytes)
    cmp rax, -1 ; Verifica se houve falha ao abrir
    je erro_saida
    mov [descr_saida], rax ; Guarda o descritor

.proximo_caractere:
    ; 4. Loop de leitura byte a byte do arquivo
    push byte_arq ; 2o parametro (8 bytes)
    push qword [descr_entrada] ; 1o parametro (8 bytes)
    call le_byte_arquivo
    add rsp, 16
    cmp rax, 0 ; Verifica se houve erro (negativo) ou o arquivo está vazio (0)
    jl erro
    je fim_programa

    ; 5. Determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    mov al, [byte_arq]

    mov bl, al 
    and bl, 10000000b ; pega o bit mais significativo
    cmp bl, 00000000b ; 0xxxxxxx = 1 byte
    je .sequencia_possui_1_byte

    mov bl, al 
    and bl, 11100000b ; pega os 3 bits mais significativos
    cmp bl, 11000000b ; 110xxxxx = 2 bytes
    je .sequencia_possui_2_bytes

    mov bl, al 
    and bl, 11110000b ; pega os 4 bits mais significativos
    cmp bl, 11100000b ; 1110xxxx = 3 bytes
    je .sequencia_possui_3_bytes
    jmp .sequencia_possui_4_bytes ; 11110xxx = 4 bytes


; R13: número de bytes de continuação a serem lidos
; AL: byte original retirando os primeiros bytes que indicam tamanho
.sequencia_possui_1_byte:
    mov r13, 0 
    and al, 01111111b ; 7 bits de dados 
    jmp .inicio_reconstruir

.sequencia_possui_2_bytes:
    mov r13, 1
    and al, 00011111b ; 5 bits de dados
    jmp .inicio_reconstruir

.sequencia_possui_3_bytes:
    mov r13, 2
    and al, 00001111b ; 4 bits de dados
    jmp .inicio_reconstruir

.sequencia_possui_4_bytes:
    mov r13, 3
    and al, 00000111b ; 3 bits de dados
    jmp .inicio_reconstruir

.inicio_reconstruir:
    ; R12 = acumula todos os bits de informação
    movzx r12, al ; Copia valor de AL (8 bits) para R12 (64 bits) preenchendo bits superiores com 0

.reconstruir:
    cmp r13, 0 ; Verifica se terminou de ler bytes
    je .fim_reconstruir
    
    ; Lê próximo byte
    push byte_arq ; 2o parametro (8 bytes)
    push qword [descr_entrada] ; 1o parametro (8 bytes)
    call le_byte_arquivo
    add rsp, 16 ; Retira parametros da pilha
    cmp rax, 1 ; Lê apenas 1 byte
    jne erro ; Verifica erro de leitura 

    ; 6. Combinar bits para reconstruir o code point
    movzx rax, byte [byte_arq] ; Coloca byte do arquivo no RAX preenchendo bits superiores com 0
    and al, 00111111b ; Extrai 6 ultimos bits dos ultimos 8 bits de RAX, descartando prefixo "10"
    shl r12, 6 ; Abre espaço de 6 bits à direita
    or r12, rax ; Junta os valores de R12 e RAX
    dec r13 ; Diminui quantidade de bits
    jmp .reconstruir

.fim_reconstruir:
    ; 7. Chama gera_string_hexadecimal e grava_string_arquivo
    push buffer_hex ; 2o parametro (8 bytes)
    push r12 ; 1o parametro (8 bytes)
    call gera_string_hexadecimal
    add rsp, 16 ; Libera os argumentos da pilha

    push buffer_hex ; 2o parametro (8 bytes)
    push qword [descr_saida] ; 1o parametro (8 bytes)
    call grava_string_arquivo
    add rsp, 16 ; Libera os argumentos da pilha

    ; Vai para o próximo caractere do arquivo
    jmp .proximo_caractere

fim_programa:
    ; 8. Fechar os arquivos e encerrar com sys_exit
    push qword [descr_entrada] ; 1o parametro (8 bytes)
    call fecha_arquivo 
    add rsp, 8 ; Retira parametro da pilha
    cmp rax, -1 ; Verifica se houve erros
    je erro
 
    push qword [descr_saida] ; 1o parametro (8 bytes)
    call fecha_arquivo 
    add rsp, 8 ; Retira parametro da pilha
    cmp rax, -1 ; Verifica se houve erros
    je erro

    mov rax, 60 ; sys_exit
    xor rdi, rdi ; código 0
    syscall

erro_saida:
    push qword [descr_entrada]
    call fecha_arquivo
    add rsp, 8

; Saída de erro genérica com código 1
erro:
    mov rax, 60
    mov rdi, 1 ; código 1 erro genérica
    syscall

; ---------------------------------------------------------------
; escreve_string(char* buffer)
; Escreve na saída padrão a string terminada em NUL (sys_write).
; [rbp+16] = buffer
; ---------------------------------------------------------------
escreve_string:
    push rbp
    mov rbp, rsp
    mov rsi, [rbp + 16] ; RSI = endereço da string  
    mov rdi, rsi ; Auxiliar para contar os caracteres
    xor rdx, rdx ; RDX = tamanho
.conta: ; Contagem de caracteres até NUL
    mov al, byte [rdi + rdx]
    cmp al, 0
    je .escreve
    inc rdx
    jmp .conta
.escreve:
    cmp rdx, 0 ; string está vazia (tamanho 0)
    je .fim

    mov rax, 1 ; sys_write
    mov rdi, 1 ; stdout
    syscall
.fim:
    mov rsp, rbp
    pop rbp
    ret

; ---------------------------------------------------------------
; le_string(char* buffer, int tam_max)
; Lê da entrada padrão até LF ou até tam_max-1 caracteres.
; Guarda a string terminada em NUL; RAX = quantidade de caracteres lidos
; (o ENTER não conta nem é armazenado).
; [rbp+16] = buffer 
; [rbp+24] = tam_max
; ---------------------------------------------------------------
le_string:
    push rbp
    mov rbp, rsp
    ; Salvando valores antigos
    push rbx 
    push r12
    push r13

    mov r12, [rbp + 16] ; R12 = buffer
    mov r13, [rbp + 24] ; R13 = tam_max

    xor rbx, rbx ; RBX = contador de caracteres lidos
.leitura:
    mov rax, r13
    dec rax ; Reserva posição para NUL
    cmp rbx, rax ; Tamanho maior que o limite do buffer
    jge .fim ; Buffer cheio

    ; Leitura
    mov rax, 0  
    xor rdi, rdi ; stdin 0 
    lea rsi, [r12+rbx] ; lê na próxima posição do buffer
    mov rdx, 1 ; 1 byte lido
    syscall 

    cmp rax, 0 ; Fim de arquivo (0) ou erro (negativo)
    jle .fim

    mov al, byte [r12 + rbx]
    cmp al, 0x0A ; Enter
    je .fim ; termina sem contar o LF

    inc rbx
    jmp .leitura
    
.fim:
    mov byte [r12+rbx], 0 ; NUL no final
    mov rax, rbx ; Retorno da quantidade de caracteres

    ; Restaurar os registradores
    pop r13
    pop r12
    pop rbx
    mov rsp, rbp
    pop rbp
    ret 

; ---------------------------------------------------------------
; abre_arquivo(char* nome_arquivo, int modo_abertura)
; Abre com sys_open (permissões 0666)
; Modos permitidos: 0 (leitura) e 577 (escrita, criação e truncamento)
; Retorna RAX = descritor ou -1 em caso de erro
; [rbp+16] = nome_arquivo (1º param) 
; [rbp+24] = modo_abertura (2º param)
; ---------------------------------------------------------------
abre_arquivo:
    push rbp
    mov rbp, rsp
    push r12
    push r13

    mov r13, [rbp + 16] ; nome do arquivo 
    mov r12, [rbp + 24] ; modo de abertura

    cmp r12, 0 ; abre com o modo leitura
    je .abrir
    cmp r12, 577 ; abre como modo escrita, criação e truncamento
    je .abrir 
    jmp .fim_erro ; vai para o fim erro já que modo de abertura não está de acordo com o esperado

.abrir:
    mov rax, 2 ; open
    mov rdi, r13 ; nome do arquivo
    mov rsi, r12 ; flags 
    mov rdx, 438 ; permissões
    syscall
    test rax, rax
    js .fim_erro ; se for negativo, houve erro
    jmp .fim

.fim_erro:
    mov rax, -1

.fim:
    pop r13
    pop r12
    mov rsp, rbp
    pop rbp
    ret

; ---------------------------------------------------------------
; fecha_arquivo(int descritor_arquivo)
; Fecha arquivo com sys_close. 
; Retorna RAX = 0 ou -1 se houve erro
; [rbp+16] = descritor arquivo
; ---------------------------------------------------------------
fecha_arquivo:
    push rbp
    mov rbp, rsp
    mov rdi, [rbp+16] ; Descritor do arquivo

    mov rax, 3 ; sys_close
    syscall
    test rax, rax
    js .erro ; Verifica se houve erro 
    xor rax, rax ; Retorna 0 no sucesso 
    jmp .fim 

.erro:
    mov rax, -1
.fim:
    pop rbp
    ret

; ---------------------------------------------------------------
; le_byte_arquivo(int descritor_arquivo, char* byte_arq)
; Lê 1 byte do arquivo com sys_read
; Retorna: RAX = 1 (leu), 0 (EOF) ou  valor negativo (erro).
; [rbp+16] = descritor_arquivo 
; [rbp+24] = endereço de byte_arq
; ---------------------------------------------------------------
le_byte_arquivo:
    push rbp
    mov rbp, rsp

    mov rdi, [rbp + 16] ; descritor_arquivo
    mov rsi, [rbp + 24] ; endereço de byte_arq
    mov edx, 1 ; ler exatamente um byte
    mov eax, 0 ; sys_read = 0
    syscall

    pop rbp
    ret ; o chamador remove os parâmetros da pilha

; ---------------------------------------------------------------
; grava_string_arquivo(int descritor_arquivo, char* buffer)
; Grava a string (com LF) sem o NUL.
; [rbp+16] = descritor_arquivo 
; [rbp+24] = endereço do buffer
; ---------------------------------------------------------------
grava_string_arquivo:
    push rbp ;
    mov rbp, rsp;
    mov rdi, [rbp + 16] ; descritor_arquivo
    mov rsi, [rbp + 24] ; endereço do buffer
    xor rdx, rdx ; RDX = tamanho (conta até o NULL)
.verifica:
    cmp byte [rsi + rdx], 0 ; Verifica se estamos no NUL,
    ; rsi é o endereço inicial do buffer, ele vai verificando um por um com rdx até chegar em nul.
    je .escreve ; Se sim, pula para .escreve
    add rdx, 1 ; Aumenta contagem, pois não é NUL
    jmp .verifica ; Vai voltar para verifica, que aumenta a contagem.
.escreve:
    mov rax, 1; sys_ write
    syscall

    pop rbp ; rbp toma de volta seu valor
    ret

; ---------------------------------------------------------------------
; gera_string_hexadecimal(int valor, char* buffer)
; Converte valor para hexadecimal com prefixo "0x", seguido de LF e NUL.
; [rbp+16] = valor 
; [rbp+24] = buffer
; ---------------------------------------------------------------------
gera_string_hexadecimal:
    push rbp
    mov rbp, rsp
    push rbx ; Preserva RBX 

    mov rax, [rbp+16] ; Recupera o valor (dividendo)
    mov rcx, [rbp+24] ; Recupera o buffer 
    xor r8, r8 ; R8 = quantidade de digitos (contador de divisoes)
    xor r9, r9 ; R9 = indice do buffer

.loop_divisao:
    ; 1. Divide o valor em RAX por 16 repetidamente e extrai os restos
    xor rdx, rdx ; Parte alta do dividendo fica zero (conterá o resto depois)
    mov rbx, 16 ; Guarda o divisor 

    div rbx ; Divide o valor em RAX por 16 (quociente em RAX e resto em RDX)

    push rdx ; Guarda o resto na pilha
    inc r8 ; Incrementa quantidade de divisoes

    cmp rax, 0 ; Verifica se terminou a divisão
    jnz .loop_divisao

    ; 2. Coloca 0x no buffer
    mov byte [rcx+r9], '0'
    inc r9 
    mov byte [rcx+r9], 'x'
    inc r9 

.loop_escrita:
    ; 3. Tira da pilha o valor e converte para dígitos
    cmp r8, 0 ; Verifica se terminou de verificar divisoes
    je .fim_escrita

    pop rdx ; Tira o resto (0 a 15) da pilha
    cmp dl, 9 ; Verifica se número é menor ou igual a 9
    jbe .opcao_numero
    jmp .opcao_digito 

.escreve_buffer:
    ; Grava os caracteres ASCII do digito
    mov byte [rcx+r9], dl
    inc r9
    dec r8 
    jmp .loop_escrita 

.opcao_numero:
    add dl, 48 ; Converte para 0 a 9
    jmp .escreve_buffer

.opcao_digito: 
    add dl, 55 ; Converte para A a F
    jmp .escreve_buffer 

.fim_escrita:
    ; Escreve LF e NUL no buffer
    mov byte [rcx+r9], 10 ; Adiciona LF
    inc r9
    mov byte [rcx+r9], 0 ; Adiciona NUL 

    pop rbx
    mov rsp, rbp
    pop rbp 
    ret