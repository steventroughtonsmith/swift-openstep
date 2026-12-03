#!/bin/bash
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

if test -z "${LLVM_BIN:-}"; then
	if command -v llvm-mc >/dev/null 2>&1; then
		LLVM_BIN=$(dirname "$(command -v llvm-mc)")
	elif command -v brew >/dev/null 2>&1; then
		LLVM_BIN="$(brew --prefix llvm)/bin"
	else
		echo 'Set LLVM_BIN to an LLVM installation containing llc, llvm-mc, and llvm-nm.' >&2
		return 1
	fi
fi
export LLVM_BIN
