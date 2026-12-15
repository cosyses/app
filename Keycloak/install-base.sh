#!/bin/bash -e

# Installs the official Keycloak archive, checked against its SHA-256, to /opt/keycloak/<version>, owned by the system
# user keycloak, and links it to /opt/keycloak/current. Distribution-independent (needs curl, tar, sha256sum); Keycloak
# itself needs a Java runtime. Set by the version's wrapper: keycloakVersion (the full release, e.g. 26.8.3),
# keycloakChecksum.

if [[ -z "${keycloakVersion}" ]] || [[ -z "${keycloakChecksum}" ]]; then
  >&2 echo "No Keycloak version and checksum set!"
  exit 1
fi

if ! command -v java >/dev/null 2>&1; then
  >&2 echo "Keycloak needs Java, install it first (e.g. cosyses Java 25)"
  exit 1
fi

keycloakPath="/opt/keycloak/${keycloakVersion}"

if ! id keycloak >/dev/null 2>&1; then
  echo "Creating user: keycloak"
  useradd --system --user-group --home-dir /opt/keycloak --shell /usr/sbin/nologin keycloak
fi

if [[ -x "${keycloakPath}/bin/kc.sh" ]]; then
  echo "Keycloak ${keycloakVersion} already installed"
else
  keycloakFile=$(mktemp)
  echo "Downloading Keycloak ${keycloakVersion}"
  curl -Lsf "https://github.com/keycloak/keycloak/releases/download/${keycloakVersion}/keycloak-${keycloakVersion}.tar.gz" -o "${keycloakFile}"
  echo "Verifying checksum of: keycloak-${keycloakVersion}.tar.gz"
  echo "${keycloakChecksum}  ${keycloakFile}" | sha256sum --check --strict

  echo "Installing Keycloak ${keycloakVersion}"
  mkdir -p "${keycloakPath}"
  tar -C "${keycloakPath}" --strip-components=1 -xzf "${keycloakFile}"
  rm -f "${keycloakFile}"
fi

chown -R keycloak:keycloak "${keycloakPath}"
ln -sfn "${keycloakPath}" /opt/keycloak/current
"${keycloakPath}/bin/kc.sh" --version
chown -R keycloak:keycloak "${keycloakPath}"
