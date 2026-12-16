PROJECT_DIR ?= ../../libtrixi-julia
PREFIX ?= build
# Optional: CPU target(s) to compile for (e.g., `native`); if empty, PackageCompiler's default is used
CPU_TARGET ?=

all:
	julia --project=. build.jl $(PROJECT_DIR) $(PREFIX) '$(CPU_TARGET)'

clean:
	rm -rf $(PREFIX)

.PHONY: all clean
