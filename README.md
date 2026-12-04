# Todo List API: Rust (Axum) + PostgreSQL + Docker Compose

A small, unauthenticated Todo API. Written in Rust with Axum and SQLx, stored in
PostgreSQL, and started with one Docker Compose command.

## Run it

    cp .env.example .env        # then edit .env and choose a password
    docker compose up --build

The API is at http://localhost:3000 (change the port with API_PORT in .env).
No other manual steps. The `todos` table is created automatically at startup
by a SQLx migration.

## Environment variables

Docker Compose reads them from `.env`. Real secrets are never written in the code.

| Variable | Used by | Meaning |
|---|---|---|
| POSTGRES_USER | db, api | Database user |
| POSTGRES_PASSWORD | db, api | Database password (choose your own) |
| POSTGRES_DB | db, api | Database name |
| API_PORT | compose | Port on your machine (default 3000) |
| RUST_LOG | api | Log level |
| DATABASE_URL | api | Built by Compose from the values above |

## Endpoints

| Method | Path | Description |
|---|---|---|
| GET | /todos | List all todos |
| POST | /todos | Create one: {"title":"..."} (optional "completed") |
| GET | /todos/:id | Get one |
| PUT | /todos/:id | Update title and/or completed |
| DELETE | /todos/:id | Delete one (204) |
| GET | /health | Health check (also checks the database) |

Errors come back as JSON. Bad or missing input gives 400. An unknown id gives 404.

Examples:

    curl -X POST localhost:3000/todos -H 'Content-Type: application/json' -d '{"title":"Learn Docker"}'
    curl localhost:3000/todos
    curl -X PUT localhost:3000/todos/1 -H 'Content-Type: application/json' -d '{"completed":true}'
    curl -X DELETE localhost:3000/todos/1

## Data persistence

PostgreSQL stores its files in the named volume `pgdata`, mounted at
/var/lib/postgresql/data.

    docker compose down       # stops containers, KEEPS your todos
    docker compose up -d      # your todos are still there
    docker compose down -v    # deletes the volume, which WIPES the data

## How it is built

- Multi-stage Dockerfile: a rust:1-bookworm stage compiles the program, and only
  the finished binary is copied into debian:bookworm-slim. It runs as a non-root user.
- Dependencies are compiled in their own layer, so code changes rebuild quickly.
- Migrations live in migrations/ and are embedded in the binary. They run on startup.
- The database has a pg_isready health check. The API image checks itself with
  `todo-api healthcheck` (no curl needed). The API starts only after the database
  is healthy (depends_on with condition: service_healthy).
- The database port is not published. Only the API is reachable from the host.
- The API shuts down gracefully when Docker sends a stop signal.
