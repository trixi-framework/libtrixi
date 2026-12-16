# Note: This file is inspired by
# https://github.com/simonbyrne/libcg/blob/master/CG/build/build.jl.

start_time = time()

# Ensure correct usage
if !(2 <= length(ARGS) <= 3) || "-h" in ARGS || "--help" in ARGS
    project = relpath(@__DIR__)
    println("""
            usage: julia --project=$project $PROGRAM_FILE PACKAGE_OR_PROJECT_DIR DEST_DIR [CPU_TARGET]

            Build libtrixi as a library directly from the Julia sources using PackageCompiler.jl.

            positional arguments:
                PACKAGE_OR_PROJECT_DIR
                                Path to the package or project directory that should be compiled.
                DEST_DIR        Directory where the library bundle should be created.

            optional positional arguments:
                CPU_TARGET      CPU target(s) to compile for, e.g., "native" (see
                                https://docs.julialang.org/en/v1/devdocs/sysimg/#Specifying-multiple-system-image-targets).
                                If omitted, the default of PackageCompiler.jl is used.
            """)
    exit(1)
end

# Switch to current directory as the active project and install dependencies
using Pkg
Pkg.activate(@__DIR__)
Pkg.instantiate()

# Load packages
using PackageCompiler: PackageCompiler
using TOML: TOML

@info "Preparing arguments to `PackageCompiler.create_library`..."

# Location of package/project that should be built into a library
package_or_project_dir = ARGS[1]

# Prefix where compiled library should be installed
dest_dir = ARGS[2]

# Library name
lib_name = "trixi"

# Create a fresh sysimage and do not reuse the default sysimage
incremental = false

# Do not include stdlibs which are not needed
filter_stdlibs = false

# Overwrite existing files/folders at `dest_dir`
force = true

# Bundle header file with library (will be put in `PREFIX/include`)
header_files = [joinpath(dirname(dirname(@__DIR__)), "src", "trixi.h")]

# Name of the files that include the initialization functions:
# - `init.c` contains `trixi_initialize`/`trixi_finalize` for API compatibility
# - the other file contains the `init_julia`/`shutdown_julia` functions from PackageCompiler
julia_init_c_file = ["init.c", PackageCompiler.default_julia_init()]

# Extract version from `Project.toml`
project_toml = joinpath(package_or_project_dir, "Project.toml")
ctx = Pkg.Types.Context(env=Pkg.Types.EnvCache(project_toml))
long_version = filter(p -> p.name == "LibTrixi", collect(values(ctx.env.manifest.deps)))[1].version
version = VersionNumber(long_version.major, long_version.minor, long_version.patch)

# Set compat level to minor. Since we using zerover at the moment, a bump in minor version
# comes with potential ABI breakage
compat_level = "minor"

# Do not include lazy artifacts to keep library bundle size within sane bounds
include_lazy_artifacts = false

# Do not include transitive dependencies unless really needed
include_transitive_dependencies = false

# CPU target(s) to compile for: only passed to PackageCompiler.jl if given explicitly,
# otherwise PackageCompiler.jl's default is used (an empty string counts as not given)
cpu_target = length(ARGS) >= 3 && !isempty(ARGS[3]) ? ARGS[3] : nothing
optional_kwargs = isnothing(cpu_target) ? (;) : (; cpu_target)

@info("List of arguments passed to `create_library`:",
      package_or_project_dir,
      dest_dir,
      lib_name,
      incremental,
      filter_stdlibs,
      force,
      header_files,
      julia_init_c_file,
      version,
      compat_level,
      include_lazy_artifacts,
      include_transitive_dependencies,
      cpu_target)

@info "Running `PackageCompiler.create_library`..."
lib_time = @elapsed PackageCompiler.create_library(package_or_project_dir, dest_dir;
                                                   lib_name,
                                                   incremental,
                                                   filter_stdlibs,
                                                   force,
                                                   header_files,
                                                   julia_init_c_file,
                                                   version,
                                                   compat_level,
                                                   include_lazy_artifacts,
                                                   include_transitive_dependencies,
                                                   optional_kwargs...)

version_file = joinpath(dest_dir, "share", "julia", "LIBTRIXI_VERSION")
@info "Writing version information to `$version_file`..."
write(version_file, string(version) * "\n")

total_time = time() - start_time
@info "Duration (in seconds)" total_time lib_time
