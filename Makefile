# Build the PODEM driver.
#
# Git history has no Makefile. The previous README still documented
# `make`, `./project`, and `make clean`, and src/main.c prints the same
# run command, so this file restores that interface.

CC      ?= gcc
CFLAGS  ?= -std=gnu11 -Wall -O2
LDFLAGS ?=

SRC := src/main.c src/input.c src/user.c
OBJ := $(SRC:src/%.c=build/%.o)

.PHONY: all check clean

all: project data/out

project: $(OBJ)
	$(CC) $(CFLAGS) -o $@ $(OBJ) $(LDFLAGS)

build/%.o: src/%.c src/input.h
	mkdir -p build
	$(CC) $(CFLAGS) -c -o $@ $<

# ./project writes bare filenames under data/out/, which git does not track.
data/out:
	mkdir -p data/out

# Run the smallest netlist in the tree and require a non-empty report.
check: all
	./project c17.isc c17.podem
	test -s data/out/c17.podem

clean:
	rm -rf build project
	rm -f data/out/*.podem data/out/*.pattern data/out/*.res
