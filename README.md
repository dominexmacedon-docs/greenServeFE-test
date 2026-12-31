# greenServeFE Multiple-choice Quiz and Learning Lab

A server-rendered quiz and greenServeFE language learning area built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

## Quiz

The quiz contains 13 questions about greenServeFE and technology companies/platforms. Each question has four choices and one correct answer. The quiz awards one point per correct answer and displays a server-generated answer review.

## Learning lab

Open **`/learn`** while the server is running, or run the standalone lesson runner:

```bash
./greenServeFE learning.gsve
```

The learning area is made from connected GSVE source modules. The default runner executes the language, VM, functions, collections, and class examples without requiring optional native utility modules:

| File | Topics |
|---|---|
| `learning.gsve` | Command-line entry point; imports the course catalog |
| `lessons/catalog.gsve` | Imports all lesson modules; renders the learning page; runs all examples |
| `lessons/language.gsve` | Values, variables, operators, statements, and types |
| `lessons/control_flow.gsve` | Conditions, loops, iterators, break, and continue |
| `lessons/functions.gsve` | Functions, recursion, first-class functions, and closures |
| `lessons/collections.gsve` | Arrays, objects, nested updates, cloning, and merging |
| `lessons/classes.gsve` | Class descriptors, fields, methods, inheritance, and `instanceof` |
| `lessons/modules.gsve` | Native imports and source-file imports |
| `lessons/vm.gsve` | AST-to-bytecode pipeline, code objects, frames, environments, tracing, and profiling |
| `lessons/web.gsve` | Native server routes, request/response handling, and HTML construction |
| `lessons/utilities.gsve` | CSV, URL, Base64, time, path, and other native APIs |

The catalog uses the VM's actual source import mechanism. For example:

```gsve
import "lessons/catalog.gsve";
catalog.render();
```

Inside `lessons/catalog.gsve`, sibling modules are imported with paths such as `import "language.gsve";`. The VM resolves a source path relative to the importing file, then checks its supported working-directory, `./modules`, and `GREENSERVE_MODULE_PATH` locations. A source module executes in its own lexical environment and exports its top-level bindings as properties on the imported module object. `from "path.gsve" import exported_name;` imports selected exports.

Each lesson exposes `html()` for the web catalog and `run()` for executable examples. The catalog exposes `render()`, `run_core()`, and `run_all()`. The full native-module runner is `./greenServeFE learning-all.gsve`; it requires the optional native modules used by the examples to be installed in the runtime module path.

## Routes

- `GET /` — renders the quiz.
- `POST /submit` — validates all 13 answers, calculates the score, and renders the answer review.
- `GET /learn` — renders the connected GSVE learning lab.
- `GET /newyear` — renders a server-synchronized Myanmar-time countdown that updates in place to millisecond precision without page reloads.
- `GET /newyear/status` — quietly confirms the server-side New Year state when the countdown reaches zero and supplies the celebration year and balloons.
- `GET /api/health` — returns application health and question count.
- `GET /huggingface` — opens the Hugging Face dataset loader.
- `GET /huggingface/load` — fetches bounded batches through `huggingface.dataset_splits` and `huggingface.dataset_rows`, inventories heterogeneous fields within the current batch, and renders expandable record previews with previous/next navigation.

## Architecture

| File | Responsibility |
|---|---|
| `multiple_choice.gsve` | Quiz logic and HTTP routes; imports the learning catalog |
| `index.html` | Quiz presentation template |
| `huggingface.html` | Hugging Face dataset inspection page template |
| `huggingface_dataset.gsve` | Fetches one 100-row Hugging Face dataset-viewer batch per request, preserves each record's own keys and values, discovers field/type/presence statistics within that batch, and renders escaped HTML previews with pagination |
| `lessons/*.gsve` | Separate, interconnected learning modules |
| `learning.gsve` | Standalone lesson runner |
| `Dockerfile` | Runtime, native server module, and Hugging Face package installation; build-time import checks |
| `start.sh` | Existing application startup command |

## Run with Docker

The Docker image installs `server`, `gs_json`, `filesystem`, and `system` before installing the Hugging Face package. These are the native dependencies declared by the published Hugging Face module. The image build runs import smoke tests for the JSON and Hugging Face modules and executes the dataset loader source as a compile/import check.

The existing startup process remains unchanged:

```bash
docker build -t greenservefe-multiple-choice .
docker run --rm -p 3000:3000 greenservefe-multiple-choice
```

Open http://localhost:3000. The application continues to listen on port 3000 and bind to `0.0.0.0`.

## Runtime and compatibility

The lesson examples and Hugging Face loader are authored against the greenServeFE lexer, parser, compiler, bytecode VM, source-module imports, and native module interfaces. The dataset route uses the module's `dataset_splits` and `dataset_rows` helpers to fetch 100 rows per request from the Hugging Face dataset viewer API. It does not download the complete JSONL file. The HTML renderer escapes dynamic values, discovers fields from the current batch, reports mixed types and field-presence counts, and shows expandable JSON previews. Previous/next links request adjacent batches. It does not impose a fixed schema or create a local dataset cache. No language or VM source code in `greenServeFE-build` is modified.
