.data
# ================= CONFIGURACAO =================
msg_cfg:        .asciiz "\n=== CONFIGURACAO DO SISTEMA ===\n"
msg_vmin:       .asciiz "Voltagem minima (mV): "
msg_vmax:       .asciiz "Voltagem maxima (mV): "
msg_tnorm:      .asciiz "Temperatura normal max (C): "
msg_tmed:       .asciiz "Temperatura media max (C): "

volt_min:       .word 0
volt_max:       .word 0
temp_norm:      .word 0
temp_med:       .word 0

# ================= HISTORICO =================
hist_volt:      .space 40
hist_temp:      .space 40
idx:            .word 0
total_leituras: .word 0

# ================= TENDENCIA =================
ult_volt: .word -1
ult_temp: .word -1

# ================= STRINGS =================
msg_wait:       .asciiz "\nAguardando sensor...\n"
msg_next:       .asciiz "\nAguardando nova leitura...\n"

msg_sep:        .asciiz "\n--------- METRICAS ---------\n"
msg_sep2:       .asciiz "\n---------- MEDIAS ----------\n"

lbl_v:          .asciiz "Voltagem    : "
lbl_t:          .asciiz "Temperatura : "
lbl_b:          .asciiz "Bateria     : "

lbl_mv:         .asciiz "Media Voltagem    : "
lbl_mt:         .asciiz "Media Temperatura : "

lbl_tv:    .asciiz "Tendencia Voltagem    : "
lbl_tt:    .asciiz "Tendencia Temperatura : "

str_sub:   .asciiz "SUBINDO"
str_cai:   .asciiz "CAINDO"
str_est:   .asciiz "ESTAVEL"

str_mv:         .asciiz " mV"
str_c:          .asciiz " C"
str_pct:        .asciiz " %"
str_lb:         .asciiz " ["
str_rb:         .asciiz "]"

str_ok:         .asciiz "OK"
str_baixa:      .asciiz "BAIXA"
str_alta:       .asciiz "ALTA"

str_norm:       .asciiz "NORMAL"
str_media:      .asciiz "MEDIA"
str_quente:     .asciiz "SUPER AQUECENDO"

newline:        .asciiz "\n"

.text
.globl main

# ================= MAIN =================
main:
    jal configurar_limites

loop:
    li $v0, 4
    la $a0, msg_wait
    syscall

    li $v0, 5
    syscall
    move $s0, $v0       # voltagem

    li $v0, 5
    syscall
    move $s1, $v0       # temperatura

    li $v0, 5
    syscall
    move $s2, $v0       # bateria %

    jal salvar_historico
    jal imprimir_status
    jal imprimir_medias

    li $v0, 4
    la $a0, msg_next
    syscall

    j loop

# ================= CONFIGURACAO =================
configurar_limites:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    li $v0, 4
    la $a0, msg_cfg
    syscall

    li $v0, 4
    la $a0, msg_vmin
    syscall
    li $v0, 5
    syscall
    sw $v0, volt_min

    li $v0, 4
    la $a0, msg_vmax
    syscall
    li $v0, 5
    syscall
    sw $v0, volt_max

    li $v0, 4
    la $a0, msg_tnorm
    syscall
    li $v0, 5
    syscall
    sw $v0, temp_norm

    li $v0, 4
    la $a0, msg_tmed
    syscall
    li $v0, 5
    syscall
    sw $v0, temp_med

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# ================= HISTORICO =================
salvar_historico:
    lw $t0, idx
    sll $t1, $t0, 2

    la $t2, hist_volt
    add $t2, $t2, $t1
    sw $s0, 0($t2)

    la $t2, hist_temp
    add $t2, $t2, $t1
    sw $s1, 0($t2)

    # idx circular
    addi $t0, $t0, 1
    li $t3, 10
    div $t0, $t3
    mfhi $t0
    sw $t0, idx

    # total_leituras++
    lw $t4, total_leituras
    addi $t4, $t4, 1
    sw $t4, total_leituras

    jr $ra


