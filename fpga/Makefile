CC ?= cc
CFLAGS ?= -std=c11 -Wall -Wextra -Werror -pedantic -O2
CPPFLAGS += -Iinclude

.PHONY: test clean

test: build/test_kernel build/test_memory_trap
	./build/test_kernel
	./build/test_memory_trap

build/test_kernel: kernel/kernel.c tests/test_kernel.c include/astra/kernel.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/kernel.c tests/test_kernel.c -o $@

build/test_memory_trap: kernel/memory.c kernel/trap.c tests/test_memory_trap.c include/astra/memory.h include/astra/trap.h
	mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) kernel/memory.c kernel/trap.c tests/test_memory_trap.c -o $@

clean:
	rm -rf build
