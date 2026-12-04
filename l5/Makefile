# make run C=S27, make lev C=S27
# build/lab5 <netlist.v> [intermediate file]

C   ?= S27
NETLIST := ../common/circuits/$(C).v
LEV := out/$(C).lev
BIN := build/lab5

# gcc 15 defaults to C23, which breaks the provided parser
CFLAGS   ?= -std=gnu17 -O2 -g
CXXFLAGS ?= -std=c++17 -O2 -g

CSRC   := $(wildcard src/*.c)
CXXSRC := $(wildcard src/*.cpp)
OBJS   := build/parse.tab.o build/lex.yy.o $(CSRC:src/%.c=build/%.o) $(CXXSRC:src/%.cpp=build/%.o)
LINK   := $(if $(CXXSRC),$(CXX),$(CC))
INC    := -Isrc -Ibuild

.PHONY: all run lev clean
all: $(BIN)

$(BIN): $(OBJS) | build
	$(LINK) -o $@ $^ $(LDLIBS)

build/parse.tab.c build/parse.tab.h &: src/parse.y | build
	bison -d -o build/parse.tab.c $<

build/lex.yy.c: src/tokens.l build/parse.tab.h | build
	flex -o $@ $<

build/parse.tab.o: build/parse.tab.c
	$(CC) $(CFLAGS) $(INC) -c -o $@ $<

build/lex.yy.o: build/lex.yy.c
	$(CC) $(CFLAGS) $(INC) -c -o $@ $<

build/%.o: src/%.c build/parse.tab.h | build
	$(CC) $(CFLAGS) $(INC) -c -o $@ $<

build/%.o: src/%.cpp build/parse.tab.h | build
	$(CXX) $(CXXFLAGS) $(INC) -c -o $@ $<

build out:
	mkdir -p $@

run: $(BIN) | out
	$(BIN) $(NETLIST) | tee out/$(C).log

lev: $(BIN) | out
	$(BIN) $(NETLIST) $(LEV)

clean:
	rm -rf build out
