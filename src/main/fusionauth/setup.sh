#!/bin/sh
# One-time local setup: the mkcert root CA, the TLS certificates for the app and FusionAuth, and the .env file. Safe to
# run again.
set -e
cd "$(dirname "$0")"

if ! command -v mkcert >/dev/null 2>&1; then
  echo "mkcert is not installed. Run: brew install mkcert nss" >&2
  exit 1
fi

# Installs the root CA into the system, Firefox (nss) and Java trust stores. The Java store is the one that belongs to
# the `java` on PATH, asked from java itself so version-manager shims and Homebrew's libexec layout both work. An
# unrelated JAVA_HOME in the shell is ignored. The app and the tests call FusionAuth over https, so the JDK they run
# on must trust the root CA.
JAVA_HOME="$(java -XshowSettings:properties -version 2>&1 | sed -n 's/^ *java.home = //p')"
if [ ! -f "$JAVA_HOME/lib/security/cacerts" ]; then
  echo "No Java trust store at [$JAVA_HOME/lib/security/cacerts]." >&2
  exit 1
fi
export JAVA_HOME
echo "Java trust store: [$JAVA_HOME]"
mkcert -install

# Main reads the app's certificate from keys/ in the project root. FusionAuth reads its own from certs/.
mkdir -p ../../../keys
mkcert -cert-file ../../../keys/app.lattejava.test.pem -key-file ../../../keys/app.lattejava.test-key.pem app.lattejava.test
mkcert -cert-file certs/auth.lattejava.test.pem -key-file certs/auth.lattejava.test-key.pem auth.lattejava.test

if [ -f .env ]; then
  echo ".env already exists, leaving it alone."
else
  cp .env.template .env
  echo "Created .env from .env.template. Set FUSIONAUTH_APP_LICENSE_KEY in it before starting FusionAuth."
fi

./check-hosts.sh
