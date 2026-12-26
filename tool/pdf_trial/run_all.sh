#!/bin/bash
# Reads all test files at the same time, and shows the results in order.
cd "$(dirname "$0")"
D=${DART:-dart}; T=../../test_files; O=.dart_tool/results
# The repository doesn't have the names of patterns that belong to others.
# Finds the real file of a name such as "Chart D".
f(){ local n; n=$(sed -n "s/^ *\"$1\": \"\(.*\)\",*\r*$/\1/p" $T/names.json); echo "$T/${n:-$1}"; }
mkdir -p $O; rm -f $O/*.txt
# Building takes 10 seconds, so only when something changed.
if [ -n "$(find bin lib ../../packages/*/lib pubspec.lock -newer .dart_tool/built 2>/dev/null || echo new)" ]; then
$D build cli -t bin/read.dart -o .dart_tool/read >$O/build.log 2>&1 || { tail -5 $O/build.log; exit 1; }
touch .dart_tool/built
fi
R=$(find .dart_tool/read -name 'read.exe' | head -1)
# The program looks for the PDF library on the path.
export PATH="$PWD/$(dirname "$R")/../lib:$PATH"
r(){ local n=$1; shift; timeout 100 "$R" "$@" >$O/$n.txt 2>&1 & }
r 1 "$(f "Chart C").pdf" 2 2
r 2 "$(f "Chart C").pdf" 3 3
r 3 "$(f Вишивка).pdf" 1 6
r 4 "$(f "Chart D").pdf" 1 4
r 5 "$T/other programs/floral-teacup_pattern_keeper.pdf" 1 2 "$T/other programs/floral-teacup.oxs"
wait
r 6 "$T/other programs/piggies.color.pdf" 2 7 "$T/other programs/Piggies.oxs"
r 7 "$T/other programs/piggies.monochrome.pdf" 2 7 "$T/other programs/Piggies.oxs"
r 8 "$T/stitches test.pdf" 6 9 "$T/stitches test.oxs"
r 9 "$(f chart_a).pdf" 10 89 "$(f chart_a).oxs"
wait
# Practice files from the StitchHaven project: STITCHHAVEN=…/fixtures/free
S=${STITCHHAVEN:-none}
if [ -d "$S" ]; then
r a "$S/type-a.pdf" 1 2
r b "$S/type-c-framed.pdf" 1 1
r c "$S/type-c-overlay.pdf" 2 2
r d "$S/type-e.pdf" 1 6
fi
# Free charts from magazines and shops.
i=e; for f in "$T/free charts"/*.pdf; do
[ -f "$f" ] && r $i "$f" 1 6; i=$(echo $i | tr 'e-x' 'f-y'); done
wait
cat $O/?.txt