# ================= STATUS =================
imprimir_status:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    li $v0, 4
    la $a0, msg_sep
    syscall

    # Voltagem
    li $v0, 4
    la $a0, lbl_v
    syscall
    li $v0, 1
    move $a0, $s0
    syscall
    li $v0, 4
    la $a0, str_mv
    syscall
    li $v0, 4
    la $a0, str_lb
    syscall
    jal classificar_voltagem
    li $v0, 4
    la $a0, str_rb
    syscall

    # Temperatura
    li $v0, 4
    la $a0, newline
    syscall
    li $v0, 4
    la $a0, lbl_t
    syscall
    li $v0, 1
    move $a0, $s1
    syscall
    li $v0, 4
    la $a0, str_c
    syscall
    li $v0, 4
    la $a0, str_lb
    syscall
    jal classificar_temp
    li $v0, 4
    la $a0, str_rb
    syscall

    # Bateria
    li $v0, 4
    la $a0, newline
    syscall
    li $v0, 4
    la $a0, lbl_b
    syscall
    li $v0, 1
    move $a0, $s2
    syscall
    li $v0, 4
    la $a0, str_pct
    syscall
    li $v0, 4
    la $a0, str_lb
    syscall
    jal classificar_bateria
    li $v0, 4
    la $a0, str_rb
    syscall

    # Tendencia Voltagem
    li $v0, 4
    la $a0, newline
    syscall
    li $v0, 4
    la $a0, lbl_tv
    syscall
    jal tendencia_voltagem

    # Tendencia Temperatura
    li $v0, 4
    la $a0, newline
    syscall
    li $v0, 4
    la $a0, lbl_tt
    syscall
    jal tendencia_temp

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# ================= CLASSIFICACOES =================
classificar_voltagem:
    lw $t0, volt_min
    lw $t1, volt_max
    blt $s0, $t0, v_low
    bgt $s0, $t1, v_high
    la $a0, str_ok
    j v_p
v_low:
    la $a0, str_baixa
    j v_p
v_high:
    la $a0, str_alta
v_p:
    li $v0, 4
    syscall
    jr $ra

classificar_temp:
    lw $t0, temp_norm
    lw $t1, temp_med
    ble $s1, $t0, t_n
    ble $s1, $t1, t_m
    la $a0, str_quente
    j t_p
t_n:
    la $a0, str_norm
    j t_p
t_m:
    la $a0, str_media
t_p:
    li $v0, 4
    syscall
    jr $ra

classificar_bateria:
    blt $s2, 20, b_l
    la $a0, str_ok
    j b_p
b_l:
    la $a0, str_baixa
b_p:
    li $v0, 4
    syscall
    jr $ra

# ================= TENDENCIAS =================

tendencia_voltagem:
    lw $t0, ult_volt
    bltz $t0, tv_estavel   # primeira leitura

    sub $t1, $s0, $t0      # delta
    li $t2, 10

    bgt $t1, $t2, tv_sub
    sub $t2, $zero, $t2
    blt $t1, $t2, tv_cai

tv_estavel:
    la $a0, str_est
    j tv_print
tv_sub:
    la $a0, str_sub
    j tv_print
tv_cai:
    la $a0, str_cai

tv_print:
    li $v0, 4
    syscall
    sw $s0, ult_volt
    jr $ra

tendencia_temp:
    lw $t0, ult_temp
    bltz $t0, tt_estavel   # primeira leitura

    sub $t1, $s1, $t0      # delta
    li $t2, 1

    bgt $t1, $t2, tt_sub
    sub $t2, $zero, $t2
    blt $t1, $t2, tt_cai

tt_estavel:
    la $a0, str_est
    j tt_print
tt_sub:
    la $a0, str_sub
    j tt_print
tt_cai:
    la $a0, str_cai

tt_print:
    li $v0, 4
    syscall
    sw $s1, ult_temp
    jr $ra

# ================= MEDIAS =================
imprimir_medias:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    li $v0, 4
    la $a0, msg_sep2
    syscall

    li $t0, 0
    li $t1, 0
    li $t2, 0

    la $t3, hist_volt
    la $t4, hist_temp

m_loop:
    li $t5, 10
    beq $t0, $t5, m_fim
    lw $t6, 0($t3)
    lw $t7, 0($t4)
    add $t1, $t1, $t6
    add $t2, $t2, $t7
    addi $t3, $t3, 4
    addi $t4, $t4, 4
    addi $t0, $t0, 1
    j m_loop

m_fim:
    # calcula divisor = min(total_leituras, 10)
    lw $t5, total_leituras
    li $t6, 10
    ble $t5, $t6, usa_total
    move $t5, $t6

usa_total:
    # Media Voltagem
    li $v0, 4
    la $a0, lbl_mv
    syscall

    div $t1, $t5
    mflo $a0
    li $v0, 1
    syscall

    li $v0, 4
    la $a0, str_mv
    syscall

    li $v0, 4
    la $a0, newline
    syscall

    # Media Temperatura
    li $v0, 4
    la $a0, lbl_mt
    syscall

    div $t2, $t5
    mflo $a0
    li $v0, 1
    syscall

    li $v0, 4
    la $a0, str_c
    syscall

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

