# greenServeFE Multiple-choice Quiz

A server-rendered multiple-choice quiz built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

## Quiz

The quiz contains 12 questions about greenServeFE and technology companies/platforms:

- greenServeFE — developer
- Facebook — co-founder
- YouTube — owner
- TikTok — developer
- Google and Microsoft — founders
- Apple — co-founders
- Amazon — founder
- Linux — kernel creator
- Python and Java — language creators
- Git — original creator

Each question has four choices and one correct answer. The quiz awards one point per correct answer and displays a server-generated answer review.

## Architecture

| File | Responsibility |
|---|---|
| `multiple_choice.gsve` | Owns the question bank, correct answers, HTML question generation, form validation, scoring, explanations, result rendering, health route, and HTTP routes |
| `index.html` | Presentation template only. It provides the document shell, styles, and placeholders populated by GSVE. It contains no quiz logic or browser-side JavaScript. |
| `Dockerfile` | Installs the greenServeFE runtime and the native `server` module, then copies the app into the container |
| `start.sh` | Starts `multiple_choice.gsve` with the greenServeFE VM |
| `.github/workflows/docker-build.yml` | Builds the Docker image and tests the running quiz, successful scoring, and incomplete-submission rejection |

The backend uses the documented greenServeFE syntax and native server module. Form submissions use the server's parsed `req.form` object. Every answer is validated on the server against the allowed choice values before scoring. The answer key is never sent to the browser before submission.

## Run with Docker

```bash
docker build -t greenservefe-multiple-choice .
docker run --rm -p 3000:3000 greenservefe-multiple-choice
```

Open http://localhost:3000.

## Routes

- `GET /` — renders the quiz.
- `POST /submit` — validates all 12 answers, calculates the score, and renders the answer review. Incomplete or invalid submissions receive HTTP 400.
- `GET /api/health` — returns application health and the question count.

## Runtime requirements

The container installs the greenServeFE runtime and native `server` module. The application listens on port 3000 and binds to `0.0.0.0`.

The GitHub Actions workflow builds the same Dockerfile used for deployment and checks the quiz page, health endpoint, all-correct submission, and incomplete-submission validation. A successful GitHub Actions run is the build/runtime verification signal.

## Language and VM references

The implementation follows the source and reference material in [greenServeFE-build](https://github.com/dominexmacedon-docs/greenServeFE-build), including the language quick reference, built-ins, bytecode VM, native module interface, and server/template APIs.
