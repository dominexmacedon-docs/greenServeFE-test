# greenServeFE Messaging

A server-rendered direct messaging web application built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**.

The application logic is written in .gsve source files. The main server imports separate GSVE files for authentication, persistence, messaging, and HTML view composition. HTML files are templates only; there is no browser-side fetch API or JavaScript application backend.

## Features

- Account registration using name, email address, and password.
- Login and logout with server-side sessions stored in auth.json.
- Password hashing with the native auth.password_hash PBKDF2-HMAC-SHA256 implementation; plaintext passwords are never stored.
- HttpOnly session cookies with SameSite=Lax and Secure when the reverse proxy reports HTTPS.
- Protected inbox, people directory, and conversation pages.
- One-to-one conversations and persistent message history.
- Server-side form handling through req.form.
- HTML-escaped user names, email addresses, and message bodies.
- JSON-backed persistence using the native gs_file and gs_json modules.
- Static file serving is disabled. Only the stylesheet is exposed through an explicit route; JSON data files are not public.
- No browser JavaScript is required for registration, login, or messaging.

## Data files

The three JSON files are kept in the application root and are not served as static assets.

| File | Contents |
|---|---|
| auth.json | User profiles, password hashes, and active server-side sessions |
| database.json | Direct conversation records and participant IDs |
| message.json | Message records, sender IDs, conversation IDs, and timestamps |

Initial empty data:

~~~json
{"users":[],"sessions":[]}
~~~

~~~json
{"conversations":[]}
~~~

~~~json
{"messages":[]}
~~~

Back up these files before replacing or rebuilding a deployment if you need to preserve accounts and messages. The Docker image includes empty starter files; production deployments should use persistent storage for the three files because container filesystems may be replaced during redeployment.

## GSVE source distribution

~~~text
.
├── server.gsve
├── app/
│   ├── storage.gsve
│   ├── auth_service.gsve
│   ├── message_service.gsve
│   └── view_service.gsve
├── login.html
├── register.html
├── inbox.html
├── people.html
├── conversation.html
├── not-found.html
├── style.css
├── auth.json
├── database.json
└── message.json
~~~

The main program uses local source imports:

~~~gsve
import ./app/auth_service.gsve;
import ./app/message_service.gsve;
import ./app/view_service.gsve;
~~~

These paths are resolved relative to the importing .gsve file by greenServeFE. The helper modules also import their own dependencies. This keeps application code distributed across source files rather than combining everything into server.gsve.

## Native modules

The Docker image installs the latest available catalog release of each module through MacoraOne. No module version is pinned.

~~~bash
one install greenServeFE
one install server
one install auth
one install gs_json
one install gs_file
one install gs_validate
one install gs_uuid
one install gs_time
one install gs_string
one install construct
~~~

The application uses:

| Module | Purpose |
|---|---|
| server | HTTP routes, form parsing, cookies, redirects, and template responses |
| auth | PBKDF2 password hashing, password verification, and secure random session tokens |
| gs_json | JSON parsing, validation, and serialization |
| gs_file | Reading and writing the JSON data files |
| gs_validate | Email address validation |
| gs_uuid | User, conversation, and message identifiers |
| gs_time | UTC timestamps and session expiry |
| gs_string | Email normalization and input trimming |
| construct | HTML escaping for all dynamic template values |

## Routes

| Method | Route | Purpose |
|---|---|---|
| GET | / | Redirect to inbox or login |
| GET / POST | /register | Create an account |
| GET / POST | /login | Sign in |
| POST | /logout | End the current session |
| GET | /inbox | View conversations |
| GET | /people | Find another registered user |
| POST | /conversation | Start or open a direct conversation |
| GET | /conversation?id=... | View message history |
| POST | /message | Send a message |
| GET | /health | Health check |
| GET | /style.css | Application stylesheet |

The server listens on 0.0.0.0:3000. Static file serving is disabled to prevent access to the JSON data files.

## Run with Docker

~~~bash
docker build -t greenservefe-messaging .
docker run --rm -p 3000:3000 greenservefe-messaging
~~~

Open http://localhost:3000.

## Deployment and persistence

The included Docker workflow installs the runtime and native modules, runs a GSVE integration test, starts the HTTP server, and tests account registration, login sessions, direct conversations, message persistence, HTML escaping, and private data-file access.

For production deployment:

1. Use HTTPS. The application sets the Secure cookie attribute when the reverse proxy supplies X-Forwarded-Proto: https.
2. Mount persistent storage for auth.json, database.json, and message.json.
3. Keep backups of those files.
4. Do not expose the JSON files through a static file server.
5. Use a strong deployment-level access policy for the host and its storage.

This is a direct-message application baseline. It does not yet include group chats, attachments, read receipts, password-reset email, or multi-factor authentication.
