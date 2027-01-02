#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# Builds the system of SPEC §13.3 in this folder. VESTRAC: the compiler to try.
cd "$(dirname "$0")" || exit 1
vestrac=${VESTRAC:-../../../.toolchain/v}
out=$(mktemp -d); bad=0
for t in vectraos-aarch64 vectraos-x86_64; do
    for p in root mathlib app; do
        "$vestrac" build --package $p --target $t -o "$out/$p-$t" --message-format short || { echo "FAILED: $p for $t"; bad=1; }
    done
done
ls -l "$out"; exit $bad
