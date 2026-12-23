# Limen Mono

A monospaced font for reading and code. It is a modified version of
[Iosevka](https://github.com/be5invis/Iosevka), and is licensed under the SIL
Open Font License 1.1 (OFL.md), separately from the app. Keep OFL.md beside
the fonts wherever they ship.

Build: check out Iosevka at 81f991a8e4bae8c973f070dc3c4e593df0b195ea, run `npm ci`, copy
private-build-plans.toml into it, then `npm run build -- ttf-unhinted::LimenMono`.
The shipped files were then trimmed with fontTools:

    pyftsubset IN.ttf --unicodes='*' --layout-features='ccmp,mark,mkmk,locl' --name-IDs='*' --notdef-outline --no-hinting --drop-tables+=meta --output-file=OUT.ttf
