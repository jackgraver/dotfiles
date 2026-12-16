#!/usr/bin/env bash
# Animations must use Motion values (see MOTION.md), not bare numbers.
cd "$(dirname "$0")/.." || exit 1
hits=$(grep -nE '(duration|spring|damping|epsilon|overshoot): *[0-9]' --include=*.qml -r . | grep -v '^\./Motion\.qml:')
if [ -n "$hits" ]; then
    echo "bare motion numbers (use a Motion value, see MOTION.md):"
    echo "$hits"
    exit 1
fi
echo "motion values ok"
