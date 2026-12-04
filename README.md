# *Project Firefly*

*You can take my love, you can take my land; but you can't take the sky from me!*

## *A collection of highly optimized binaries for use with Zen3+ systems*
Containers are prebuilt and labeled thusly: 
```
# Examples:

ghcr.io/celestial-uprising/firefly:qemu

ghcr.io/celestial-uprising/firefly:pibolt
```

These binaries have been compiled with extreme optimizations, and specifically using the AOCC v6 compiler for any C-Language code chunks or modules.

Golang, itself, has been compiled from upstream source (O3 & Zen3)

The optimizations have been applied to both the AOCC compiler as well as the native compiler for extreme performance.

## *The Builder Image*

This image is rebuilt regularly, and contains all dependencies required to build all images published within this repo.
In addition to the dnf installation, it also:
    - installs and prepares the AOCCv6 compiler
    - builds upstream golang
    - installs upstream bun & rust
    - sets ENV VARs for downstream container usage
