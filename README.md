# shex

This is the first version of a small web service I’m building in **Zig**. I want something that can be **efficient and genuinely fast** (small binary, no extra runtime baggage), while I **learn Zig properly** along the way—memory layout, explicit errors, allocators, all of it—not just copying snippets.

Right now it’s a **skeleton**: config from the environment, an `App` “host” struct, HTTP via **[http.zig](https://github.com/karlseguin/http.zig)**, routes split by domain under `src/server/handlers/`, and domain logic kept out of HTTP in `src/domain/`. Nothing here claims to be production-grade yet; it’s a base I can grow and reuse for my own apps.

## What I’m aiming for

- A **reusable** layout (thin `main`, library module, explicit `init` / `deinit`).
- **Production-minded habits** where I can: timeouts, health routes, Argon2 for passwords, no secrets in source.
- **Speed and simplicity** as a default: Zig’s strength is a single, fast binary; I’m not trying to recreate a giant framework.

## Requirements

- [Zig](https://ziglang.org/) **≥ 0.15.2** (see `build.zig.zon`).

## Quick start

```bash
zig build test
zig build run
```

Config uses env vars like `SHEX_LISTEN_HOST` and `SHEX_LISTEN_PORT` (defaults in code). See `.env.example`.

With the server up, try `GET /healthz`, `GET /ready`, `GET /api/users`, or `POST /api/auth/login` (stub).

## Docs in this repo

- [`guide.md`](guide.md) — how I’m stepping through features.
- [`architecture.md`](architecture.md) — how the layers fit together (and how I think about it vs something like .NET).

## License

Not set yet—I'll add one when the project stabilizes.
