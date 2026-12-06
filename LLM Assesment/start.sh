#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$REPO_DIR"

# The application currently lives in "LLM Assesment/" inside the repository.
# Also support a future layout where backend/ and frontend/ are at the root.
if [[ ! -d "$PROJECT_DIR/backend" && -d "$REPO_DIR/LLM Assesment/backend" ]]; then
  PROJECT_DIR="$REPO_DIR/LLM Assesment"
fi

BACKEND_DIR="$PROJECT_DIR/backend"
FRONTEND_DIR="$PROJECT_DIR/frontend"
VENV_PYTHON="$BACKEND_DIR/venv/bin/python"

if [[ ! -x "$VENV_PYTHON" ]]; then
  echo "Backend virtual environment not found."
  echo "Create it with:"
  echo "  cd \"$BACKEND_DIR\" && python -m venv venv && venv/bin/pip install -r requirements.txt"
  exit 1
fi

if ! command -v npm >/dev/null 2>&1; then
  echo "npm was not found. Install Node.js 18+ and try again."
  exit 1
fi

if [[ ! -d "$FRONTEND_DIR/node_modules" ]]; then
  echo "Frontend dependencies are missing. Installing them..."
  (cd "$FRONTEND_DIR" && npm install)
fi

BACKEND_PID=""
FRONTEND_PID=""

cleanup() {
  echo
  echo "Stopping LLM Assessment Agent..."
  [[ -n "$BACKEND_PID" ]] && kill "$BACKEND_PID" 2>/dev/null || true
  [[ -n "$FRONTEND_PID" ]] && kill "$FRONTEND_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

echo "Starting FastAPI backend..."
(cd "$BACKEND_DIR" && "$VENV_PYTHON" -m uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload) &
BACKEND_PID=$!

echo "Starting Next.js frontend..."
(cd "$FRONTEND_DIR" && npm run dev) &
FRONTEND_PID=$!

echo
echo "Backend:  http://localhost:8000"
echo "API docs: http://localhost:8000/docs"
echo "Frontend: http://localhost:3000"
echo "Press Ctrl+C to stop both servers."

wait
