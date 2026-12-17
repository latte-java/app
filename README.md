# Latte Java — Repository Management App

The web app users sign in to in order to create groups and publish artifacts to the Latte Java
repository. It doubles as the **reference application** for the Latte framework, exercising the
sibling `web` (routing, middleware, OIDC + token API auth, JTE templating), `http`, and `jwt`
modules, and integrating with the `cli`.

## What it demonstrates

- **Routing & middleware** — prefix-grouped routes, OIDC session auth for the browser UI, and
  bearer-token auth for a JSON API (`web`'s `apiAuthenticated`/`apiAuthorized`).
- **Server-side rendering** — JTE 3 templates with a component library, styled with Tailwind v4.
- **Identity** — FusionAuth via OpenID Connect (plus a "Sign in with GitHub" identity provider).
- **Data & storage** — PostgreSQL via jOOQ for groups/memberships (local Postgres for dev/tests,
  PlanetScale in production), and an S3-compatible object store (Cloudflare R2 in production, MinIO
  for tests) with presigned-URL artifact publishing.

## Tech stack

- **Java 25** (JPMS modules) — see `.javaversion`.
- **Latte build tool** — `project.latte`, not Maven/Gradle.
- JTE 3 · Tailwind v4 · FusionAuth · PostgreSQL + jOOQ · R2 / MinIO.

## Quick start

```bash
latte build         # compile + jar
latte run           # run the server on http://localhost:8080  (main: org.lattejava.app.Main)
latte test          # run the test suite (depends on build)
latte main-database # create/recreate the local Postgres app databases (empty; the app migrates on startup)
latte test-database # create/recreate the local Postgres app_test databases (empty; the app migrates on startup)
latte minio         # start a local MinIO container for S3 tests
latte tailwind      # rebuild CSS from src/main/css/app.css on template changes
```

## Running locally

The app and FusionAuth both run over TLS on `.test` hostnames. You need:

- Java 25 through `javaenv`
- Docker
- PostgreSQL
- `mkcert`
- A FusionAuth license key. The kickstart uses licensed features (WebAuthn, the theme footer setting, advanced registration forms) and stops partway through without one.

Run every command from the root of the project.

1. Add the hostnames to `/etc/hosts`:

   ```text
   127.0.0.1       app.lattejava.test auth.lattejava.test
   ```

2. Create the certificates. `mkcert -install` also adds its CA to the JDK's trust store, which the app needs to call FusionAuth over TLS. mkcert finds the JDK through `JAVA_HOME` and fails if it doesn't point at a real JDK home, so set it from `javaenv`:

   ```bash
   export JAVA_HOME="$(javaenv home)"
   mkcert -install
   mkdir -p keys && (cd keys && mkcert app.lattejava.test)
   (cd src/main/fusionauth/certs && mkcert auth.lattejava.test)
   ```

   Each JDK has its own trust store, so run `mkcert -install` again after `javaenv upgrade` or a new JDK install.

3. Create the FusionAuth `.env` and set `FUSIONAUTH_APP_LICENSE_KEY` in it to your license key:

   ```bash
   cp src/main/fusionauth/.env.template src/main/fusionauth/.env
   ```

4. Start FusionAuth:

   ```bash
   (cd src/main/fusionauth && docker compose --profile mailcatcher up -d)
   ```

   MailCatcher only captures FusionAuth's outgoing email (http://localhost:1080). Leave off `--profile mailcatcher` if something else already uses port 1025 or 1080.

   The kickstart runs only against an empty database. If it fails, find the error, fix it, and start over with `down -v`, which deletes the FusionAuth database:

   ```bash
   (cd src/main/fusionauth && docker compose logs fusionauth | grep -A20 KickstartRunner)
   (cd src/main/fusionauth && docker compose --profile mailcatcher down -v)
   ```

5. Check that FusionAuth is up and serving TLS. This should print JSON:

   ```bash
   curl https://auth.lattejava.test:9413/.well-known/openid-configuration
   ```

6. Start MinIO and run the tests:

   ```bash
   latte minio
   latte clean test
   ```

7. Create the app database and start the app:

   ```bash
   latte main-database
   latte clean run
   ```

   The app is at https://app.lattejava.test:8443.

## Project layout

```
src/main/java/org/lattejava/app/
  controller/   HTTP handlers (browser pages + the publish API)
  service/      business logic (singletons; validation in service/validation)
  security/     auth middleware (GroupSecurity, HasRole, PublishAuthorizer)
  db/           jOOQ-backed DatabaseService + generated classes (db/jooq)
  s3/           S3-compatible client + AWS SigV4 signer (R2 / MinIO / AWS)
  model/        immutable domain + view records
  middleware/   exception handlers (HTML for the UI, JSON for the API)
web/            JTE templates, components, and static assets
src/main/fusionauth/   FusionAuth docker-compose + kickstart
src/main/resources/db/   SQL migrations (<semver>.sql), applied by the app on startup
src/main/sql/   one-off scripts (versions-table bootstrap for pre-migration databases)
docs/           design specs (docs/design) and implementation plans (docs/implementation)
```

## Documentation

- [`CLAUDE.md`](CLAUDE.md) — architecture, conventions, and complete local setup.
- [`docs/design/`](docs/design) — design specs (e.g. the publish API).
- [`docs/implementation/`](docs/implementation) — implementation plans.

## License

MIT — see [`LICENSE`](LICENSE).
