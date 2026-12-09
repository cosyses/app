#!/bin/bash -e

# Rector is installed with Composer, PHP and Composer have to be installed first. Rector 2.8 allows PHPStan 2.4, but
# fails with it on every class with a @phpstan-type tag ("array_values(): Argument #1 ($array) must be of type array,
# null given" in PhpDocNodeResolver), so PHPStan is held back at 2.3.
cosyses --applicationName Composer --applicationScript tool.sh --packageName rector/rector --packageVersion "~2.8.0" \
  --dependencies "phpstan/phpstan:~2.3.0"
