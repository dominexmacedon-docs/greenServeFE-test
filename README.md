# GreenServeFE Hugging Face dataset server

A server-rendered GreenServeFE application that downloads two public Hugging Face datasets on the server and renders their status and a JSONL preview in an HTML template.

## Data sources

- JSONL file: [dominexmacedon/greenServeFE](https://huggingface.co/datasets/dominexmacedon/greenServeFE), file `greenServeFE-codes.jsonl`.
- Companion dataset: [dominexmacedon/greenServeFE-dataset](https://huggingface.co/datasets/dominexmacedon/greenServeFE-dataset).

The HTTP listener starts immediately so deployment health checks do not wait for remote downloads. Use the **Refresh datasets** form on the home page, `POST /refresh`, or `POST /api/refresh` to use the installed `huggingface` module to download the JSONL file and enumerate/download regular files in the companion dataset repository. Files are stored under `/app/data/huggingface`. The server reads the downloaded JSONL locally and renders up to five valid records in the HTML response. The companion dataset's downloaded file paths are also listed in the page.

The browser does not fetch either dataset from Hugging Face.

## Routes

- `GET /` — server-renders `index.html` with download status, JSONL record previews, and companion dataset file inventory.
- `GET /api/status` — returns current download status and server-side paths as JSON.
- `POST /refresh` — runs the Hugging Face downloads and redirects back to the home page.
- `POST /api/refresh` — re-runs the Hugging Face downloads and returns the updated status.

## Runtime modules

The Dockerfile installs these packages individually with `one install`:

- `greenServeFE`
- `gs_json`
- `server`
- `filesystem`
- `system`
- `huggingface`

The additional `gs_time` and `gs_math` modules are retained from the prior image setup. The Hugging Face module uses the server, filesystem, system, and JSON native modules.

## Run with Docker

```bash
docker build -t greenservefe-huggingface .
docker run --rm -p 3000:3000 greenservefe-huggingface
```

Open http://localhost:3000. The service reads the `PORT` environment variable (default `3000`) and binds to `0.0.0.0`.

The downloaded data is stored inside the container under `/app/data/huggingface`. Mount a persistent volume at that path if downloads should survive container replacement.

## Files

- `main.gsve` — application entry point, Hub downloads, routes, and server-side HTML rendering.
- `index.html` — HTML template with `{{title}}` and `{{content}}` placeholders.
- `Dockerfile` — runtime and native module installation.
- `start.sh` — starts `greenServeFE main.gsve`.

The previous standalone GSVE demos and HTML pages have been removed. Docker-related files are retained.
