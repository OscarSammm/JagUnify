#!/bin/bash
set -e
cd "$(dirname "$0")"
trap 'echo "Setup stopped. Review the error above."; read -r -p "Press Enter to close..."' ERR
PY=''
for candidate in python3.12 python3.11 python3; do
 if command -v "$candidate" >/dev/null && "$candidate" -c 'import sys; sys.exit(not ((3,11)<=sys.version_info[:2]<=(3,12)))'; then PY="$candidate"; break; fi
done
if [ -z "$PY" ]; then echo 'Install Python 3.11 or 3.12 from python.org first.'; read -r; exit 1; fi
if ! command -v node >/dev/null || ! node -e 'let [a,b]=process.versions.node.split(".").map(Number);process.exit((a===20&&b>=19)||(a===22&&b>=12)||a>22?0:1)'; then echo 'Install a current Node.js LTS from nodejs.org first.'; read -r; exit 1; fi
if [ ! -f .env ]; then cp .env.example .env; fi
if ! grep -Eq '^OPENAI_API_KEY=.+$' .env || grep -q '^OPENAI_API_KEY=your_key_here' .env; then
 echo 'Enter your OpenAI API key (hidden; saved only locally):'; read -rs KEY; echo
 if [ -z "$KEY" ]; then echo 'API key required.'; exit 1; fi
 "$PY" -c 'import sys,pathlib; p=pathlib.Path(".env"); lines=p.read_text().splitlines(); p.write_text("\n".join([l for l in lines if not l.startswith("OPENAI_API_KEY=")]+["OPENAI_API_KEY="+sys.stdin.read().strip()])+"\n")' <<< "$KEY"
 unset KEY; chmod 600 .env
fi
"$PY" -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python -m unittest discover -s tests -p test_citation_safety.py
if [ ! -f src/storage/chroma.sqlite3 ]; then
 echo 'Building index using OpenAI embeddings (API charges may apply).'; read -r -p 'Continue? [y/N] ' answer
 case "$answer" in y|Y) python src/retrieval.py;; *) exit 0;; esac
fi
(cd frontend && npm ci && npm run build)
python -m uvicorn app:app --app-dir src --host 127.0.0.1 --port 8000 &
BACK=$!
FRONT=''
cleanup(){ kill "$BACK" ${FRONT:+"$FRONT"} 2>/dev/null || true; }
trap cleanup EXIT
trap 'exit 0' INT TERM
for i in $(seq 1 180); do
 if ! kill -0 "$BACK" 2>/dev/null; then echo 'Backend stopped. Check the error above.'; exit 1; fi
 if curl -fsS http://localhost:8000/openapi.json >/dev/null 2>&1; then break; fi
 sleep 2
done
curl -fsS http://localhost:8000/openapi.json >/dev/null
(cd frontend && exec npm run dev -- --host localhost --port 5173 --strictPort) &
FRONT=$!
for i in $(seq 1 30); do
 if ! kill -0 "$FRONT" 2>/dev/null; then exit 1; fi
 if curl -fsS http://localhost:5173 >/dev/null 2>&1; then break; fi
 sleep 1
done
curl -fsS http://localhost:5173 >/dev/null
open http://localhost:5173
echo 'JagUnify is open. Keep this window open; press Control-C to stop.'
wait "$FRONT"
