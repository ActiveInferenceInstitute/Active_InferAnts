; Active Inference Implementation in x86-64 Assembly (NASM, Linux, C library)
;
; Perception minimizes variational free energy and planning minimizes expected
; free energy, as defined in ../FREE_ENERGY.md.

default rel
extern printf
global main

NUM_STATES       equ 4
NUM_OBSERVATIONS equ 3
NUM_ACTIONS      equ 2
NUM_CYCLES       equ 5

section .rodata
    ; P(o|s), one row of four states per observation
    a_matrix: dq 0.8, 0.1, 0.1, 0.3
              dq 0.1, 0.8, 0.1, 0.4
              dq 0.1, 0.1, 0.8, 0.3
    ; Per action: probability of staying, and of moving to the next state
    b_matrix: dq 0.9, 0.1
              dq 0.1, 0.9
    ; Log preferences over observations, and ln(e^0 + e^0.5 + e^0) to normalize them
    c_vector: dq 0.0, 0.5, 0.0
    c_log_norm: dq 1.2943767694176431
    observations: dq 1, 2, 3, 1, 2

    title: db "Assembly Active Inference Demo", 10, 0
    line:  db "Cycle %ld: Observation=%ld, VFE=%.4f, EFE=[%.4f, %.4f], Action=%ld, "
           db "Beliefs=[%.4f, ", 0
    tail:  db "%.4f, %.4f, %.4f]", 10, 0

section .data
    prior: dq 0.25, 0.25, 0.25, 0.25

section .bss
    beliefs:   resq NUM_STATES
    predicted: resq NUM_STATES
    efe:       resq NUM_ACTIONS
    vfe:       resq 1
    scratch:   resq 1

section .text

; xmm0 = ln(xmm0), using the x87 instruction for y * log2(x)
ln:
    movsd [scratch], xmm0
    fldln2
    fld qword [scratch]
    fyl2x
    fstp qword [scratch]
    movsd xmm0, [scratch]
    ret

; rdi = observation (1-based). Exact posterior q(s) proportional to P(o|s) p(s)
update_beliefs:
    call likelihood_row
    lea rdx, [prior]
    lea r8, [beliefs]
    xorpd xmm2, xmm2                ; total
    xor ecx, ecx
.joint:
    movsd xmm0, [rsi + rcx*8]
    mulsd xmm0, [rdx + rcx*8]
    movsd [r8 + rcx*8], xmm0
    addsd xmm2, xmm0
    inc ecx
    cmp ecx, NUM_STATES
    jl .joint
    xor ecx, ecx
.normalize:
    movsd xmm0, [r8 + rcx*8]
    divsd xmm0, xmm2
    movsd [r8 + rcx*8], xmm0
    inc ecx
    cmp ecx, NUM_STATES
    jl .normalize
    ret

; rdi = observation (1-based); returns rsi = address of its row of a_matrix
likelihood_row:
    lea rax, [rdi - 1]
    shl rax, 5                      ; 4 states of 8 bytes
    lea rsi, [a_matrix]
    add rsi, rax
    ret

; rdi = observation. Perception: F = E_q[ln q(s) - ln p(s) - ln P(o|s)]
; All beliefs are positive here, because the whole model is.
variational_free_energy:
    call likelihood_row
    lea rdx, [prior]
    lea r8, [beliefs]
    xorpd xmm3, xmm3                ; F
    xor ecx, ecx
.state:
    movsd xmm0, [r8 + rcx*8]
    call ln
    movapd xmm4, xmm0
    movsd xmm0, [rdx + rcx*8]
    call ln
    subsd xmm4, xmm0
    movsd xmm0, [rsi + rcx*8]
    call ln
    subsd xmm4, xmm0
    mulsd xmm4, [r8 + rcx*8]
    addsd xmm3, xmm4
    inc ecx
    cmp ecx, NUM_STATES
    jl .state
    movsd [vfe], xmm3
    ret

