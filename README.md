# *Project Firefly*

*You can take my love, you can take my land; but you can't take the sky from me!*

## *A collection of highly optimized binaries for use with Zen3+ systems*

These binaries have been compiled with extreme optimizations, and specifically using the AOCC v6 compiler for any C-Language code chunks or modules.

Golang and Zig, themselves, have been compiled from upstream source with -O3 & -march=zen3 
The optimizations have been applied to both the AOCC compiler as well as the native compiler for extreme performance.

Containers are prebuilt and labeled thusly: 
```
# Examples:

ghcr.io/celestial-uprising/firefly:qemu

ghcr.io/celestial-uprising/firefly:pibolt
```
