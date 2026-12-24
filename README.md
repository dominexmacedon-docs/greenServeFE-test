# greenServeFE Physics Calculator

A server-rendered physics problem calculator built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

The browser is an HTML template and ordinary HTML form only. All input parsing, validation, formula selection, numerical work, result formatting, and memory cleanup reporting happen in GSVE on the server. There is no browser-side JavaScript, no client-side calculation, and no API/fetch request from the page.

## Features

- Physics calculations powered by the native C gs_compute module.
- HTTP routes and server-side form parsing powered by the native server module.
- The HTML file is a presentation template populated by res.render.
- Static file serving is disabled; only the stylesheet is exposed through an explicit route.
- Input values are converted and validated on the server.
- Invalid values, division by zero, and non-finite calculation results are rejected.
- A live process panel reads Linux `/proc/self/status` and displays actual process counters (including VmRSS, VmSize, thread count, and context switches), alongside a PASSED/FAILED validation of the VM memory API and allocator integration.
- The server runs the VM cycle collector after every completed request.
- Additional GSVE tests exercise real loopback HTTP requests, native module composition, temporary file ownership, HTML escaping, cyclic object reclamation, and native CPU-time benchmarking.

## Supported physics problems

| Problem | Formula | Inputs (A, B) | Output |
|---|---|---|---|
| Force | F = m × a | mass (kg), acceleration (m/s²) | N |
| Average speed | v = d ÷ t | distance (m), time (s) | m/s |
| Average acceleration | a = Δv ÷ t | velocity change (m/s), time (s) | m/s² |
| Kinetic energy | KE = ½mv² | mass (kg), velocity (m/s) | J |
| Gravitational potential energy | PE = mgh | mass (kg), height (m) | J |
| Momentum | p = mv | mass (kg), velocity (m/s) | kg·m/s |
| Density | ρ = m ÷ V | mass (kg), volume (m³) | kg/m³ |
| Pressure | P = F ÷ A | force (N), area (m²) | Pa |
| Weight | W = mg | mass (kg), g = 9.80665 m/s² | N |
| Ohm's law | I = V ÷ R | voltage (V), resistance (Ω) | A |
| Wave speed | v = fλ | frequency (Hz), wavelength (m) | m/s |
| Work | W = Fd | force (N), parallel distance (m) | J |
| Power | P = W ÷ t | work (J), time (s) | W |

The calculator expects SI units as shown. For formulas that divide, the denominator must be non-zero. The work formula assumes a constant force parallel to displacement.

## Request flow

1. GET / returns index.html through the server's template renderer.
2. The user submits the HTML form to POST /solve.
3. server parses the form into req.form.
4. server.gsve validates the submitted values and selects the requested formula.
5. gs_compute performs the numerical operation in native C on the server.
6. GSVE creates the result and memory-status fragments and renders index.html.
7. After the handler and request-local values are released, the server worker runs cycle collection (gc_interval_requests: 1).

The page contains no JavaScript and does not call fetch, XMLHttpRequest, or any external API. The only browser request after the initial page is the normal form submission to the same server.

## Memory lifecycle and what the status means

gs_compute uses temporary numeric buffers for vector/matrix operations and releases those buffers before its native function returns. Where the VM memory API is available, those scratch allocations use its allocator and the matching deallocator. They are not GC-managed objects and are explicitly freed by the module.

The gs_compute.collect_cycles() export invokes the VM cycle collector when the runtime exposes the compatible memory API. The page reports the number returned by that collection pass and the VM's tracked-object count when available. The server is configured with gc_interval_requests: 1, so it performs another collection after each request has finished and request-local values have been released.

This does **not** mean that every byte used by the process is immediately returned to the operating system. The C allocator may retain freed pages for reuse, and the process RSS may stay high even though temporary allocations have been freed. The page displays the live `/proc/self/status` values from the running server process and reports PASSED only when the VM memory API, tracked-object counter, collector, VM-backed scratch allocator, and process-status read are all available. Otherwise it reports FAILED. It does not infer a freed-byte count.

## Native modules

| Module | Responsibility |
|---|---|
| server | HTTP listener, GET/POST routing, route parameters, query/form parsing, HTTP client, template rendering, response handling |
| gs_compute | Native numerical functions, statistics, CPU-time benchmark, scratch-buffer allocation/release, memory statistics, cycle-collection entry point |
| filesystem | Temporary file creation, reading, metadata, size checks, and deletion using module-owned native buffers |
| construct | Safe HTML escaping, template interpolation, and complete HTML page construction |

## Integration and performance tests

The test suite is deliberately split into standalone GSVE programs:

| File | What it exercises |
|---|---|
| `vm-test.gsve` | Core values, nested objects, arrays, mutation, functions, and loops |
| `server-module-test.gsve` | Server module loading, metadata, and route registration |
| `app-test.gsve` | Native physics calculations and memory API availability |
| `module-integration-test.gsve` | Filesystem write/read/stat/delete, construct escaping/rendering/page generation, compute statistics, and cycle collection |
| `memory-performance-test.gsve` | 2,000 temporary self-referential object graphs, explicit cycle collection, tracked-object snapshots, and a 250,000-element native statistics/sort benchmark with measured CPU time |
| `server-request-test.gsve` | Real GET and POST requests over loopback using `server.request`, including GET/POST/PUT/PATCH/DELETE/OPTIONS, query strings, route parameters, valid and invalid form decoding, calculations, memory status, and performance endpoint responses |

The Docker build runs the VM, module integration, and memory/performance programs. After the server starts, CI runs `server-request-test.gsve` against the live listener and makes repeated HTTP requests while recording client-observed latency. It also exercises the calculator's real form POST routes and verifies the not-found response.

Performance values are reported rather than compared with a fixed millisecond threshold because runner CPU, virtualization, and load vary. The benchmark measures native CPU time for the `gs_compute.benchmark_stats` workload; the repeated HTTP timings measure client-observed request latency. Neither is presented as a universal throughput guarantee.

The Docker build pins greenServeFE 1.1.0, server 1.0.8, and gs_compute 1.0.4 as a compatible set, and installs construct 1.0.1 and filesystem 1.0.1 from their published native-module releases. The server 1.0.8 shared object contains an unresolved reference to gs_null in its invalid-API fallback path, so the image preloads a tiny ABI-layout-compatible shim for that unused fallback symbol; normal module operations still use the GSNativeAPI callbacks. The final image is multi-stage, so the shim compiler is not included in the runtime image. The Docker image runs the VM, server-module, physics-compute, native-module integration, and memory/performance GSVE tests before startup.

## Run with Docker

~~~bash
docker build -t greenservefe-physics .
docker run --rm -p 3000:3000 greenservefe-physics
~~~

Open http://localhost:3000.

## Source layout

~~~text
.
├── server.gsve
├── index.html
├── style.css
├── app-test.gsve
├── server-module-test.gsve
├── vm-test.gsve
├── module-integration-test.gsve
├── memory-performance-test.gsve
├── server-request-test.gsve
├── start.sh
└── Dockerfile
~~~

## Runtime configuration

The server listens on 0.0.0.0:3000, disables general static-file serving, uses one worker for a predictable per-worker VM lifecycle, limits request bodies to 8 KiB, and runs cycle collection after each completed request. Tune worker count and request limits to the actual deployment's CPU and memory capacity.

## greenServeFE

greenServeFE is a bytecode virtual machine with reference-counted values and cycle collection. Native modules use the stable GSNativeAPI value interface; the optional versioned memory API exposes allocation/deallocation, tracked-object statistics, and cycle collection. This application uses the existing language and module interfaces without changing the core VM or native ABI.
