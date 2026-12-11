# Hello World in Rust, running in a tiny Docker image

A small Rust application that says hello and prints the current date and time, using the [chrono](https://crates.io/crates/chrono) crate. It is packaged in a Docker image of about **670 kB**.

Feel free to change it as you wish.

## Prerequisites

- [Docker](https://docs.docker.com/get-docker/)
- [Rust](https://rustup.rs/), only if you want to run it outside Docker

## Build the image

```sh
docker build -t docker-rust .
```

## Run it

```sh
docker run --rm docker-rust
```

Example output:

```text
Hello World!
The current date and time is: 2026-12-11 22:48:56.384869232 +00:00
```

## Build and run in one go

```sh
docker build -q -t docker-rust . > /dev/null && docker run --rm docker-rust
```

Docker's build cache makes this cheap: if nothing has changed since the last build, every step is reused and no compiling happens, so it takes about a second or two. If you've edited the code, only this crate is recompiled (a few seconds), because dependencies stay cached. `-q` and `> /dev/null` hide the build output, so you only see the program's output (or any build errors).

On Windows PowerShell 7+, use `$null` instead:

```powershell
docker build -q -t docker-rust . > $null && docker run --rm docker-rust
```

## Run it without Docker

```sh
cargo run
```

## How the Dockerfile works

The [Dockerfile](Dockerfile) uses a two-stage build:

1. **Build stage** (`rust:alpine`): compiles the application. Because Alpine uses musl, the result is a single static binary that needs no system libraries.
2. **Runtime stage** (`scratch`): starts from a completely empty image and copies in only that binary. It runs as the unprivileged `nobody` user (UID 65534) rather than root.

### Fast rebuilds

- Only `Cargo.toml`, `Cargo.lock` and `src/` are copied into the build, so editing other files (such as this README) doesn't trigger a recompile.
- BuildKit cache mounts keep downloaded crates and compiled dependencies between builds, so a code change recompiles only this crate.
- `--locked` makes the build use the exact dependency versions in `Cargo.lock`, matching your local build.

### Small image

Starting from `scratch` is the biggest saving. In addition, the `[profile.release]` section in [Cargo.toml](Cargo.toml) cuts the binary size:

| Setting             | Effect                                            |
| ------------------- | ------------------------------------------------- |
| `opt-level = "z"`   | Optimise for size rather than speed               |
| `lto = true`        | Link-time optimisation removes unused code        |
| `codegen-units = 1` | Lets the compiler optimise across the whole crate |
| `panic = "abort"`   | Drops the stack-unwinding code                    |
| `strip = true`      | Removes debug symbols from the binary             |

Together these take the image from about 14 MB (`alpine` runtime, default profile) to about 670 kB.

## Limitations

- **No shell or tools in the image:** you cannot `docker exec` into the container. For debugging, temporarily change `FROM scratch` to `FROM alpine:latest`.
- **Times are in UTC:** the image contains no timezone data, so local time is reported as UTC.
