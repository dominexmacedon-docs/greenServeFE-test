# Prove that you are Hein Htut Aung

A small server-rendered code-checking demonstration built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

The page contains one ordinary HTML form. All code validation runs in `server.gsve`; the browser does not validate the code, calculate a result, or make JavaScript/fetch requests.

## Test code

The current test credential is:

```text
HEIN-TEST-2026
```

This is intentionally a public, hard-coded test value so the demo can be exercised. It is not a secure production secret and must not be treated as proof of a person's real-world identity. For production use, move the credential to protected server configuration and use a proper identity/authentication system.

## Behavior

- GET `/` renders `index.html` through the native server template renderer.
- The form submits `code` to POST `/verify`.
- `server.gsve` compares the submitted string with the test code.
- A match returns an HTTP redirect to `/success`.
- GET `/success` renders a separate, clean `success.html` page with the exact message **“Congratulations! You are Hein Htut Aung.”** No verification form or input placeholder appears on that route.
- A mismatch, empty value, or missing value returns an error response on the original verification page.
- POST `/api/verify` exposes the same backend check as plain text for automated HTTP testing.
- GET `/health` reports the application mode.

## Architecture

| File | Responsibility |
|---|---|
| `server.gsve` | Routes, form parsing, code validation, response rendering, HTTP server |
| `index.html` | Verification-page HTML template only; no validation logic or JavaScript |
| `success.html` | Separate congratulations-page template, with no verification form or input |
| `style.css` | Presentation only |
| `app-test.gsve` | Unit tests for accepted and rejected values |
| `server-request-test.gsve` | Real loopback HTTP tests against the running server |
| `vm-test.gsve` | Core language and bytecode VM smoke test |
| `server-module-test.gsve` | Native server module loading and route registration |
| `module-integration-test.gsve` | Native filesystem, construct, compute, and server module integration |
| `memory-performance-test.gsve` | Cycle collection and native scratch-allocation stress test |
| `Dockerfile` | Runtime installation and build-time test execution |
| `start.sh` | Starts the GSVE server program |

## Request flow

1. The browser requests `GET /`.
2. The server renders the HTML template.
3. The user submits the form to `POST /verify`.
4. The server module parses the form into `req.form`.
5. GSVE validates the submitted code on the server.
6. On success, GSVE redirects the browser to `/success`; that GET route renders `success.html` without any verification input.
7. On failure, GSVE renders the verification page with an error message.
8. The server performs cycle collection after the completed request.

The server disables general static-file serving, limits request bodies, and sends security headers including a Content Security Policy that disallows scripts.

## Run with Docker

```bash
docker build -t greenservefe-identity-test .
docker run --rm -p 3000:3000 greenservefe-identity-test
```

Open http://localhost:3000 and enter the test code shown above.

## Run the HTTP test

With the server running on port 3000:

```bash
greenServeFE server-request-test.gsve
```

The request test checks the rendered page, the successful POST redirect and dedicated success route, incorrect form submissions, correct and incorrect API submissions, empty/missing values, health, and not-found behavior.

## Runtime and native modules

The Docker build pins greenServeFE 1.1.0 and server 1.0.8. It retains gs_compute, construct, and filesystem for the existing native-module integration and memory-management tests. The identity-check application itself only imports the server module.

The test suite continues to exercise the existing VM, native module APIs, cycle collector, and temporary native allocation behavior. No core language or native module ABI changes are made by this application.

## License

MIT
