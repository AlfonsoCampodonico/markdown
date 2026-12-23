#!/bin/sh
# Every module's tests, a few at a time: sh mac/test.sh [LIMEN]
cd "$(dirname "$0")/.."
limen=${1:-limen}
export limen
grep -l '^test ' md/*.lmn page/*.lmn app/*.lmn | xargs -P 3 -I{} sh -c 'o=$("$limen" test {} 2>&1); s=$?; printf "== %s\n%s\n" {} "$o"; exit $s'
