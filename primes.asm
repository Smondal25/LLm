; primes.asm
; Computes and prints the first 10 prime numbers.
; x86-64 NASM syntax, Linux syscalls only (no libc).
;
; Build:
;   nasm -f elf64 primes.asm -o primes.o
;   ld primes.o -o primes
; Run:
;   ./primes

%define COUNT_TARGET 10        ; how many primes to find
%define BUF_SIZE 32            ; scratch buffer for decimal conversion

section .bss
    numbuf  resb BUF_SIZE      ; holds ASCII digits of the current number (built backwards)

section .data
    newline db 10

section .text
    global _start

_start:
    xor     r12, r12            ; r12 = count of primes found so far
    mov     r13, 2               ; r13 = candidate number to test, start at 2

.find_next_prime:
    mov     rax, r13
    call    is_prime             ; rax = 1 if r13 is prime, else 0
    test    rax, rax
    jz      .next_candidate

    ; r13 is prime -> print it followed by a newline
    mov     rdi, r13
    call    print_number

    mov     rax, 1               ; sys_write
    mov     rdi, 1               ; fd = stdout
    lea     rsi, [newline]
    mov     rdx, 1
    syscall

    inc     r12
    cmp     r12, COUNT_TARGET
    jge     .done

.next_candidate:
    inc     r13
    jmp     .find_next_prime

.done:
    mov     rax, 60              ; sys_exit
    xor     rdi, rdi
    syscall

; ---------------------------------------------------------
; is_prime: test whether rax is a prime number
; in:  rax = n
; out: rax = 1 if prime, 0 otherwise
; ---------------------------------------------------------
is_prime:
    mov     rbx, rax             ; rbx = n
    cmp     rbx, 2
    jl      .not_prime
    je      .is_prime_ret
    mov     rax, rbx
    and     rax, 1
    test    rax, rax
    jz      .not_prime           ; even numbers > 2 are not prime

    mov     rcx, 3               ; rcx = trial divisor, start at 3 (odd numbers only)
.divide_loop:
    mov     rax, rcx
    mul     rcx                  ; rax = rcx * rcx
    cmp     rax, rbx
    jg      .is_prime_ret        ; divisor^2 > n -> no divisors found, n is prime

    mov     rax, rbx
    xor     rdx, rdx
    div     rcx                  ; rdx = rbx mod rcx
    test    rdx, rdx
    jz      .not_prime

    add     rcx, 2               ; skip even divisors
    jmp     .divide_loop

.is_prime_ret:
    mov     rax, 1
    ret

.not_prime:
    xor     rax, rax
    ret

; ---------------------------------------------------------
; print_number: writes the decimal representation of rdi to stdout
; in: rdi = unsigned number to print
; ---------------------------------------------------------
print_number:
    mov     rax, rdi
    lea     rdi, [numbuf + BUF_SIZE - 1]  ; write digits from the end of the buffer
    mov     rcx, 10

    ; special case: 0
    test    rax, rax
    jnz     .convert_loop
    mov     byte [rdi], '0'
    dec     rdi
    jmp     .convert_done

.convert_loop:
    test    rax, rax
    jz      .convert_done
    xor     rdx, rdx
    div     rcx                  ; rax = rax / 10, rdx = rax % 10
    add     dl, '0'
    mov     [rdi], dl
    dec     rdi
    jmp     .convert_loop

.convert_done:
    inc     rdi                  ; rdi now points at the first digit written
    lea     rsi, [numbuf + BUF_SIZE]
    sub     rsi, rdi             ; rsi = number of digit characters

    mov     rax, 1               ; sys_write
    mov     rdx, rsi
    mov     rsi, rdi
    mov     rdi, 1               ; fd = stdout
    syscall
    ret
