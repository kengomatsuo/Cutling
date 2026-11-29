#!/bin/bash
# SF6: the corpus's three messages through the real model on this Mac (needs Apple Intelligence on), and a check that no source file
# refers to Private Cloud Compute. Prints what the model said; fails when a message gives no name or the word is found.
set -euo pipefail
cd "$(dirname "$0")"
if grep -rn "PrivateCloudCompute" ../../Cutling ../../CutlingKeyboard ../../CutlingShare ../../CutlingAction --include='*.swift' | grep -v "^\S*:[0-9]*:\s*//" ; then echo "FAIL Private Cloud Compute referenced"; exit 1; fi
out=$(mktemp -d)
swiftc -o "$out/name-tests" ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift ../../Cutling/FillInFinder.swift ../../Cutling/FillInNameModel.swift main.swift
"$out/name-tests"
