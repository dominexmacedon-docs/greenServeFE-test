# greenServeFE Calculator

A server-rendered calculator built to test the **greenServeFE bytecode VM** and its native **server** module.

All application logic is written in `server.gsve`. The GSVE program validates form input, performs arithmetic, and renders the result with the server's HTML template support. `index.html` is the display template; it contains no JavaScript calculation logic and makes no `fetch()` requests.

## What this repository tests

- MacoraOne installation inside a Linux Docker image.
- greenServeFE 1.0.8 execution of `.gsve` programs.
- Native `server` module 1.0.7 and HTTP route callbacks.
- Native HTML form parsing through `req.form`.
- Server-side template rendering through `res.render("index.html", data)`.
- GET and form-encoded POST handling.
- Addition, subtraction, multiplication, division, input validation, and division-by-zero handling.

The language, VM, and native module reference is [greenServeFE-build](https://github.com/dominexmacedon-docs/greenServeFE-build).

## Repository files

```text
.
├── Dockerfile
├── .dockerignore
├── render.yaml
├── start.sh
├── server.gsve
├── vm-test.gsve
├── server-module-test.gsve
├── json-test.gsve
├── index.html
├── about.html
└── data/
    └── notes.json
```

The older JSON module smoke-test files and `data/notes.json` remain in the repository for native module installation checks; the calculator application does not use them.

## How the calculator works

1. A browser opens `GET /`.
2. The `home` route in `server.gsve` calls `res.render("index.html", data)`.
3. The user enters two values and selects an operation in the HTML form.
4. The browser submits a standard `application/x-www-form-urlencoded` `POST /` request.
5. The native server exposes submitted fields as `req.form`.
6. The GSVE `calculate` function validates the values and performs the arithmetic.
7. GSVE calls `res.render` again, and the server returns the completed HTML page.

There is no browser-side calculator code, no JavaScript `fetch()`, and no JSON API dependency in the application flow. Template values are HTML-escaped by the native server renderer.

## Run locally with Docker

```bash
docker build -t greenservefe-test .
docker run --rm -p 3000:3000 greenservefe-test
```

Open:

- Calculator: http://localhost:3000/
- About: http://localhost:3000/about.html

## Deployment

The container listens on `0.0.0.0:3000`. The same Docker image can be deployed on a container host configured to route traffic to port `3000`.

## Runtime architecture

```text
Browser
  |
  | standard HTML form POST
  v
Native greenServeFE server module
  |
  | req.form
  v
server.gsve
  |
  +-- input validation
  +-- arithmetic
  +-- template data
  |
  | res.render("index.html", data)
  v
index.html (display only)
  |
  v
Rendered HTML response
```

**greenServeFE is developed by Dominex Macedon.**
