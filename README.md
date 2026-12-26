# Youthrive sign-in application

A Google sign-in application built with the **greenServeFE language and bytecode VM**, developed by **Dominex Macedon**. Authentication is performed by Firebase Authentication; the application backend, routes, session handling, and protected-page checks are written in GSVE.

The old hard-coded identity-code approval demo has been removed.

## Sign-in flow

1. GET `/` displays the Google sign-in page.
2. Google Identity Services renders the Google button and posts its credential to POST `/auth/google`.
3. GSVE checks Google's double-submit `g_csrf_token` cookie/form pair.
4. The backend sends the Google ID token to Firebase Identity Toolkit's `accounts:signInWithIdp` endpoint. Firebase validates the provider credential and returns Firebase ID/refresh tokens.
5. GSVE creates a random 256-bit session identifier. Firebase tokens are saved in a server-only session file; the browser receives only an HttpOnly, Secure, SameSite=Lax session cookie.
6. GET `/home` checks the session and refreshes its Firebase token pair before rendering the protected home page.
7. POST `/logout` deletes the server-side session and clears the cookie.

Each browser has its own session file. The app does not use the Firebase package's process-global local-session storage for web users.

## Firebase and Google configuration

This application is already configured for the Firebase project `youthrive-organization` and the supplied Google OAuth 2.0 Web client ID.

In Firebase Console:

1. Open **Authentication → Sign-in method** and enable **Google**.
2. Confirm the Google provider is associated with the supplied Web client ID.
3. Under **Authentication → Settings → Authorized domains**, add `localhost` for local testing and the domain that will host the application.
4. In Google Cloud Console, add the local and deployed application origins to the OAuth Web client’s authorized JavaScript origins.

The OAuth client ID and Firebase web API key are public web-application configuration values. No Firebase Admin private key or service-account credential is included.

Set `PUBLIC_BASE_URL` to the absolute public application origin, without a trailing slash. This is used as Google's credential POST URL and Firebase's request URI. For local use, the default is `http://localhost:3000`.

You can override the configured Google client ID at runtime with `GOOGLE_CLIENT_ID`.

## Run with Docker

Build:

```bash
docker build -t youthrive .
```

Run locally:

```bash
docker run --rm -p 3000:3000 \
  -e PUBLIC_BASE_URL=http://localhost:3000 \
  youthrive
```

For deployment, set `PUBLIC_BASE_URL` to the HTTPS origin assigned to the application:

```bash
docker run --rm -p 3000:3000 \
  -e PUBLIC_BASE_URL=https://your-domain.example \
  youthrive
```

Open the matching origin in a browser and choose **Continue with Google**.

The session files are stored under `/tmp/youthrive-sessions` with directory mode 0700 and file mode 0600. They are intentionally ephemeral; restarting the container signs users out.

## Project structure

| File | Responsibility |
|---|---|
| `server.gsve` | Firebase initialization, Google credential exchange, CSRF validation, per-browser sessions, token refresh, routing, authorization, logout, and HTTP server |
| `firebase/firebase.gsve` | Firebase REST package, including stateless Google sign-in and refresh-token exchange methods |
| `firebase/package.json` | Firebase package entry point and native module dependencies |
| `index.html` | Google sign-in page template; no application authentication logic |
| `home.html` | Protected member home template |
| `style.css` | Presentation only |
| `app-test.gsve` | Firebase package and project configuration tests |
| `server-request-test.gsve` | Real HTTP tests for login rendering, protected-route redirect, CSRF rejection, logout, and 404 |
| `vm-test.gsve` | Core language and bytecode VM smoke test |
| `server-module-test.gsve` | Native server module loading and route registration |
| `module-integration-test.gsve` | Native filesystem, construct, compute, and server integration |
| `Dockerfile` | Runtime installation, module setup, and build-time test execution |
| `start.sh` | Starts the GSVE server program |

HTML files are templates only. GSVE owns the application logic. The Google Identity Services library is loaded from Google's official endpoint to display the provider button and submit the returned credential; there is no custom browser-side authentication implementation.

## Tests

The Docker build runs the VM test, server module test, Firebase configuration test, native module integration test, and real loopback HTTP tests. The HTTP test intentionally checks rejection of a missing/invalid Google CSRF pair; it does not pretend to validate a real Google account without an actual browser-issued credential.

To run the HTTP test manually while the app is listening on port 3000:

```bash
greenServeFE server-request-test.gsve
```

## Runtime modules

The Docker image installs greenServeFE 1.1.0, server 1.0.8, gs_compute 1.0.4, construct 1.0.1, filesystem 1.0.1, gs_json 1.0.0, and system 1.0.0. The Firebase GSVE package is copied into the runtime module directory as source; it does not require a native C build.

No core language or native module ABI changes are made by this application.

## License

MIT
