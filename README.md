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

The app and FusionAuth both run over TLS at `app.lattejava.test` and `auth.lattejava.test`, with certificates from
[mkcert](https://github.com/FiloSottile/mkcert). You also need Java 25, Docker, a local PostgreSQL, and a FusionAuth
license key: the kickstart uses licensed features (WebAuthn, the theme footer setting, advanced registration forms)
and stops partway through without one.

### One-time setup

Run these from the root of the project.

1. Install mkcert:

   ```bash
   brew install mkcert nss
   ```

2. Point the local names at your machine. This needs your password, so an agent cannot run it for you:

   ```bash
   sudo sh -c 'echo "127.0.0.1 app.lattejava.test auth.lattejava.test" >> /etc/hosts'
   ```

3. Run the setup script. It installs the mkcert root CA into the system, Firefox and Java trust stores, creates the
   certificates in `keys` and `src/main/fusionauth/certs`, and creates `src/main/fusionauth/.env`. It is safe to run
   again, and you need to after installing a new JDK, since each JDK has its own trust store.

   ```bash
   src/main/fusionauth/setup.sh
   ```

4. Set `FUSIONAUTH_APP_LICENSE_KEY` in `src/main/fusionauth/.env` to your license key.

`src/main/fusionauth/check-hosts.sh` checks step 2 by itself. When a name is missing it prints the command that adds
it and exits with 1. `latte check-hosts` runs it, and `latte run` and `latte test` depend on that target, so they
stop before doing anything else when a name is missing. `setup.sh` runs it as well.

### Starting everything

Start FusionAuth. MailCatcher captures every email FusionAuth sends at http://localhost:1080. Leave off
`--profile mailcatcher` if something else already uses port 1025 or 1080.

```bash
cd src/main/fusionauth
docker compose --profile mailcatcher up -d
```

The kickstart runs only against an empty database. If it fails, the log says why. Fix it, then start over with
`down -v`, which deletes the FusionAuth database:

```bash
docker compose logs fusionauth | grep -A20 KickstartRunner
docker compose --profile mailcatcher down -v
```

Back in the root of the project, check that FusionAuth serves TLS. This prints JSON:

```bash
curl https://auth.lattejava.test:9413/.well-known/openid-configuration
```

Start MinIO and run the tests:

```bash
latte minio
latte clean test
```

Create the app database and start the app at https://app.lattejava.test:8443:

```bash
latte main-database
latte clean run
```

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
