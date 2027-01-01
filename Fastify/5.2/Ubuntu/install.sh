#!/bin/bash -e

# Used by the sourced script
# shellcheck disable=SC2034
{
serverTitle="Fastify"
# Fastify 5 needs Node.js 20, running TypeScript without a build step 22.18
serverNodeVersion="22.18"
serverPackages="'dependencies.fastify=~5.2.2'"
serverDemoPackages="'dependencies[@fastify/formbody]=^8.0.2'"
serverPath="${cosysesPath}/Fastify"
frameworkName="fastify"
frameworkOutdated="Fastify 5.2"
}

source "${cosysesPath}/Node.js/server-base.sh"
