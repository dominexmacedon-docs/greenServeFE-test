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

The container installs the publicly available greenServeFE runtime and native `server` module. No GitHub token or private release credential is required. The application listens on port 3000 and binds to `0.0.0.0`.

## Language and VM references

The implementation follows the source and reference material in [greenServeFE-build](https://github.com/dominexmacedon-docs/greenServeFE-build), including the language quick reference, built-ins, bytecode VM, native module interface, and server/template APIs.


## GSVE learning lab

The `lessons/` directory contains standalone, runnable learning programs. They are educational examples and do not participate in the quiz server's startup path.

| Lesson | Topics |
|---|---|
| `lessons/01-language.gsve` | Values, variables, primitive types, arrays, and expressions |
| `lessons/02-control-flow.gsve` | Conditions, `for`, `while`, and branching |
| `lessons/03-functions.gsve` | Parameters, return values, conditionals, and recursion |
| `lessons/04-collections.gsve` | Arrays, objects, indexing, mutation, cloning, and keys |
| `lessons/05-native-modules.gsve` | Native imports: strings, JSON, math, and paths |
| `lessons/06-web-and-server.gsve` | Native server module and request/response route handlers |
| `lessons/07-runtime-tools.gsve` | Runtime type and collection helpers; VM inspection flags |
| `lessons/08-data-and-utilities.gsve` | CSV, URL query, and Base64 utility modules |

### Running a lesson

Use the same greenServeFE executable already installed for the project. From the repository root, for example:

```bash
./greenServeFE lessons/01-language.gsve
./greenServeFE lessons/02-control-flow.gsve
./greenServeFE lessons/03-functions.gsve
```

Run each lesson separately. The server lesson registers routes and is not intended to run on the same port as the quiz server.

### Important import compatibility note

The build reference currently documents `import` and `from` imports for runtime-provided/native modules. It does not document importing arbitrary sibling `.gsve` source files. Accordingly, each lesson is currently a standalone program and imports only built-in modules. No unsupported source-file import syntax has been added, and the runtime/build repository has not been changed.

### Topics to explore next

The reference runtime also describes lexical environments and closures, class descriptors and inheritance, bytecode instructions and frames, disassembly/tracing/profiling, HTML construction, and the `gs_brain` APIs. These are useful areas for deeper study; examples should be added only when their exact syntax and module calls are confirmed against the runtime reference.


## greenServeFE learning lab

The quiz now also serves a language and runtime learning area at **`/learn`**. The lessons are separate GSVE source modules, connected with the VM's supported script-import feature.

### Source-module layout

- `learning.gsve` — standalone command-line lesson runner.
- `lessons/catalog.gsve` — imports all lesson modules and assembles the learning page.
- `lessons/language.gsve` — values, variables, operators, and statements.
- `lessons/control_flow.gsve` — conditions, loops, iterators, break, and continue.
- `lessons/functions.gsve` — functions, recursion, and closures.
- `lessons/collections.gsve` — arrays, objects, nested updates, cloning, and merging.
- `lessons/classes.gsve` — class descriptors, fields, methods, inheritance, and `instanceof`.
- `lessons/modules.gsve` — native imports and source-file imports.
- `lessons/vm.gsve` — AST-to-bytecode execution, frames, environments, and VM inspection flags.
- `lessons/web.gsve` — server routes, request/response handling, and HTML construction.
- `lessons/utilities.gsve` — concrete native utility module APIs.

### How the source imports connect

The VM supports both native module imports and explicit `.gsve` source imports. For example:

```gsve
import "lessons/catalog.gsve";
catalog.render();
```

Within `lessons/catalog.gsve`, sibling files are imported by relative path, such as `import "language.gsve";`. The imported module is exposed under its basename (here, `language`) and its top-level bindings are exported as module properties. Selected exports can also be imported with `from "path/to/file.gsve" import function_name;`.

### Run the standalone examples

```bash
./greenServeFE learning.gsve
```

The learning route is served by the existing quiz server at `/learn`. Existing quiz routes, Docker setup, installation, and startup instructions remain in place.
