#!/bin/bash -e

# Sinatra 4.2 itself runs with Ruby 2.7.8, the current Puma and pg need a newer one
sinatraVersion="4.2"
sinatraRubyVersion="3.2"

source "${cosysesPath}/Sinatra/install-base.sh"
