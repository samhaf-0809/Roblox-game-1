export PYTHONIOENCODING=utf8 PYTHONUTF8=1
set -e; py push.py $1 $2 $3 $4 $5; py mcp.py c_push.json | tail -n +2; py mcp.py c2.json | tail -1
