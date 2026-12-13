#!/bin/sh
# Standalone bundles must ship the same SQLite adapter and contract suite.
set -eu
cd "$(dirname "$0")/../kits"
for file in repository.lua repository.lua.md repository_test.lua repository_test.lua.md; do
  cmp "sn.wp-preview/md/$file" "sn.wp-edge/md/$file"
done
