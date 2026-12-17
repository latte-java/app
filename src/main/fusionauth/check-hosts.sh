#!/bin/sh
# Checks that the local names resolve to this machine. Prints the command that adds the missing ones and exits 1 if
# any is missing. `setup.sh`, `latte run` and `latte test` all run it. `--names` prints the names.
NAMES="app.lattejava.test auth.lattejava.test"

if [ "$1" = "--names" ]; then
  echo "$NAMES"
  exit 0
fi

# Asks the system resolver, so a wildcard DNS setup such as dnsmasq passes as well as /etc/hosts does.
resolves() {
  if command -v dscacheutil >/dev/null 2>&1; then
    dscacheutil -q host -a name "$1" | grep -q "^ip_address: 127\.0\.0\.1$"
  elif command -v getent >/dev/null 2>&1; then
    getent hosts "$1" | grep -q "^127\.0\.0\.1[[:space:]]"
  else
    grep -Eq "^127\.0\.0\.1[[:space:]]([^#]*[[:space:]])?$1([[:space:]]|$)" /etc/hosts
  fi
}

missing=""
for name in $NAMES; do
  if ! resolves "$name"; then
    missing="$missing $name"
  fi
done

if [ -n "$missing" ]; then
  echo "These local names do not resolve to 127.0.0.1:$missing" >&2
  echo "Add them to /etc/hosts with this command. It asks for your password, so a person has to run it:" >&2
  echo "" >&2
  echo "  sudo sh -c 'echo \"127.0.0.1$missing\" >> /etc/hosts'" >&2
  echo "" >&2
  exit 1
fi
