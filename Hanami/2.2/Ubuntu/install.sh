#!/bin/bash -e

# Hanami 2.2 itself runs with Ruby 3.1, the current Puma and pg need a newer one
hanamiVersion="2.2"
hanamiRubyVersion="3.2"

source "${cosysesPath}/Hanami/install-base.sh"
