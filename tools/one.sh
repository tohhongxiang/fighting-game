# usage: one.sh <test file> <test name>  — runs one test
G=$(ls ~/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/*console*.exe)
n=$(python -c "
import re,sys
s=open(sys.argv[1],encoding='utf-8').read()
l=re.search(r'var tests: Array\[Callable\] = \[(.*?)\]',s).group(1).split(', ')
print(l.index(sys.argv[2]))" "$1" "$2")
"$G" --headless --path . -s "$1" -- $n 9999 2>&1 | grep -v '^Godot\|^$\|ObjectDB\|at: \|resources still'
