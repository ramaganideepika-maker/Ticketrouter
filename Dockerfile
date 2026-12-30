
FROM python:3.11-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

COPY requirements-serve.txt .

RUN pip install --no-cache-dir -r requirements-serve.txt

RUN pip install --no-cache-dir \
    torch --index-url https://download.pytorch.org/whl/cpu

COPY app/ ./app/
COPY src/ ./src/

# Download the production model from the GitHub release
RUN python - <<'PY'
from io import BytesIO
from pathlib import Path
from urllib.request import urlopen
from zipfile import ZipFile

url = "https://github.com/ramaganideepika-maker/Ticketrouter/releases/download/model-v1.0.0/ticketrouter-model-v1.zip"

model_dir = Path("/app/models")
model_dir.mkdir(parents=True, exist_ok=True)

with urlopen(url, timeout=180) as response:
    archive_data = response.read()

with ZipFile(BytesIO(archive_data)) as archive:
    for item in archive.infolist():
        if not item.is_dir():
            filename = Path(item.filename).name
            (model_dir / filename).write_bytes(archive.read(item))

required = ["config.json", "model.pt", "featurizer.json"]
missing = [name for name in required if not (model_dir / name).exists()]

if missing:
    raise RuntimeError(f"Missing model files: {missing}")

print("Production model downloaded successfully.")
PY

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
