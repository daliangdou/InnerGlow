#!/bin/zsh
set -eu
cd "$(dirname "$0")"
mkdir -p build
flags=(-swift-version 5 -target arm64-apple-macos14.4 -warnings-as-errors)
swiftc "${flags[@]}" Sources/Policy.swift Tests/PolicyTests.swift -o build/policy-test
./build/policy-test
swiftc "${flags[@]}" Sources/{Policy,Display,DisplayActivity,Inactivity,Player,Aerials}.swift Tests/IdleTests.swift -o build/idle-test
./build/idle-test
swiftc "${flags[@]}" Sources/DisplayActivity.swift Tests/DisplayActivityTests.swift -o build/activity-test
./build/activity-test
swiftc "${flags[@]}" -typecheck Sources/*.swift
