#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -O -o "$out/thumbnail-cost" main.swift
"$out/thumbnail-cost"
