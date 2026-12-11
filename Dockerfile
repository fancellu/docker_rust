FROM rust:alpine AS builder

WORKDIR /usr/src/docker-rust
# Copy only what the build needs, so edits to other files don't invalidate the cache
COPY Cargo.toml Cargo.lock ./
COPY src ./src
# Cache mounts keep downloaded crates and compiled dependencies between builds,
# so a code change only recompiles this crate
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/usr/src/docker-rust/target \
    cargo build --release --locked && \
    cp target/release/docker-rust /docker-rust

# rust:alpine produces a fully static musl binary, so no base image is needed
FROM scratch
COPY --from=builder /docker-rust /docker-rust
# Run as the unprivileged "nobody" user rather than root
USER 65534:65534
CMD ["/docker-rust"]
