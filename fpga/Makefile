CC ?= cc
CFLAGS ?= -std=c11 -Wall -Wextra -Werror -pedantic -O2
CPPFLAGS += -Iinclude
RISCV_CC ?= riscv64-unknown-elf-gcc
RISCV_FLAGS = -march=rv32im_zicsr_zifencei -mabi=ilp32 -Os -ffreestanding -fno-builtin -ffunction-sections -fdata-sections -Wall -Wextra -Werror -Iinclude

.PHONY: test clean firmware

test: build/test_kernel build/test_memory_trap build/test_shell build/test_uart build/test_fpioa build/test_io build/test_heartbeat
	./build/test_kernel
	./build/test_memory_trap
	./build/test_shell
	./build/test_uart
	./build/test_fpioa
	./build/test_io
	./build/test_heartbeat

firmware: build/astra.elf build/astra-iram.hex

build/test_kernel: kernel/kernel.c tests/test_kernel.c include/astra/kernel.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/kernel.c tests/test_kernel.c -o $@

build/test_memory_trap: kernel/memory.c kernel/trap.c tests/test_memory_trap.c include/astra/memory.h include/astra/trap.h include/astra/platform/sparrowrv_map.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/memory.c kernel/trap.c tests/test_memory_trap.c -o $@

build/test_shell: kernel/shell.c kernel/kernel.c kernel/memory.c tests/test_shell.c include/astra/shell.h include/astra/kernel.h include/astra/memory.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/shell.c kernel/kernel.c kernel/memory.c tests/test_shell.c -o $@

build/test_uart: platform/sparrowrv/uart.c tests/test_uart.c include/astra/platform/uart.h include/astra/platform/sparrowrv_map.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) platform/sparrowrv/uart.c tests/test_uart.c -o $@

build/test_io: platform/sparrowrv/io.c platform/sparrowrv/fpioa.c tests/test_io.c include/astra/platform/io.h include/astra/platform/fpioa.h include/astra/platform/sparrowrv_map.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) platform/sparrowrv/io.c platform/sparrowrv/fpioa.c tests/test_io.c -o $@

build/astra.elf: arch/riscv/start.s arch/riscv/trap_entry.S linker/sparrowrv.ld kernel/kernel.c kernel/memory.c kernel/trap.c kernel/shell.c kernel/heartbeat.c platform/sparrowrv/uart.c platform/sparrowrv/fpioa.c platform/sparrowrv/io.c platform/sparrowrv/sdram.c platform/sparrowrv/boot.c
	mkdir -p build
	$(RISCV_CC) $(RISCV_FLAGS) -nostdlib -Wl,-T,linker/sparrowrv.ld -Wl,--gc-sections -Wl,-Map,build/astra.map \
		arch/riscv/start.s arch/riscv/trap_entry.S \
		kernel/kernel.c kernel/memory.c kernel/trap.c kernel/shell.c kernel/heartbeat.c \
		platform/sparrowrv/uart.c platform/sparrowrv/fpioa.c platform/sparrowrv/io.c platform/sparrowrv/sdram.c platform/sparrowrv/boot.c \
		-lgcc -o $@

build/astra-iram.hex: build/astra.elf tools/elf_to_iram_hex.py
	python3 tools/elf_to_iram_hex.py build/astra.elf --output $@

clean:
	rm -rf build

build/test_fpioa: platform/sparrowrv/fpioa.c tests/test_fpioa.c include/astra/platform/fpioa.h include/astra/platform/sparrowrv_map.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) platform/sparrowrv/fpioa.c tests/test_fpioa.c -o $@

build/test_heartbeat: kernel/heartbeat.c tests/test_heartbeat.c include/astra/heartbeat.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/heartbeat.c tests/test_heartbeat.c -o $@
