#!/bin/bash -e

# Quarkus 4.0 needs Java 21 or newer, its generator creates projects for these versions
quarkusVersion="4.0"
quarkusJavaVersions="21 25"

source "${cosysesPath}/Quarkus/install-base.sh"
