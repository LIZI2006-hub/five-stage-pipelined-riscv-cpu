# a0 points to the actual values. a1 is the measurement tag (-1 resumes).
# Preserve every callee-saved register used by the original test segments.
    .text
    .macro begin name
    .globl test_\name
test_\name:
    addi sp,sp,-32
    sw x8,0(sp)
    sw x19,4(sp)
    sw x20,8(sp)
    sw x21,12(sp)
    sw x22,16(sp)
    sw x23,20(sp)
    li x8,0x10000
    li x5,0x40000000
    mv x30,a1
    sw x30,32(x5)
    .endm

    .macro finish
    lw x8,0(sp)
    lw x19,4(sp)
    lw x20,8(sp)
    lw x21,12(sp)
    lw x22,16(sp)
    lw x23,20(sp)
    addi sp,sp,32
    ret
    .endm

    .globl link

    begin alu
measureALU:
    addi x11,x0,-16
    addi x12,x0,2
    sra x13,x11,x12
    srai x14,x11,3
    srl x15,x11,x12
    srli x16,x11,28
    slt x17,x11,x12
    sltu x19,x11,x12
    slti x20,x11,-1
    sltiu x21,x11,1
    ori x22,x12,9
    xor x23,x22,x12
stopALU:
    sw zero,32(x5)
    sw x13,0(a0)
    sw x14,4(a0)
    sw x15,8(a0)
    sw x16,12(a0)
    sw x17,16(a0)
    sw x19,20(a0)
    sw x20,24(a0)
    sw x21,28(a0)
    sw x22,32(a0)
    sw x23,36(a0)
    finish

    begin mem
measureMEM:
    addi x11,x8,640
    sw x0,0(x11)
    addi x12,x0,-128
    sb x12,1(x11)
    lui x12,1048568
    addi x12,x12,255
    sh x12,2(x11)
    fence
    lb x13,1(x11)
    lbu x14,1(x11)
    lh x15,2(x11)
    lhu x16,2(x11)
    lw x17,0(x11)
stopMEM:
    sw zero,32(x5)
    sw x11,0(a0)
    sw x13,4(a0)
    sw x14,8(a0)
    sw x15,12(a0)
    sw x16,16(a0)
    sw x17,20(a0)
    finish

    begin branch
measureBRANCH:
    addi x11,x0,-1
    addi x12,x0,1
    addi x13,x0,0
    blt x11,x12,signed
    addi x13,x0,1
    addi x13,x0,2
signed:
    addi x15,x0,0
    bge x11,x12,wrong
    bltu x11,x12,wrong
    bgeu x11,x12,jump
wrong:
    addi x15,x0,1
jump:
    auipc x16,0
    jal x14,link
    addi x15,x0,2
link:
    addi x16,x16,8
stopBRANCH:
    sw zero,32(x5)
    sw x13,0(a0)
    sw x15,4(a0)
    sw x16,8(a0)
    sw x14,12(a0)
    finish

    begin forward
measureFORWARD:
    addi x11,x0,1
    addi x11,x11,4
    addi x11,x11,7
    add x12,x11,x11
    add x13,x12,x11
stopFORWARD:
    sw zero,32(x5)
    sw x11,0(a0)
    sw x12,4(a0)
    sw x13,8(a0)
    finish

    begin hazard
measureHAZARD:
    addi x11,x8,644
    addi x12,x0,21
    sw x12,0(x11)
    lw x13,0(x11)
    add x14,x13,x13
    lw x13,0(x11)
    sw x13,4(x11)
    lw x15,4(x11)
    bne x15,x12,badLoad
    addi x16,x0,1
    jal x0,endLoad
badLoad:
    addi x16,x0,0
endLoad:
stopHAZARD:
    sw zero,32(x5)
    sw x14,0(a0)
    sw x15,4(a0)
    sw x16,8(a0)
    finish
