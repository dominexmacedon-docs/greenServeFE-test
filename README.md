# greenServeFE · Dominex Macedon interactive learning site

A multiple-choice learning website about the greenServeFE language runtime and the Dominex Macedon project identity.

## Architecture: GSVE server is the controller

- main.gsve owns the content, topic pages, question bank, route registration, form validation, answer checking, scoring, results and response rendering.
- The native server module owns HTTP listener and request/response mechanics. GSVE handlers decide how each request is processed.
- The native system module reads the deployment-provided PORT environment variable.
- index.html is only the outer presentation template. It contains the document shell, navigation, responsive CSS and the {{title}} / {{content}} insertion points. It contains no quiz state, answer key or application logic.
- The browser submits a normal HTML form. It does not calculate correct answers or own the question bank.

## Website sections

- Overview and learning paths.
- greenServeFE purpose and execution pipeline.
- Language and VM: GSCode, frames, values, control flow, functions, classes and built-ins.
- Native module ecosystem: GSNativeAPI, construct, server, utility modules and the staged gs_brain AI/ML module.
- Server architecture: routes, request/response objects, templates and worker configuration.
- Dominex Macedon project identity and repository links.
- A 12-question multiple-choice quiz with server-side answer checking and explanations.

The Dominex Macedon section is intentionally limited to verifiable project facts: the build and test repositories are published under dominexmacedon-docs, whose GitHub profile name is Dominex Macedon. It does not invent a personal biography.

## Routes

| Method | Path | Purpose |
|---|---|---|
| GET | / | Landing page and learning paths |
| GET | /topics/greenservefe | Platform overview |
| GET | /topics/vm | Language and VM details |
| GET | /topics/modules | Native module ecosystem |
| GET | /topics/server | HTTP server architecture |
| GET | /topics/dominex | Dominex Macedon project identity |
| GET | /quiz | Render the current multiple-choice question |
| POST | /answer | Validate a submitted answer and calculate the next score |
| GET | /results | Render the final score and answer explanations |
| GET | /api/status | Application and native server information |
| GET | /health | Lightweight health check |

The quiz currently carries its step and score between form submissions as hidden form fields and query parameters. It is an educational demonstration, not an authenticated exam or a tamper-resistant certification system.

## Runtime modules

Only the native modules used by the application are required: greenServeFE, server and system.

The website does not require the Hugging Face, filesystem, JSON, time or math modules used by the previous dataset demo.

The server module is built in the greenServeFE-build repository. Its documented APIs include route registration, request parsing, response helpers and res.render(template, data). The system module provides environment-variable access.

## Run locally

    docker build -t greenservefe-learning .
    docker run --rm -p 3000:3000 -e PORT=3000 greenservefe-learning

Open http://localhost:3000.

The server binds to 0.0.0.0 and uses PORT when it is a valid integer from 1 through 65535. It defaults to port 3000.

## Project references

- https://github.com/dominexmacedon-docs/greenServeFE-build
- https://github.com/dominexmacedon-docs/greenServeFE-test
- https://github.com/dominexmacedon-docs

## Validation notes

The source changes include a Docker build-time HTTP smoke test for /health, /api/status and the home page. This check still needs to run in an actual image build and deployment environment; a committed smoke test is not evidence that EthioDeploy has successfully pulled or deployed the image.
