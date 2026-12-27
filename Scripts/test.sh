#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/cache
for test in ColdStart Flight; do
    source="$test"
    if [[ "$test" = Flight ]]; then source=Motion; fi
    swiftc -module-cache-path .build/cache "Tests/${test}Tests.swift" "Sources/Launch/$source.swift" -o ".build/$test-tests"
    ".build/$test-tests"
done