; rdi = action (0-based). predicted = q(s'|a)
predict_beliefs:
    mov rax, rdi
    shl rax, 4                      ; 2 probabilities of 8 bytes
    lea rsi, [b_matrix]
    add rsi, rax
    lea r8, [beliefs]
    lea r9, [predicted]
    movsd xmm1, [r8 + (NUM_STATES - 1)*8]   ; the state before the first is the last
    xor ecx, ecx
.state:
    movsd xmm0, [r8 + rcx*8]
    movapd xmm2, xmm0
    mulsd xmm0, [rsi]
    mulsd xmm1, [rsi + 8]
    addsd xmm0, xmm1
    movsd [r9 + rcx*8], xmm0
    movapd xmm1, xmm2
    inc ecx
    cmp ecx, NUM_STATES
    jl .state
    ret

; rdi = action (0-based).
; Planning: G(a) = KL[q(o|a) || p(o)] + E_q(s'|a)[H[P(o|s')]]
expected_free_energy:
    call predict_beliefs
    lea rsi, [a_matrix]
    lea rdx, [c_vector]
    xorpd xmm3, xmm3                ; G
    xor r10d, r10d                  ; observation
.observation:
    xorpd xmm5, xmm5                ; q(o|a)
    xor ecx, ecx
.state:
    movsd xmm0, [rsi + rcx*8]
    call ln
    movsd xmm1, [rsi + rcx*8]
    mulsd xmm1, [r9 + rcx*8]        ; P(o|s') q(s'|a)
    addsd xmm5, xmm1
    mulsd xmm1, xmm0
    subsd xmm3, xmm1                ; ambiguity
    inc ecx
    cmp ecx, NUM_STATES
    jl .state
    movapd xmm0, xmm5
    call ln
    subsd xmm0, [rdx + r10*8]       ; ln q(o|a) - ln p(o)
    addsd xmm0, [c_log_norm]
    mulsd xmm0, xmm5
    addsd xmm3, xmm0                ; risk
    add rsi, NUM_STATES*8
    inc r10d
    cmp r10d, NUM_OBSERVATIONS
    jl .observation
    lea rax, [efe]
    movsd [rax + rdi*8], xmm3
    ret

main:
    push rbx                        ; cycle (0-based)
    push r12                        ; observation
    push r13                        ; chosen action (0-based)

    lea rdi, [title]
    xor eax, eax
    call printf wrt ..plt

    xor ebx, ebx
.cycle:
    lea rax, [observations]
    mov r12, [rax + rbx*8]
    mov rdi, r12
    call update_beliefs
    mov rdi, r12
    call variational_free_energy
    xor edi, edi
    call expected_free_energy
    mov edi, 1
    call expected_free_energy

    ; Choose the action with the least expected free energy.
    xor r13d, r13d
    movsd xmm0, [efe + 8]
    comisd xmm0, [efe]
    jae .chosen
    mov r13d, 1
.chosen:
    lea rdi, [line]
    lea rsi, [rbx + 1]
    mov rdx, r12
    lea rcx, [r13 + 1]
    movsd xmm0, [vfe]
    movsd xmm1, [efe]
    movsd xmm2, [efe + 8]
    movsd xmm3, [beliefs]
    mov eax, 4                      ; vector registers used by printf
    call printf wrt ..plt
    lea rdi, [tail]
    movsd xmm0, [beliefs + 8]
    movsd xmm1, [beliefs + 16]
    movsd xmm2, [beliefs + 24]
    mov eax, 3
    call printf wrt ..plt

    ; The predicted beliefs become the next prior.
    mov rdi, r13
    call predict_beliefs
    movupd xmm0, [predicted]
    movupd xmm1, [predicted + 16]
    movupd [prior], xmm0
    movupd [prior + 16], xmm1

    inc ebx
    cmp ebx, NUM_CYCLES
    jl .cycle

    xor eax, eax
    pop r13
    pop r12
    pop rbx
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
