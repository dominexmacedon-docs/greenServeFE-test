# greenServeFE Test Website

A small full-stack test application for the **greenServeFE bytecode VM** and its native **server** module. The website is served by greenServeFE itself; there is no Node.js, Python, PHP, or separate web framework in the application runtime.

## What this repository tests

- MacoraOne installation inside a Linux Docker image.
- greenServeFE 1.0.8 execution of `.gsve` programs.
- Native `server` module 1.0.7 and HTTP route callbacks.
- Native `gs_json` module 1.0.1 for JSON parsing and serialization.
- Static HTML delivery from the greenServeFE server.
- GET and POST API routes.
- Reading and writing a JSON data file from GSVE.

The reference implementation and language documentation are in [greenServeFE-build](https://github.com/dominexmacedon-docs/greenServeFE-build). That repository is used as the implementation reference; this repository contains only the test application and its deployment setup.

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

## Installation inside Docker

The Dockerfile installs the MacoraOne installer using the supplied command:

```bash
curl -fsSL https://github.com/MacoraOne/MacoraOne/releases/download/installer-v1.0.4/install.sh | tr -d '\r' | bash
```

It then installs the runtime and native modules:

```bash
one install greenServeFE
one install server
one install gs_json
```

The Docker build runs three GSVE smoke tests before the image can finish building.

## Run locally with Docker

You only need Docker installed on your computer:

```bash
docker build -t greenservefe-test .
docker run --rm -p 10000:10000 greenservefe-test
```

Open:

- Website: http://localhost:10000/
- About: http://localhost:10000/about.html
- Health check: http://localhost:10000/api/health
- Server module information: http://localhost:10000/api/server-info
- Notes API: http://localhost:10000/api/notes

## Deploy publicly on Render

1. Open [Render](https://render.com/).
2. Create a new **Blueprint** or **Web Service**.
3. Select this public repository: `dominexmacedon-docs/greenServeFE-test`.
4. Choose Docker if creating a Web Service manually. The repository already includes `Dockerfile` and `render.yaml`.
5. Deploy. Render builds the image, runs the MacoraOne and module installation commands, and starts `greenServeFE server.gsve`.
6. Render assigns the service a public HTTPS address on `onrender.com`.

The application listens on `0.0.0.0:10000`, which is Render's default web-service port. If you change the service's port, update the port in `server.gsve` to match.

## API

### GET /api/health

Returns the application name, runtime identity, and server-module version.

### GET /api/server-info

Returns the feature information reported by `server.info()`.

### GET /api/notes

Reads `data/notes.json` and returns its parsed contents.

### POST /api/notes

Accepts JSON:

```json
{
  "title": "First test",
  "message": "This record was saved by a greenServeFE route."
}
```

The GSVE route validates the input, appends a record, serializes the array with `gs_json.stringify()`, and writes it to `data/notes.json`.

## Important hosting limitation

This is a testing application, not a production database. Render's free web services use an ephemeral filesystem and can sleep or restart. Records written to `data/notes.json` may be lost after a restart or redeploy. Do not store important or sensitive data here.

## Runtime architecture

```text
Browser
  |
  | HTTPS
  v
Render public URL
  |
  v
Docker container (Linux)
  |
  +-- greenServeFE 1.0.8 bytecode VM
  |
  +-- /usr/local/lib/modules/server.so
  |
  +-- /usr/local/lib/modules/gs_json.so
  |
  +-- greenServeFE server.gsve
        |
        +-- static HTML files
        +-- GET /api/health
        +-- GET /api/server-info
        +-- GET /api/notes
        +-- POST /api/notes
        +-- data/notes.json
```

**greenServeFE is developed by Dominex Macedon.**
