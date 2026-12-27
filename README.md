# greenServeFE Release Browser

A release and native-module browser built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

The application fetches published GitHub Releases from:

- Repository: https://github.com/dominexmacedon-docs/greenServeFE-
- Releases API: https://api.github.com/repos/dominexmacedon-docs/greenServeFE-/releases

The repository currently contains the published runtime and module release assets, so the application uses it as the single source for release metadata. It does not scrape GitHub HTML pages.

## Features

- Lists published greenServeFE runtime, native-module, and GSVE package releases.
- Displays every published release with its name, tag, publication date, release notes, and uploaded downloadable assets.
- Shows the real `download_count` returned by GitHub for each release asset.
- Shows the GitHub download count for every uploaded asset and calculates per-release and aggregate totals across all assets.
- Searches release names, tags, notes, and asset filenames on the server.
- Filters runtime, native-module, GSVE, and other packages on the server.
- Paginates results on the server and calculates catalogue, asset, and download totals in GSVE.
- Uses normal HTML form submissions; the browser does not fetch, filter, sort, paginate, aggregate, or render release data.

Download counts are asset-level GitHub counts, not repository traffic or estimated download numbers.

## Application architecture

| File | Responsibility |
|---|---|
| `server.gsve` | Owns GitHub API requests, authentication headers, JSON parsing, search, package classification, filtering, pagination, download aggregation, HTML escaping, page generation, and all HTTP routes |
| `index.html` | Script-free HTML document template; GSVE inserts the generated page content with `server.render()` |
| `style.css` | Responsive visual presentation only |
| `style.css` | Responsive presentation |
| `github-releases-test.gsve` | Direct GitHub Releases API and asset metadata test |
| `server-request-test.gsve` | Loopback HTTP tests for the application and release API route |
| `vm-test.gsve` | Core language and bytecode VM smoke test |
| `server-module-test.gsve` | Native server module loading and route registration |
| `Dockerfile` | Production runtime and native-module installation; configures the container entry point for EthioDeploy |
| `.github/workflows/docker-build.yml` | Builds the production image on GitHub Actions, starts a temporary test container, and runs integration tests outside the Docker build |
| `start.sh` | Starts the GSVE server program |

The backend imports the native `server`, `gs_json`, `system`, `construct`, `gs_string`, and `gs_math` modules. All outbound GitHub API requests, JSON parsing, search, package filtering, pagination, statistics, HTML escaping, and page generation run in `server.gsve`. The VM reads `index.html` and inserts GSVE-generated, HTML-escaped catalogue markup through the native `server.render()` helper. The browser has no application JavaScript and does not manage release data. Search and package filters use a standard GET form, so the browser only submits user input to the GSVE route. The GitHub credential is never sent to the browser.

## GitHub token configuration

The GitHub repository and releases are public, so the application can fetch them without a token. To use authenticated GitHub API requests and the higher API rate limit, set an environment variable named:

```text
GITHUB_TOKEN
```

Use a GitHub token with read access to the `greenServeFE-` repository. The repository is public, so the token is optional for basic access but recommended for authenticated API rate limits. Configure it as a secret/environment variable in the deployment platform. Do not place the token in `.gsve`, HTML, Dockerfile, workflow source, or a committed configuration file.

The backend reads it using `system.env_get("GITHUB_TOKEN")` and adds the Authorization header only on the server. If it is unset, the API request remains unauthenticated and uses GitHub's public API rate limit.

For GitHub Actions, the workflow uses the `GREEN_SERVEFE_RELEASE_TOKEN` repository secret when configured, and otherwise falls back to the automatically provided `github.token`. The token is supplied as a temporary BuildKit secret for package installation and as a runtime environment variable for the test container. Neither use writes the token into an image layer.

## Run with Docker

Build:

```bash
docker build -t greenservefe-release-browser .
```

Run without a token:

```bash
docker run --rm -p 3000:3000 greenservefe-release-browser
```

Run with a token supplied by the host environment:

```bash
docker run --rm -p 3000:3000 \
  -e GITHUB_TOKEN \
  greenservefe-release-browser
```

Open http://localhost:3000.

## API routes

- `GET /` — release browser page.
- `GET /api/health` — application health and whether a token is configured (never returns the token).
- `GET /api/releases` — GSVE fetches up to 100 published releases, applies optional `search`, `kind`, `page`, and `per_page` query parameters, and returns the selected page plus aggregate statistics as JSON.
- `GET /style.css` and `GET /favicon-greenservefe.svg` — static presentation assets served by GSVE.

Supported `kind` values are `all`, `runtime`, `native`, `gsve`, and `other`. The default page size is 12 and the maximum is 48. Search covers release names, tags, notes, and asset filenames. Catalogue-wide totals are calculated before filtering and pagination.

## Tests

GitHub Actions supplies a temporary BuildKit secret only while `one install` downloads the public runtime and native-module catalogue. The secret is not copied into an image layer. The Dockerfile performs no application tests and does not start a localhost server. GitHub Actions then starts a temporary container with the workflow token supplied at runtime and runs:

1. The greenServeFE VM smoke test.
2. Native server module initialization and route registration.
3. A direct request to GitHub's public Releases API, including JSON and asset download-count parsing.
4. A real HTTP test against the running container for GSVE-generated HTML, static assets, health, release search, pagination, aggregate metadata, and 404 behavior.

The same Dockerfile and startup command are used by EthioDeploy for production. The localhost HTTP checks exist only in GitHub Actions; they are not part of `docker build`.

## Runtime installation

The Dockerfile is a production image definition for EthioDeploy. It uses the existing MacoraOne installer and installs the runtime and required native modules directly from the `greenServeFE-` release catalogue with `one install`. It optionally accepts a BuildKit secret named `github_token` for authenticated catalogue access; the secret is used only during installation and is not stored in the image. It does not start a localhost server or execute integration tests during image construction. MacoraOne is the installer; `greenServeFE-` is the central source of the published runtime and module release assets.

Installed modules:

- `server` — HTTP server, HTTP client, query parsing, response handling, and static-file delivery.
- `gs_json` — JSON parsing and serialization.
- `system` — process environment access.
- `construct` — HTML escaping for untrusted release metadata.
- `gs_string` — case-insensitive search and string helpers.
- `gs_math` — integer pagination calculations.

No greenServeFE core source, VM, or native module ABI is changed by this application.

## License

MIT
