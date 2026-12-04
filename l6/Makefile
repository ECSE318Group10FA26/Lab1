# make run C=S27 M=table (or M=scan), make time C=S385
# build/lab6 <intermediate file> <vector file> <scan|table>

C   ?= S27
M   ?= table
LEV := ../l5/out/$(C).lev
VEC := ../common/circuits/$(C).vec
BIN := build/lab6

SHELL := bash
CFLAGS   ?= -std=gnu17 -O2 -g
CXXFLAGS ?= -std=c++17 -O2 -g

CSRC   := $(wildcard src/*.c)
CXXSRC := $(wildcard src/*.cpp)
OBJS   := $(strip $(CSRC:src/%.c=build/%.o) $(CXXSRC:src/%.cpp=build/%.o))
LINK   := $(if $(CXXSRC),$(CXX),$(CC))

.PHONY: all lev run time clean
all: $(BIN)

ifeq ($(OBJS),)
$(BIN):
	@echo "no sources in l6/src yet"; exit 1
else
$(BIN): $(OBJS) | build
	$(LINK) -o $@ $^ $(LDLIBS)
endif

build/%.o: src/%.c | build
	$(CC) $(CFLAGS) -Isrc -c -o $@ $<

build/%.o: src/%.cpp | build
	$(CXX) $(CXXFLAGS) -Isrc -c -o $@ $<

build out:
	mkdir -p $@

lev:
	$(MAKE) -C ../l5 lev C=$(C)

run: lev $(BIN) | out
	$(BIN) $(LEV) $(VEC) $(M) | tee out/$(C).$(M).out

time: lev $(BIN) | out
	@for m in scan table; do \
		echo "== $(C) $$m"; \
		time $(BIN) $(LEV) $(VEC) $$m > out/$(C).$$m.out; \
	done

clean:
	rm -rf build out
