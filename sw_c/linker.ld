OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY {
    ROM (rx) : ORIGIN = 0, LENGTH = 16K
    RAM (rw) : ORIGIN = 0x10000, LENGTH = 16K
}
SECTIONS {
    .text : {
        KEEP(*(.start))
        *(.text .text.*)
        . = ALIGN(4);
        KEEP(*(.ram_init))
    } > ROM
    /* Reserve 0x10280..0x1028b for the original load/store tests. */
    .data 0x10300 : {
        __ram_base = .;
        *(.rodata .rodata.* .srodata .srodata.*)
        *(.data .data.* .sdata .sdata.*)
        . = ALIGN(4);
    } > RAM
    .bss (NOLOAD) : {
        __bss_begin = .;
        *(.bss .bss.* .sbss .sbss.* COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > RAM
    __stack_top = ORIGIN(RAM) + LENGTH(RAM);
    ASSERT(__stack_top - __bss_end >= 2048, "Less than 2 KiB left for stack")
    /DISCARD/ : { *(.eh_frame*) *(.comment) }
}
