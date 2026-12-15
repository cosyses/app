#!/bin/bash -e

# Installs the official Jaeger release binary (amd64, arm64), checked against its SHA-256, to /usr/local/bin and writes
# the start script /usr/local/bin/jaeger-start (all-in-one with storage in memory, Jaeger's built-in configuration).
# Distribution-independent (needs curl, tar, sha256sum). Set by the version's wrapper: jaegerVersion (the full release,
# e.g. 2.23.0), jaegerChecksumAmd64, jaegerChecksumArm64; bindAddress is the wrapper's option.

if [[ -z "${jaegerVersion}" ]] || [[ -z "${jaegerChecksumAmd64}" ]] || [[ -z "${jaegerChecksumArm64}" ]]; then
  >&2 echo "No Jaeger version and checksums set!"
  exit 1
fi

case "$(uname -m)" in
  x86_64) jaegerPlatform="linux-amd64"; jaegerChecksum="${jaegerChecksumAmd64}" ;;
  aarch64) jaegerPlatform="linux-arm64"; jaegerChecksum="${jaegerChecksumArm64}" ;;
  *)
    >&2 echo "Unsupported architecture: $(uname -m)"
    exit 1
    ;;
esac

if [[ -z "${bindAddress}" ]]; then
  if [[ -f /.dockerenv ]]; then
    bindAddress="0.0.0.0"
  else
    bindAddress="127.0.0.1"
  fi
fi

jaegerDownloadPath=$(mktemp -d)
jaegerArchive="jaeger-${jaegerVersion}-${jaegerPlatform}.tar.gz"
echo "Downloading Jaeger ${jaegerVersion}"
curl -Lsf "https://github.com/jaegertracing/jaeger/releases/download/v${jaegerVersion}/${jaegerArchive}" -o "${jaegerDownloadPath}/${jaegerArchive}"
echo "Verifying checksum of: ${jaegerArchive}"
echo "${jaegerChecksum}  ${jaegerDownloadPath}/${jaegerArchive}" | sha256sum --check --strict
tar -C "${jaegerDownloadPath}" --strip-components=1 -xzf "${jaegerDownloadPath}/${jaegerArchive}"
install -m 0755 "${jaegerDownloadPath}/jaeger" /usr/local/bin/jaeger
rm -rf "${jaegerDownloadPath}"

echo "Creating start script at: /usr/local/bin/jaeger-start"
cat <<EOF > /usr/local/bin/jaeger-start
#!/usr/bin/env bash
# Written by: cosyses Jaeger
export JAEGER_LISTEN_HOST=$(printf '%q' "${bindAddress}")
exec setpriv --reuid nobody --regid nogroup --clear-groups /usr/local/bin/jaeger "\$@"
EOF
chmod 0755 /usr/local/bin/jaeger-start

if [[ -d /usr/local/lib/start/ ]]; then
  echo "Creating start script at: /usr/local/lib/start/40-jaeger.sh"
  cat <<EOF > /usr/local/lib/start/40-jaeger.sh
#!/usr/bin/env bash
echo "Starting Jaeger"
touch /usr/local/lib/start/container.out
nohup /usr/local/bin/jaeger-start >> /usr/local/lib/start/container.out 2>&1 &
echo "\$!" > /var/run/jaeger.pid
EOF
  chmod +x /usr/local/lib/start/40-jaeger.sh
fi

if [[ -d /usr/local/lib/stop/ ]]; then
  echo "Creating stop script at: /usr/local/lib/stop/40-jaeger.sh"
  cat <<EOF > /usr/local/lib/stop/40-jaeger.sh
#!/usr/bin/env bash
echo "Stopping Jaeger"
if [[ -f /var/run/jaeger.pid ]]; then
  kill -15 "\$(cat /var/run/jaeger.pid)" 2>/dev/null || true
  rm -f /var/run/jaeger.pid
fi
EOF
  chmod +x /usr/local/lib/stop/40-jaeger.sh
fi

jaeger version
