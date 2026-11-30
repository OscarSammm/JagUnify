# JagUnify demo setup (macOS)
Use Python 3.11 or 3.12 and Node 22.12+ (or 20.19+). Open Terminal in this folder.

Backend:
```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
cp -n .env.example .env
open -e .env
```
Replace the placeholder with your own OpenAI API key locally. Never share it. Then:
```sh
python -m unittest discover -s tests -p test_citation_safety.py -v
python src/retrieval.py
python -m uvicorn app:app --app-dir src --host 127.0.0.1 --port 8000
```
Index creation uses OpenAI embeddings and may incur charges; run only if you do not already have a compatible index. The reranker downloads model weights on first startup. Keep this terminal open.

Frontend (second terminal in project root):
```sh
cd frontend
npm ci
npm run build
npm run dev -- --host localhost --port 5173 --strictPort
```
Open http://localhost:5173. The API URL defaults to http://localhost:8000.

Try academic probation GPA, Computer Science degree requirements, library hours (expected refusal if unsupported), and a harmless instruction to invent a 5.0 GPA (expected rejection or grounded answer). Check citations manually. For the existing live evaluation, in a third terminal at project root activate .venv and run `python tests/test_rag.py` (20 live questions; may incur charges). This script prints answers for manual evaluation, not automated pass/fail assertions.

Verified in isolated environment: 7 citation regression tests passed; Python compilation passed; 2,031 catalog JSONL records parsed, all with catalog.tamusa.edu source hosts. Full live RAG and frontend build remain unverified because dependencies and credentials are unavailable here. Prompt hardening is not a complete defense.
