# syntax=docker/dockerfile:1

# ---------- Stage 1: the big kitchen (has the Rust toolbox) ----------
FROM rust:1-bookworm AS builder
WORKDIR /app

# Cook the borrowed tools first, using an empty program.
# Docker remembers this step, so later code changes don't redo it.
COPY Cargo.toml Cargo.lock ./
RUN mkdir src && echo "fn main() {}" > src/main.rs \
    && cargo build --release \
    && rm -rf src

# Now bring in the real recipe cards and real code.
COPY migrations ./migrations
COPY src ./src
# touch = "pretend main.rs just changed" so Rust rebuilds it for real
RUN touch src/main.rs && cargo build --release

# ---------- Stage 2: the tiny plate (no compiler) ----------
FROM debian:bookworm-slim AS runtime

# A normal helper user. The waiter must never run as the all-powerful root.
RUN useradd --system --uid 10001 --no-create-home appuser

COPY --from=builder /app/target/release/todo-api /usr/local/bin/todo-api
USER appuser

ENV PORT=3000
EXPOSE 3000

# Docker asks "are you alive?" every 10 seconds, using our self-check.
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["todo-api", "healthcheck"]

CMD ["todo-api"]
