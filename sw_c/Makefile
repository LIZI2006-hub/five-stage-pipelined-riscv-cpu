# GNU Make, GNU coreutils and a bare-metal RISC-V GCC with RV32I/ILP32.
SHELL := /bin/bash
.SHELLFLAGS := -eo pipefail -c
.DEFAULT_GOAL := all
.DELETE_ON_ERROR:
export PATH := $(CURDIR)/.tools/usr/bin:$(PATH)
CROSS_COMPILE ?= riscv64-unknown-elf-
CC := $(CROSS_COMPILE)gcc
OBJCOPY := $(CROSS_COMPILE)objcopy
FLAGS := -march=rv32i -mabi=ilp32 -mstrict-align -msmall-data-limit=0 -mno-relax \
         -Os -ffreestanding -fno-builtin -fno-pic -ffunction-sections -fdata-sections \
         -Wall -Wextra -Werror -Ibuild
ifneq ($(wildcard .tools/usr/lib/riscv64-unknown-elf/bin/as),)
ifeq ($(CROSS_COMPILE),riscv64-unknown-elf-)
FLAGS += -B$(CURDIR)/.tools/usr/lib/riscv64-unknown-elf/bin/
endif
endif
SOURCES := start.S main.c commands.c algorithms.c uart.c led.c sevenseg.c performance.c selftest.c selftest.S
OBJECTS := $(addprefix build/,$(addsuffix .o,$(SOURCES)))
LINK = $(CC) $(FLAGS) -nostdlib -T linker.ld -Wl,--gc-sections $(OBJECTS)
.PHONY: all
all: firmware_c.mem build/firmware_c.lst build/uart_pc.hex
	@$(CROSS_COMPILE)size build/firmware_c.elf

build:
	@mkdir -p $@
build/%.o: % Makefile | build
	@$(CC) $(FLAGS) -MMD -MP -c $< -o $@
-include $(OBJECTS:.o=.d)
build/selftest.c.o: build/listing.h
build/listing.h: selftest.S listing.awk | build
	@awk -f listing.awk $< > $@
build/first.elf: $(OBJECTS) linker.ld
	@$(LINK) -Wl,--defsym=init_ram=0 -lgcc -o $@
build/init.S: build/first.elf init.awk
	@$(OBJCOPY) -O binary -j .data $< build/first.data
	@od -An -v -w4 --endian=little -td4 build/first.data | awk -f init.awk > $@
build/firmware_c.elf: build/init.S
	@$(LINK) -Wl,-Map,build/firmware_c.map $< -lgcc -o $@
	@$(OBJCOPY) -O binary -j .data $@ build/final.data
	@cmp build/first.data build/final.data
build/firmware_c.lst: build/firmware_c.elf
	@$(CROSS_COMPILE)objdump -d -M no-aliases $< > $@
build/uart_pc.hex: build/firmware_c.elf
	@$(CROSS_COMPILE)nm $< | awk '$$3=="uart_get" {print $$1; found=1} END {exit !found}' > $@
firmware_c.mem: build/firmware_c.elf
	@$(OBJCOPY) -O binary -j .text $< build/firmware_c.bin
	@od -An -v -w4 --endian=little -tx4 build/firmware_c.bin | \
	 awk '{print $$1} END {if (!NR || NR>4096) exit 1; for(i=NR;i<4096;i++) print "00000000"}' > build/rom.tmp
	@mv build/rom.tmp $@
	@wc -c build/firmware_c.bin
