#!/bin/bash -e

# Lets the development server of an older Vite answer the host names of .env, called by vite-base.sh as the project user:
#   allowed-hosts.sh <vite.config.ts of a new project, created if it does not exist>

configFile="${1}"

if [[ ! -f "${configFile}" ]]; then
  printf "import { defineConfig } from 'vite'\n\n// https://vitejs.dev/config/\nexport default defineConfig({\n})\n" > "${configFile}"
fi

setting="  server: {\\n    // Host names of .env, besides localhost\\n"
setting+="    allowedHosts: process.env.__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS?.split(',') ?? [],\\n  },"
sed -i "s#^export default defineConfig({\$#&\\n${setting}#" "${configFile}"

if ! grep -q "allowedHosts" "${configFile}"; then
  >&2 echo "The template of Vite has an unexpected ${configFile}"
  exit 1
fi
