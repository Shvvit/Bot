CC ?= cc
CFLAGS ?= -std=c11 -Wall -Wextra -Werror -pedantic -O2
CPPFLAGS += -Iinclude

.PHONY: test clean

test: build/test_kernel build/test_memory_trap build/test_shell build/test_uart
	./build/test_kernel
	./build/test_memory_trap
	./build/test_shell
	./build/test_uart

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

clean:
	rm -rf build
