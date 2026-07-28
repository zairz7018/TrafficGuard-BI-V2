# TrafficGuard-BI

An integrated platform for automatic traffic violation detection, automatic
licence plate recognition (ANPR), and black spot analysis from urban video
streams.

## Repository Structure

- **[back-end/](back-end/)** — FastAPI + PostgreSQL + computer vision pipeline
  (YOLOv8s, ByteTrack, homography speed estimation, HSV red-light detection,
  ANPR via a fine-tuned YOLO plate detector + `fast-plate-ocr`)
- **[front-end/](front-end/)** — Flutter mobile application for field agents
  and decision-makers
- **[article/](article/)** — Research article describing the platform

## Technology Stack

| Layer | Technology |
|-------|-----------|
| Vehicle detection | YOLOv8s |
| Tracking | ByteTrack |
| Speed estimation | Perspective homography |
| Red light detection | HSV colour space analysis |
| ANPR | Fine-tuned YOLO + `fast-plate-ocr` (ONNX) |
| Backend | FastAPI, SQLAlchemy, JWT |
| Database | PostgreSQL |
| BI dashboard | Apache Superset (embedded) |
| Mobile | Flutter (Riverpod, go_router, Dio) |

## Quick Start

See [back-end/README.md](back-end/README.md) for full backend details and
[front-end/README.md](front-end/README.md) for the mobile app.

### Backend

```bash
cd back-end
cp .env.example .env          # fill in real values — see comments in the file
pip install -r requirements.txt
python download_models.py     # fetch/check ML model weights (see script docstring)
python seed_admin.py          # create the first admin account (interactive)
uvicorn app.main:app --reload
```

Or via Docker:

```bash
cd back-end
cp .env.example .env
docker compose up --build
```

### Frontend

```bash
cd front-end
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Project Status & Documentation

This project has been through an initial security/correctness audit. Before
deploying this anywhere beyond `localhost`, read:

- **[AUDIT_REPORT.md](AUDIT_REPORT.md)** — full engineering audit (structure,
  code quality, architecture, performance, security, database, testing,
  documentation, dependencies, deployment)
- **[FIX_PHASE1_REPORT.md](FIX_PHASE1_REPORT.md)** — the critical security and
  correctness fixes already applied, and the manual actions (credential
  rotation, git history cleanup) that still need to be done by hand
- **[ORGANIZATION_REPORT.md](ORGANIZATION_REPORT.md)** — how this repository
  was reorganized for its first GitHub push, and what's still open

## Authors

ZAIR Zakarya, KADRAOUI Morad — supervised by OMAR Boutkhoum
Chouaib Doukkali University, El Jadida, Morocco

## License

MIT
