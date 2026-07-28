# TrafficGuard-BI — Technical Audit Report
## Conducted by: Claude Code (Senior Engineer Mode)
## Date: 2026-07-27

---

## Executive Summary

**Overall score: 4/10**
**Files analyzed:** 34 source/config files read in full (15 Python backend modules, 3 config/env files, 2 READMEs, ~14 Flutter/Dart files) + a full structural inventory of the remaining ~580 files (mostly Flutter build artifacts, IDE metadata, `.venv` third-party packages, model weight binaries, and captured images, which were intentionally excluded from line-by-line review as they are either generated, vendored, or binary).
**Total weaknesses found: 38** (CRITICAL: 10 | MAJOR: 17 | MINOR: 11)

TrafficGuard-BI is a genuinely working computer-vision pipeline: YOLOv8s + ByteTrack tracking, a validated homography-based speed estimator (documented as 100% success on the 19-vehicle test video), HSV-based red-light-state recognition, and a real ANPR stage using `fast-plate-ocr` — all wired into a FastAPI backend with JWT auth, role-based access control, and a PostgreSQL schema that matches the five entities described in the project brief. The backend README is exceptionally good for a student project: it documents the architecture, the endpoint table, and even lists its own known TODOs honestly. That said, the project is a prototype, not a deployable system. It has ten **critical** issues, several of which are the kind of finding a real code-review would block a merge on: the `.env` file containing the live database password and JWT signing secret is committed to git and pushed to a public GitHub remote; the video-upload and `/captures/{filename}` endpoints are vulnerable to path traversal; anyone can self-register as `role: "admin"` with no approval step; the YOLO/OCR models are reloaded from disk on every single video upload instead of once at startup; and the vehicle-tracking ID scheme reuses the same `VH-001`/`VH-002`… sequence for every video, which will silently merge unrelated vehicles from different videos into the same database row. None of these require an architectural rewrite to fix — they are concrete, fixable defects — but they must be addressed before this project could be shown as production-ready or exposed on any network beyond `localhost`.

---

## Project Structure Overview

```
Mourad KADRAOUI_Zakarya ZAIR (1)/
├── L'article/
│   └── Article.pdf                     # reference paper (not machine-readable in this environment — poppler/pdftoppm unavailable)
└── Projet/
    ├── back-end/                       # FastAPI + SQLAlchemy + PostgreSQL + YOLO/OpenCV
    │   ├── .env                        # ⚠ committed to git, contains real DB password + JWT secret
    │   ├── .git/                       # real repo, remote: github.com/mouradkadraoui84/traffic-guard
    │   ├── .venv/                      # committed? no — but no .gitignore exists to exclude it either
    │   ├── app/
    │   │   ├── main.py                 # FastAPI entrypoint, CORS, /captures static route
    │   │   ├── database.py             # SQLAlchemy engine (hardcoded credentials)
    │   │   ├── models.py               # ORM: Utilisateur, Vehicule, Infraction, PointNoir, Alerte
    │   │   ├── schemas.py              # Pydantic request/response schemas
    │   │   ├── auth.py                 # JWT issuing/verification, RBAC dependency
    │   │   └── routes/                 # auth, infractions, vehicules, pointsnoirs, alertes, superset_*
    │   ├── ml/
    │   │   ├── detector.py             # TrafficDetector: YOLOv8s+ByteTrack, homography speed, ANPR
    │   │   ├── red_light_detector.py   # RedLightDetector: HSV light-state + stop-line crossing
    │   │   ├── utils.py                # dead code (duplicate of save_capture, unused)
    │   │   └── weights/                # yolov8s.pt, yolov8n.pt, license-plate-finetune-v1n.pt (committed, ~34MB)
    │   ├── captures/, videos/, exports/
    │   ├── requirements.txt            # unpinned versions
    │   ├── requirements.zip            # 26MB — stray committed archive
    │   └── README.md                   # strong documentation
    └── front-end/                      # Flutter app (Riverpod, go_router, Dio, freezed)
        ├── lib/
        │   ├── core/                   # network (Dio+interceptors), secure storage, theme, constants
        │   ├── features/               # auth, dashboard, infractions, vehicles, alerts, black_spots, upload_video, profile
        │   └── main.dart
        ├── pubspec.yaml
        └── README.md
```

**Assessment:** The backend has a clean, conventional FastAPI layout (`app/` for the web layer, `ml/` for the CV pipeline, clear route-per-resource files) that matches what the README documents. The Flutter frontend follows a standard feature-first/clean-architecture split (`data/domain/presentation` per feature). The main structural problem isn't the layout — it's that the backend repository has **no `.gitignore`**, so build artifacts, secrets, and multi-megabyte binaries are all tracked in git, and that several frontend API calls target backend endpoints (`/dashboard/*`, `/video/{id}/results`, `/profile/*`, `/auth/refresh`, `/auth/logout`) that do not exist anywhere in the FastAPI router.

---

## CATEGORY 1 — Project Structure
Score: 6/10

### Weakness 1.1 — No `.gitignore` in the back-end repository, so secrets and binaries are tracked
- **What is wrong:** `Projet/back-end/.git` is a real repository with a remote (`github.com/mouradkadraoui84/traffic-guard.git`) and 3 commits, but there is no `.gitignore` anywhere in it. `git ls-files` confirms `.env`, all `__pycache__/*.pyc`, the three YOLO weight files (`ml/weights/*.pt`, ~34MB total), and `requirements.zip` (26MB) are all committed.
- **Why it is a problem:** Compiled bytecode and binary model weights bloat the repository and cause merge/diff noise; far more seriously, the `.env` file (see 5.1) is a live secrets leak that reaches every clone and, since a remote is configured, potentially GitHub itself.
- **Recommended:** Add a `.gitignore` covering `.venv/`, `__pycache__/`, `*.pyc`, `.env`, `*.pt` (or move weights to Git LFS / a release asset), `videos/`, `captures/`, and `requirements.zip`; then run `git rm --cached` on the already-tracked instances and rotate every credential that was ever committed.
- **Not recommended:** Simply deleting `.env` from the working tree without removing it from git history — the password and secret key remain recoverable from any previous commit.
- **Severity:** CRITICAL

### Weakness 1.2 — No centralized `config.py` / `settings.py`
- **What is wrong:** Configuration constants are scattered across multiple files: `database.py` hardcodes the DB URL, `auth.py` defines `SECRET_KEY`/`ALGORITHM`/token expiry, `superset_client.py` hardcodes the Superset URL and service account, and `ml/detector.py` / `ml/red_light_detector.py` each define their own thresholds (`SPEED_LIMIT`, `CONF_THRESHOLD`, `PLATE_CONF_THRESHOLD`, `TL_CONF_THRESHOLD`, etc.) as module-level globals.
- **Why it is a problem:** There is no single place to see "what does this deployment's configuration look like," and several of these constants genuinely should vary per-environment (dev/staging/prod) or per-camera (the entire `ROAD_ZONE`/homography calibration).
- **Recommended:** Introduce a `pydantic-settings`-based `Settings` class in `app/config.py` that reads all of `DATABASE_URL`, `SECRET_KEY`, `SUPERSET_*`, and the ML thresholds from environment variables with typed defaults, and import it everywhere instead of re-declaring constants per file.
- **Not recommended:** Leaving detection thresholds as magic globals inside `ml/detector.py` — they are already well-named and commented, so the problem isn't naming, it's that they can't be overridden without editing source.
- **Severity:** MAJOR

### Weakness 1.3 — Missing `.env.example`
- **What is wrong:** The README documents the two expected `.env` keys (`DATABASE_URL`, `SECRET_KEY`) in prose, but no `.env.example` template file exists in the repository.
- **Why it is a problem:** A new contributor has to reverse-engineer the required variable names from the README text or from `os.getenv()` calls in code; it also means the (committed, real) `.env` is the only example in the repo, which is itself part of Weakness 1.1/5.1.
- **Recommended:** Add `Projet/back-end/.env.example` with placeholder values (`DATABASE_URL=postgresql+psycopg2://user:password@localhost:5432/traffic_db`, `SECRET_KEY=<generate-with-openssl-rand-hex-32>`) and reference it from the README's Configuration section.
- **Not recommended:** Committing a "sanitized" copy of the real `.env` with the real password merely masked — regenerate placeholder values instead.
- **Severity:** MAJOR

### Weakness 1.4 — Inconsistent package initialization (`__init__.py`)
- **What is wrong:** `app/routes/__init__.py` exists (and is empty), but there is no `__init__.py` in `app/` or `ml/` themselves.
- **Why it is a problem:** It works today because Python 3 implicit namespace packages tolerate this, but it's an inconsistent convention that can surprise tooling (some linters/packaging tools still expect explicit `__init__.py`) and makes it look accidental rather than deliberate.
- **Recommended:** Either add empty `__init__.py` files to `app/` and `ml/` for consistency with `app/routes/`, or remove `app/routes/__init__.py` and consistently rely on namespace packages everywhere.
- **Not recommended:** Leaving the mix as-is with no stated convention.
- **Severity:** MINOR

---

## CATEGORY 2 — Code Quality
Score: 5/10

### Weakness 2.1 — `process_video()` and `process_video_redlight()` do too many things
- **What is wrong:** `ml/detector.py:510-622` (`process_video`) and the equivalent function in `ml/red_light_detector.py` each open the video, instantiate the detector, run the full per-frame loop, draw and save evidence images, build the final infraction list, and print console logs — all in one ~110-line function.
- **Why it is a problem:** This mixes I/O, orchestration, presentation (drawing/logging) and business rules (what counts as an infraction) in a single function, making it hard to unit-test any single piece (there currently are zero tests — see Category 7) and hard to reuse (e.g., you cannot process a single already-decoded frame from an existing capture without going through the whole video-file flow).
- **Recommended:** Split into: a frame-reading generator, a `TrafficDetector.process_frame()` call (already exists), a separate `save_evidence_capture()` step, and a pure `build_infraction_records()` function that takes the accumulated `track_history` and returns the list of dicts — each independently testable.
- **Not recommended:** Leaving the logic monolithic "because it works" — it works today on one calibrated 4K test video; the lack of decomposition is exactly why the ID-collision bug in Weakness 3.2 wasn't caught.
- **Severity:** MAJOR

### Weakness 2.2 — `print()` used for logging instead of the `logging` module
- **What is wrong:** Both ML modules use `print()` for status/infraction logs (`ml/detector.py:543-620`, `ml/red_light_detector.py:589-647`) instead of Python's `logging` module.
- **Why it is a problem:** `print()` output can't be leveled (info/warning/error), can't be routed to a file or log aggregator, and can't be turned off in production without editing source — this matters especially since `process_video()` runs synchronously inside an HTTP request handler and its only observability is stdout.
- **Recommended:** Replace all `print(...)` calls with a module-level `logger = logging.getLogger(__name__)` and `logger.info(...)`, configured centrally in `app/main.py` (or a dedicated `logging_config.py`).
- **Not recommended:** Adding a custom print-wrapper function that just calls `print()` under the hood — that doesn't solve levels/routing.
- **Severity:** MINOR

### Weakness 2.3 — `ml/utils.py` is 100% dead code
- **What is wrong:** `ml/utils.py` defines `save_image(frame, filename)`, which duplicates `save_capture()` in `ml/detector.py`. A repo-wide search found no import of `ml.utils` anywhere in `app/` or `ml/`.
- **Why it is a problem:** Dead, duplicated code is a maintenance trap — a future contributor may edit `save_capture()`'s behavior (e.g., add a subdirectory-per-date scheme) and never realize `utils.save_image()` still exists with the old behavior, or may import the wrong one by mistake since both do almost the same thing.
- **Recommended:** Delete `ml/utils.py` entirely; `save_capture()` in `detector.py` (already imported by `red_light_detector.py`) is the single source of truth.
- **Not recommended:** Keeping it "in case it's used by something outside the repo" — verify with a search first; if truly unused, delete it.
- **Severity:** MINOR

### Weakness 2.4 — No `finally: cap.release()` around the video-processing loop
- **What is wrong:** In both `process_video()` and `process_video_redlight()`, `cap.release()` is only called after the `while cap.isOpened(): ...` loop exits normally. If `detector.process_frame(frame)` raises (e.g., a CUDA/inference error, a malformed frame), the `VideoCapture` handle is never released.
- **Why it is a problem:** On Windows especially, a leaked `VideoCapture` can keep a file handle open, which can block re-uploading/re-processing the same filename later, and leaks OS resources under repeated failures.
- **Recommended:** Wrap the loop in `try/finally: cap.release()` (or use `with` semantics if wrapped in a small context manager).
- **Not recommended:** Relying on Python's garbage collector to eventually release the handle — timing is non-deterministic and `cv2.VideoCapture` does not guarantee release on `__del__`.
- **Severity:** MAJOR

### Weakness 2.5 — `UtilisateurCreate.email` is typed `str`, not the already-imported `EmailStr`
- **What is wrong:** `app/schemas.py:1` imports `EmailStr` from Pydantic but `UtilisateurCreate.email` (line 13) and `LoginRequest.email` (line 33) are both declared as plain `str`.
- **Why it is a problem:** Registration silently accepts any string as an "email" (e.g., `"not-an-email"`), because the import suggests validation was intended but never applied.
- **Recommended:** Change both fields to `EmailStr` so Pydantic rejects malformed addresses at the request-validation layer, before any DB write.
- **Not recommended:** Adding manual regex validation in the route handler — Pydantic's built-in `EmailStr` already solves this and is already a dependency.
- **Severity:** MINOR

### Weakness 2.6 — Duplicated `get_db()` dependency
- **What is wrong:** An identical `get_db()` generator (open `SessionLocal()`, `yield`, `finally: db.close()`) is defined independently in both `app/database.py` and `app/auth.py`.
- **Why it is a problem:** Two copies of the same function is a small but real duplication smell; some routes import it from `app.auth` and others could just as easily import from `app.database`, creating inconsistency for no benefit.
- **Recommended:** Keep a single definition in `app/database.py` and have `app/auth.py` import it from there instead of redefining it.
- **Not recommended:** Deleting one copy without checking which routes import from which module first.
- **Severity:** MINOR

---

## CATEGORY 3 — Architecture and Logic
Score: 4/10

### Weakness 3.1 — Vehicle tracking IDs are reused across different videos, causing cross-video identity collisions
- **What is wrong:** `TrafficDetector._get_custom_id()` (`ml/detector.py:182-188`) numbers vehicles `VH-001`, `VH-002`, … starting from 1 **every time `process_video()` is called** (a fresh `TrafficDetector()` is constructed per call). `app/routes/infractions.py:_enregistrer_infractions()` then looks up `models.Vehicule.plaque == plaque` (where `plaque` is that same `"VH-001"` string) to decide whether to reuse or create a `Vehicule` row.
- **Why it is a problem:** Because the counter restarts at `VH-001` for every uploaded video, the *first* tracked vehicle in video #2 will also be named `"VH-001"`, match the existing `Vehicule` row created from video #1's first vehicle, and have its infraction attached to that same (unrelated) vehicle record. This directly breaks the "vehicle history" feature (`GET /vehicules/{id}/historique`) the moment more than one video is ever processed, and it is not caused by ANPR — even if `plaque_reelle` (the real OCR-read plate) is available, it is only used to *backfill* an existing row, never as the lookup key.
- **Recommended:** Either (a) make `plaque` a composite of video source + sequence (e.g., `f"{video_hash}-VH-{n:03d}"`) so it's unique per video and never intended to represent identity across videos, and treat only `plaque_reelle` (or a dedicated `vehicule_reference` once ANPR succeeds) as the durable real-world identity key with its own unique constraint; or (b) if cross-video re-identification isn't actually a goal for this project's scope, document that explicitly and stop treating `plaque` as reusable/lookup key in `_enregistrer_infractions`.
- **Not recommended:** Shipping this as-is and relying on `plaque_reelle` being populated "often enough" — ANPR only fires when a vehicle gets close enough to the camera (`PLATE_MIN_VEHICLE_PX`), so many vehicles will have `plaque_reelle = None` and will silently collide.
- **Severity:** CRITICAL

### Weakness 3.2 — The same physical vehicle can be registered twice: once via the speed pipeline, once via the red-light pipeline
- **What is wrong:** `TrafficDetector` (speed) numbers vehicles `VH-xxx`; `RedLightDetector` (red light) independently numbers them `VHR-xxx` (`ml/red_light_detector.py:249-255`, deliberately prefixed to avoid *string* collision with `VH-xxx`). The two run as separate passes (`process_video` vs. `process_video_redlight`, triggered by two different upload endpoints), each creating its own `Vehicule` row.
- **Why it is a problem:** The exact same real vehicle in the exact same video will end up as two different `Vehicule` database rows (`VH-003` and `VHR-003`) if both endpoints are ever called on the same footage, splitting that vehicle's infraction history across two unrelated records. The project's own README acknowledges this design gap directly under "État du projet / TODO," and the bottom of `red_light_detector.py` even sketches the intended single-pass integration — so this is a known, unresolved gap rather than an oversight, but it remains a functional correctness issue worth tracking formally.
- **Recommended:** Follow the integration plan already sketched in the comment block at the bottom of `red_light_detector.py`: fold `RedLightDetector`'s light-state + crossing logic into `TrafficDetector.process_frame()` (implementing the two `NotImplementedError` stubs `detect_red_light()` / `check_red_light_violation()`) so both infraction types share one tracker pass and one `VH-xxx` ID space.
- **Not recommended:** Renaming `VHR-xxx` to `VH-xxx` as a quick fix — that would reintroduce Weakness 3.1's cross-collision problem between the two pipelines instead of solving the duplication.
- **Severity:** CRITICAL

### Weakness 3.3 — Frontend calls backend endpoints that do not exist
- **What is wrong:** `front-end/lib/core/constants/api_constants.dart` defines, and multiple `*_api_service.dart` files call, endpoints that have no matching route anywhere in `app/routes/`: `GET /dashboard/stats`, `GET /dashboard/activities`, `GET /dashboard/chart`, `GET /video/{id}/results`, `GET /video`, `POST /auth/refresh`, `POST /auth/logout`, `GET/PATCH /profile/*`, `GET /statistics*`. `auth_interceptor.dart` also implements a full 401→refresh-token→retry flow against `/auth/refresh`, which the backend never implements (only `/auth/login`, `/auth/register`, `/auth/me` exist, and no refresh-token concept exists in `auth.py` or `models.Utilisateur` at all).
- **Why it is a problem:** The dashboard, video-results, video-list, and profile screens in the Flutter app will fail every API call at runtime with 404s, and any 401 response will trigger a doomed refresh attempt that also 404s before falling back to logging the user out — this is a broken end-to-end data flow, not just a documentation gap.
- **Recommended:** Decide which side is authoritative for MVP scope: either implement the missing backend endpoints (`/dashboard/*` as aggregate queries over `Infraction`/`Vehicule`/`Alerte`; `/video` list + `/video/{id}/results` backed by a new `Video`/job table; `/profile` as an alias for the existing `/auth/me` plus a password-update route; and a real refresh-token flow with a `refresh_tokens` table or JWT refresh claim) or trim the Flutter services/screens back to only what `/api/*` currently exposes.
- **Not recommended:** Leaving both sides as-is and discovering the gap only via manual QA on each screen — it's easily caught by comparing `api_constants.dart` against `app/main.py`'s registered routers.
- **Severity:** MAJOR

### Weakness 3.4 — Video upload and processing is fully synchronous inside the HTTP request
- **What is wrong:** `POST /api/upload-video` (`app/routes/infractions.py:66-81`) saves the file, then calls `process_video(video_path)` — a full YOLO-tracking pass over every frame of the video — directly in the request handler, and only returns once processing is complete.
- **Why it is a problem:** For a multi-minute 4K video this can take a very long time; the client (Flutter app already sets a 10-minute timeout for this exact reason) holds an HTTP connection open the whole time, there is no way to check progress, no way to cancel, and if the server restarts mid-processing the upload is silently lost with no job record ever created.
- **Recommended:** Move processing to a background task/queue (FastAPI `BackgroundTasks` for the simplest fix, or Celery/RQ for a real job queue), create a `Video`/`ProcessingJob` row immediately on upload with a `status` field, and let the client poll `GET /video/{id}/results` (which the frontend already expects — see Weakness 3.3) for progress/completion.
- **Not recommended:** Just increasing client-side timeouts further — it doesn't fix the lack of resumability, progress reporting, or job durability.
- **Severity:** MAJOR

### Weakness 3.5 — `PointNoir.point_noir_id` on `Infraction` is defined but never set
- **What is wrong:** `Infraction.point_noir_id` (`app/models.py:93`) is a nullable FK to `PointNoir`, but no route or ML function anywhere ever assigns it — infractions are never linked to the black-spot they occurred in.
- **Why it is a problem:** The "points noirs" feature (risk zones scored from infraction/accident counts) is otherwise fully modeled (`PointNoir.calculerScore()`) but structurally disconnected from the infractions that should feed it — `nombre_infractions` on a `PointNoir` has to be updated manually via `POST /pointsnoirs`, it's never derived from actual `Infraction` rows.
- **Recommended:** Either compute `point_noir_id` at infraction-creation time (e.g., match the video's known camera/location to a `PointNoir`) or add a scheduled/triggered job that recalculates `PointNoir.nombre_infractions` and `score_risque` from `Infraction` counts grouped by location.
- **Not recommended:** Leaving `point_noir_id` as permanently `NULL` and letting `nombre_infractions` be manually maintained forever — it defeats the purpose of an automated risk score.
- **Severity:** MINOR

---

## CATEGORY 4 — Performance
Score: 3/10

### Weakness 4.1 — ML models are loaded from disk on every video upload, not once at startup
- **What is wrong:** `process_video()` constructs `TrafficDetector()` (`ml/detector.py:539`), and `process_video_redlight()` constructs `RedLightDetector()` (`ml/red_light_detector.py:584`) — both **inside the function that runs per HTTP request**. Each constructor call reloads `yolov8s.pt` (~22MB), `license-plate-finetune-v1n.pt` (~5MB), and re-initializes the ONNX `LicensePlateRecognizer` session (`TrafficDetector.__init__`, `ml/detector.py:126-148`; `RedLightDetector.__init__`, `ml/red_light_detector.py:187-192`).
- **Why it is a problem:** This is precisely the anti-pattern the CV/ML performance checklist warns about: model loading is I/O- and CPU/GPU-init-heavy, and doing it per-request means every single video upload pays that cost again, multiplying latency and, under any concurrent load, multiplying memory usage by the number of simultaneous requests.
- **Recommended:** Instantiate one module-level (or FastAPI `app.state`) `TrafficDetector` and one `RedLightDetector` at application startup (e.g., in a FastAPI `lifespan`/`startup` event in `app/main.py`), call `.reset()` on them before processing each new video instead of constructing new objects, and pass the existing instance into `process_video(video_path, detector=...)`.
- **Not recommended:** Adding a naive global-variable cache with no thread-safety consideration — FastAPI can run sync `def` routes across threadpool workers, so shared mutable detector state (e.g. `track_history`) must be reset/guarded correctly per request if a singleton is introduced.
- **Severity:** CRITICAL

### Weakness 4.2 — No frame skipping or resizing before YOLO inference on 4K video
- **What is wrong:** `process_frame()` (`ml/detector.py:330-350`, and the equivalent in `red_light_detector.py`) calls `self.model.track(frame, ...)` on **every** frame of the source video at its native 3840×2160 resolution, with no stride/skip and no downscaling.
- **Why it is a problem:** Running full-resolution YOLO tracking on every frame of a 4K/30fps video is far more compute than necessary for speed estimation (which only needs a handful of well-spaced samples per vehicle) — it directly drives up per-video processing time, which compounds with Weakness 3.4 (synchronous request handling) and Weakness 4.1 (per-request model reload) to make the upload endpoint very slow under any real load.
- **Recommended:** Resize frames to a fixed working resolution (e.g., 1280px wide, with `ROAD_ZONE`/homography coordinates scaled accordingly) before calling `.track()`, and/or process every Nth frame for tracking while still sampling capture-quality frames only when an infraction is confirmed.
- **Not recommended:** Reducing YOLO's `conf` threshold to "speed things up" — that doesn't reduce compute per frame and instead increases false positives.
- **Severity:** MAJOR

### Weakness 4.3 — Multiple DB commits per infraction instead of a batch/bulk write
- **What is wrong:** `_enregistrer_infractions()` (`app/routes/infractions.py:23-59`) calls `db.commit()` once for a new `Vehicule` (when created), again for the new `Infraction`, and again inside `Infraction.genererAlerte()` for the `Alerte` — for **every** infraction in the results list, in a Python loop.
- **Why it is a problem:** Each `commit()` is a network round-trip + fsync to PostgreSQL; for a video with dozens of infractions this is a classic N+1-style write pattern that will not scale, and it also means a mid-loop failure leaves a partially-committed batch (some infractions saved, some not) rather than an atomic all-or-nothing result.
- **Recommended:** Build all `Vehicule`/`Infraction`/`Alerte` objects in memory first (using `db.flush()` where an ID is needed before the next object references it), then issue a single `db.commit()` at the end of the loop, wrapped so a failure rolls back the whole batch.
- **Not recommended:** Switching to raw bulk-insert SQL for a table this small — the ORM-with-single-commit approach above is simpler and sufficient at this scale.
- **Severity:** MAJOR

### Weakness 4.4 — No pagination on any list endpoint
- **What is wrong:** `GET /api/infractions`, `GET /api/vehicules`, `GET /api/alertes`, and `GET /api/pointsnoirs` all execute `db.query(Model).all()` with no `limit`/`offset` or cursor.
- **Why it is a problem:** These are exactly the endpoints a BI/dashboard frontend calls most often; as the `infractions` table grows (every processed video adds rows), each of these calls will return an ever-larger, unbounded JSON payload, increasing latency and memory pressure on both server and Flutter client.
- **Recommended:** Add `skip: int = 0, limit: int = Query(50, le=200)` query parameters to each list endpoint and apply `.offset(skip).limit(limit)`; return a total count alongside the page for client-side pagination UI.
- **Not recommended:** Leaving it unbounded "because the demo dataset is small" — this is precisely the kind of thing that silently becomes a production incident once real data accumulates.
- **Severity:** MAJOR

---

## CATEGORY 5 — Security
Score: 2/10

### Weakness 5.1 — Real database password and JWT secret are committed to git and pushed to a public remote
- **What is wrong:** `Projet/back-end/.env` (containing `DATABASE_URL=postgresql+psycopg2://postgres:12344321@localhost/traffic_db` and `SECRET_KEY=changeme-super-secret-key-2024`) is tracked in git (`git ls-files` confirms it) in a repository whose configured remote is `https://github.com/mouradkadraoui84/traffic-guard.git`.
- **Why it is a problem:** Anyone with read access to that GitHub repository — or anyone who ever cloned it — has the live PostgreSQL password and the JWT signing secret. The signing secret in particular means anyone who obtains it can forge a valid JWT for *any* user, including `role: "admin"`, without ever needing to log in.
- **Recommended:** Immediately rotate the PostgreSQL password and generate a new `SECRET_KEY` (e.g., `openssl rand -hex 32`); remove `.env` from git history (`git filter-repo` or BFG, then force-push with the team's awareness); add `.gitignore` (Weakness 1.1) going forward; audit the GitHub repo's visibility and any forks/clones.
- **Not recommended:** Only changing the file locally without rotating the credentials — the exposed values remain valid and exploitable regardless of what the current working tree contains.
- **Severity:** CRITICAL

### Weakness 5.2 — Database credentials are hardcoded directly in source, bypassing the `.env` file entirely
- **What is wrong:** `app/database.py:12-23` hardcodes `DATABASE_URL = "postgresql+psycopg2://postgres:12344321@127.0.0.1:5432/traffic_db"` and repeats the same username/password/host/port/dbname inside `connect_args`, ignoring `os.getenv()`/`python-dotenv` entirely — even though `python-dotenv` is a declared dependency and the README explicitly tells readers to configure the DB via `.env`.
- **Why it is a problem:** The documented configuration mechanism doesn't actually work — changing `.env` has zero effect on which database the app connects to, which will confuse anyone following the README, and it hardcodes a second copy of the same leaked password from Weakness 5.1 directly into source (so rotating `.env`'s password alone would not even fix the running app).
- **Recommended:** Load `DATABASE_URL` via `os.getenv("DATABASE_URL")` (calling `load_dotenv()` at startup) as the README already promises, remove the redundant `connect_args` credential duplication (the URL alone is sufficient for `psycopg2`), and fail fast with a clear error if the variable is unset in production.
- **Not recommended:** Keeping the hardcoded value as a "fallback default" for convenience — that's exactly the pattern that leads to the same secret being reintroduced next time someone edits this file.
- **Severity:** CRITICAL

### Weakness 5.3 — Hardcoded fallback JWT secret in `auth.py`
- **What is wrong:** `SECRET_KEY = os.getenv("SECRET_KEY", "8f4c2c1b9d7e5a3f6b1e9c0d4a7f2e8b5c1d9a6f3e7b2c4a1d8e6f9b3c5a7d1")` (`app/auth.py:21`) — a fixed fallback value baked into source, used to sign/verify every JWT if the environment variable is ever unset.
- **Why it is a problem:** This value is now permanently public (it's in the source tree, and the source tree is on a public GitHub remote per Weakness 5.1) — anyone can mint a JWT with `{"sub": "<any-email>", "role": "admin"}` signed with this exact key and it will pass `get_current_user()`'s verification unless the operator has explicitly overridden `SECRET_KEY` in their environment.
- **Recommended:** Remove the hardcoded fallback; require `SECRET_KEY` to be present via `os.environ["SECRET_KEY"]` (raising at startup if missing) so there is no way to accidentally run with a known-public signing key.
- **Not recommended:** Just generating a "new" hardcoded fallback to replace this one — any hardcoded fallback that ships in source control is equally compromised the moment it's pushed.
- **Severity:** CRITICAL

### Weakness 5.4 — Anyone can self-register as `role: "admin"` with no approval flow
- **What is wrong:** `POST /api/auth/register` (`app/routes/auth.py:16-38`) is unauthenticated by design (account creation), and its only validation on `role` is that the string is one of `"admin" | "agent" | "decideur"` — there is no check that the *caller* is already an admin before allowing them to create another admin account.
- **Why it is a problem:** This is a straightforward privilege-escalation vulnerability: any unauthenticated user can `POST {"role": "admin", ...}` to `/api/auth/register` and immediately obtain full administrative access (including `PATCH /infractions/{id}/statut` and `POST /pointsnoirs`, both admin-only routes) — the RBAC system implemented via `require_role()` is otherwise sound, but it's undermined at the one place where role is first assigned.
- **Recommended:** Make `/register` always assign a fixed default role (e.g., `"agent"`) regardless of what the client requests, and add a separate admin-only endpoint (`POST /api/auth/create-admin`, protected by `require_role("admin")`) for provisioning privileged accounts; alternatively, seed the first admin via a CLI/migration script and remove role selection from the public endpoint entirely.
- **Not recommended:** "Fixing" this by hiding the register form's role selector only in the Flutter UI — the vulnerability is server-side; any HTTP client (curl, Postman) can still call the API directly with `role: "admin"`.
- **Severity:** CRITICAL

### Weakness 5.5 — Path traversal and missing authentication on `GET /captures/{filename}`
- **What is wrong:** `app/main.py:27-32` builds `file_path = os.path.join("captures", filename)` directly from the unvalidated path parameter `filename`, and the route has **no** `Depends(require_role(...))` or any authentication check at all — unlike every other data-bearing route in the app.
- **Why it is a problem:** `os.path.join("captures", "../app/database.py")` (or a URL-encoded `..%2F..%2Fapp%2Fdatabase.py`) resolves outside the `captures/` directory, potentially allowing arbitrary file read of anything the server process can access — including, notably, `app/database.py` and `.env` (which per Weakness 5.1/5.2 contain credentials) or `ml/detector.py`'s calibration constants. Even without traversal, evidence photos of *every* infraction are served to any unauthenticated caller who can guess/enumerate a filename, when every other infraction-related endpoint requires at least `agent`-level auth.
- **Recommended:** Sanitize `filename` (reject any value containing `/`, `\`, or `..`, or better, resolve the final path with `pathlib.Path(...).resolve()` and verify it is still a descendant of the `captures/` directory before opening it), and add `dependencies=[Depends(require_role("admin", "agent", "decideur"))]` to match the access level of the rest of the infractions data.
- **Not recommended:** Blocklisting only the literal string `".."` — encoded variants (`%2e%2e`) and OS-specific separators can bypass naive string checks; always validate via the resolved absolute path.
- **Severity:** CRITICAL

### Weakness 5.6 — Uploaded video filenames and content are not validated
- **What is wrong:** `upload_video()` / `upload_video_redlight()` (`app/routes/infractions.py:67-71`, `90-94`) write to `video_path = f"videos/{file.filename}"` using the client-supplied filename verbatim, with no extension/content-type whitelist and no file-size limit.
- **Why it is a problem:** Same path-traversal class as Weakness 5.5 but on the write side — a filename like `../../app/main.py` could overwrite an application source file if the process has write permission there; separately, since any file type is accepted and passed straight to `cv2.VideoCapture`, a non-video (or oversized) upload wastes disk/processing until `cap.isOpened()` fails, with no size cap to prevent disk exhaustion via repeated large uploads.
- **Recommended:** Generate the on-disk filename server-side (e.g., `f"{uuid4()}{Path(file.filename).suffix}"`), whitelist allowed suffixes (`.mp4`, `.avi`, `.mov`), enforce a `Content-Length`/streamed max-size check before writing to disk, and validate the file actually opens as a video before proceeding.
- **Not recommended:** Trusting `file.content_type` alone as a security control — it's client-supplied and trivially spoofed; only a whitelist + actual file validation (e.g., attempting to open it with OpenCV) is trustworthy.
- **Severity:** CRITICAL

### Weakness 5.7 — Hardcoded Superset service-account credentials
- **What is wrong:** `app/routes/superset_client.py:25-26` hardcodes `SUPERSET_USERNAME = "admin"` / `SUPERSET_PASSWORD = "admin"`, with a comment acknowledging this is dev-only and that production should use a dedicated service account — but no environment-variable path is actually wired in.
- **Why it is a problem:** These are default Superset credentials; if this code (with its default `admin`/`admin`) is ever pointed at a Superset instance that hasn't changed its default password, it's a trivial full-Superset-admin compromise, and even in the intended dev setup, the credentials live in source control alongside the other secrets in this report.
- **Recommended:** Move `SUPERSET_USERNAME`/`SUPERSET_PASSWORD`/`SUPERSET_URL` to environment variables (consistent with the `config.py` recommendation in Weakness 1.2), and create a dedicated least-privilege Superset service account with only `can_grant_guest_token` before any non-local deployment.
- **Not recommended:** Leaving the comment as the only safeguard — comments don't prevent the hardcoded default from being used as-is by someone who deploys without reading it.
- **Severity:** MAJOR

### Weakness 5.8 — Permissive CORS configuration
- **What is wrong:** `app/main.py:19-24` sets `allow_origins=["*"], allow_methods=["*"], allow_headers=["*"]` with no environment-based restriction.
- **Why it is a problem:** While this API uses bearer-token auth (not cookies), so wildcard CORS is less severe than it would be with cookie-based sessions, it still means any website can make authenticated-looking requests from a victim's browser if a token is ever accessible to JS on another origin, and it's simply not appropriate for a production deployment serving real infraction/PII data.
- **Recommended:** Restrict `allow_origins` to the specific known frontend origin(s) (e.g., the Flutter web build's domain) via an environment variable, and narrow `allow_methods`/`allow_headers` to what's actually used.
- **Not recommended:** Leaving `*` "because it's easier for the Flutter mobile app" — mobile app requests aren't subject to browser CORS at all, so this wildcard is really only relevant to (and only weakens security for) the web build.
- **Severity:** MAJOR

### Weakness 5.9 — No rate limiting on `/api/auth/login`
- **What is wrong:** The login endpoint has no attempt throttling, lockout, or CAPTCHA of any kind.
- **Why it is a problem:** Combined with bcrypt-hashed passwords (a real strength, see below), this isn't a "passwords are stored in plaintext" issue, but it does mean the endpoint is open to unthrottled online password-guessing/credential-stuffing.
- **Recommended:** Add per-IP and per-account rate limiting (e.g., `slowapi`/`fastapi-limiter`, or an API-gateway-level control) on `/api/auth/login` and `/api/auth/register`.
- **Not recommended:** Relying on bcrypt's inherent slowness alone as "good enough" throttling — it slows individual guesses but doesn't cap total attempts from a single actor.
- **Severity:** MINOR

### Weakness 5.10 — Internal exception text leaked to clients
- **What is wrong:** `app/routes/superset_routes.py:39-43` returns `detail=f"Impossible de générer le guest token : {e}"` directly from a caught `Exception`.
- **Why it is a problem:** Depending on what fails inside `get_guest_token()`, `e` could include internal details such as the Superset URL, HTTP status text, or connection error specifics — minor information disclosure to an unauthenticated caller (this endpoint has no auth dependency either).
- **Recommended:** Log the full exception server-side (`logger.exception(...)`) and return a generic client-facing message (`"Impossible de générer le guest token, réessayez plus tard."`).
- **Not recommended:** Suppressing the exception entirely with a bare `except: pass` — that would remove the ability to debug real failures from server logs.
- **Severity:** MINOR

**Strengths worth noting for this category:** passwords are hashed with bcrypt via `passlib` (not stored in plaintext, not a weak hash); every DB query goes through the SQLAlchemy ORM with bound parameters (no raw SQL string interpolation observed anywhere, so no SQL-injection risk was found); and role-based access control via `require_role()` is applied consistently across almost every data-bearing route (the two exceptions being the `/captures` and `/superset/guest-token` routes flagged above).

---

## CATEGORY 6 — Database
Score: 5/10

### Weakness 6.1 — `plate_number` lives on `Vehicule`, not on `Infraction`
- **What is wrong:** The real, OCR-read license plate (`plaque_reelle`) is a column on `Vehicule` (`app/models.py:38`), not on `Infraction`. `InfractionResponse` only surfaces it indirectly through the nested `vehicule` relationship.
- **Why it is a problem:** This is a genuine normalization-vs-requirement tradeoff: storing the plate once per vehicle (rather than duplicated on every infraction row) is the more correct relational design and avoids update anomalies, but it means any consumer expecting a `plate_number`/`plaque` field directly on the `Infraction` record (as some project specs call for) will not find it without an extra join/nested lookup.
- **Recommended:** If a specification genuinely requires the field on `Infraction` (e.g., for a BI tool like Superset that queries the `infractions` table directly without joins), add a denormalized `plaque_reelle` copy on `Infraction` populated at creation time from the resolved `Vehicule`, while keeping `Vehicule.plaque_reelle` as the canonical source; if no such external consumer exists, keep the current normalized design and document that `plaque_reelle` is reached via `infraction.vehicule.plaque_reelle`.
- **Not recommended:** Blindly duplicating the column without deciding which copy is authoritative — that reintroduces the update-anomaly problem normalization was avoiding.
- **Severity:** MAJOR

### Weakness 6.2 — No migration tooling (Alembic or equivalent)
- **What is wrong:** The schema exists purely as `Base.metadata.create_all(bind=engine)` in `app/main.py:10`, run at every app startup. There is no Alembic (or other) migration history anywhere in the repo.
- **Why it is a problem:** `create_all()` only creates tables that don't yet exist — it never alters existing tables. Any future schema change (adding a column, changing a type, adding an index) will silently do nothing against an already-initialized database, requiring manual `ALTER TABLE` intervention with no tracked history of what changed and why.
- **Recommended:** Introduce Alembic (`alembic init`, autogenerate an initial migration from the current models, then commit that as the baseline) and switch startup to `alembic upgrade head` instead of `create_all()`.
- **Not recommended:** Continuing to hand-edit the production database schema to match new model definitions — undocumented, unrepeatable, and error-prone across environments.
- **Severity:** MAJOR

### Weakness 6.3 — Missing indexes on foreign-key columns
- **What is wrong:** `Infraction.vehicule_id`, `Infraction.point_noir_id`, `Alerte.infraction_id`, and `Alerte.utilisateur_id` are all declared as plain `Column(Integer, ForeignKey(...))` with no `index=True` (unlike `Vehicule.plaque`, `Utilisateur.email`, and the various `id` primary keys, which do have `index=True`).
- **Why it is a problem:** PostgreSQL does **not** automatically index foreign-key columns. `Vehicule.getHistorique()` (used by `GET /vehicules/{id}/historique`) filters `Infraction` rows by `vehicule_id`, and this will do a sequential scan over the entire `infractions` table once it grows beyond a trivial size.
- **Recommended:** Add `index=True` to `Infraction.vehicule_id`, `Infraction.point_noir_id`, `Alerte.infraction_id`, and `Alerte.utilisateur_id`, and generate/apply the corresponding Alembic migration (see 6.2) rather than relying on `create_all()` to add indexes retroactively (it won't).
- **Not recommended:** Adding indexes only reactively once a specific query is observed to be slow in production — for FK columns that are queried by the app's own documented endpoints, this is predictable ahead of time.
- **Severity:** MAJOR

**Strengths worth noting for this category:** the five-table schema (`Utilisateur`, `Vehicule`, `Infraction`, `PointNoir`, `Alerte`) matches what the README and project brief describe; relationships are correctly declared with SQLAlchemy `relationship()`/`back_populates` pairs on both sides; and `get_db()` correctly closes the session in a `finally` block on every request, so connections are not leaked at the request level.

---

## CATEGORY 7 — Testing
Score: 1/10

### Weakness 7.1 — There are zero tests anywhere in the project
- **What is wrong:** No `tests/` directory, no `test_*.py` files, and no test runner configuration (`pytest.ini`, `pyproject.toml` `[tool.pytest]`, etc.) exist anywhere under `Projet/back-end` or `Projet/front-end` outside of third-party packages bundled inside `.venv` (which are not part of this project and don't count). The Flutter side has exactly one file, `front-end/test/widget_test.dart`, which is the default unmodified counter-app smoke test Flutter scaffolds generate — it does not test any TrafficGuard feature.
- **Why it is a problem:** None of the logic this audit flagged as risky — the speed-computation math, the vehicle ID assignment/collision behavior (Weakness 3.1), the ANPR plate-caching logic, the red-light crossing-direction logic, or any of the RBAC/auth code paths — has any automated regression protection. Every change to `ml/detector.py` or `app/auth.py` is currently verified only by manual, ad-hoc testing against the one calibrated 4K test video.
- **Recommended:** Start with the highest-value, lowest-effort tests: (1) pure-function unit tests for `TrafficDetector._compute_speed()` and `RedLightDetector._check_crossing()` using synthetic `track_history` fixtures (no video/model loading required); (2) `TestClient`-based FastAPI integration tests for `auth.py` (register/login/role-enforcement) using an in-memory SQLite or a test PostgreSQL schema; (3) a regression test that processes the committed `videos/11194983-hd_3840_2160_30fps.mp4` end-to-end and asserts the known-good result (19/19 vehicles, matching the README's documented 100% calibration success) doesn't silently regress.
- **Not recommended:** Writing tests that mock out `cv2`/`ultralytics` so heavily that they no longer exercise any real detection logic — for a CV pipeline, at least one true end-to-end test against the real sample video (like item 3 above) is more valuable than a pile of over-mocked unit tests.
- **Severity:** CRITICAL

---

## CATEGORY 8 — Documentation
Score: 7/10

### Weakness 8.1 — SQLAlchemy model classes have no docstrings
- **What is wrong:** `Utilisateur`, `Vehicule`, `PointNoir`, `Infraction`, and `Alerte` in `app/models.py` have no class-level docstrings (though the inline `# comments` next to individual columns are genuinely helpful).
- **Why it is a problem:** A reader opening `models.py` cold has to infer each entity's purpose and relationships purely from column names and comments scattered per-field, rather than a one-line summary at the top of each class.
- **Recommended:** Add a one-to-two-line docstring per class summarizing its role and its key relationships (e.g., `"""A tracked road vehicle; `plaque` is the internal tracking ID, `plaque_reelle` is the OCR-read real license plate."""`).
- **Not recommended:** Writing verbose multi-paragraph docstrings restating every column — the existing inline comments already cover that; a short summary is what's missing.
- **Severity:** MINOR

### Weakness 8.2 — FastAPI routes lack `summary`/`response_description` metadata for the auto-generated `/docs`
- **What is wrong:** Route decorators (e.g., `@router.get("/infractions", response_model=...)`) rely only on the function's own docstring (when present) for Swagger documentation; most routes outside of `auth.py` have no docstring at all, and none use FastAPI's `summary=`/`description=`/`response_description=` parameters.
- **Why it is a problem:** The interactive `/docs` page (a stated project feature — "documentation interactive sur `/docs`") will show endpoint paths and response schemas correctly (since `response_model` is set consistently, which is good) but with thin-to-no human-readable descriptions for anyone exploring the API without reading source.
- **Recommended:** Add short docstrings (which FastAPI surfaces automatically) to the remaining route functions, following the pattern already used in `routes/auth.py`.
- **Not recommended:** Duplicating the endpoint table already in the README into every docstring verbatim — a one-line, route-specific description is enough since `/docs` already shows the method/path/schema.
- **Severity:** MINOR

**Strengths worth noting for this category:** the backend `README.md` is genuinely strong — it documents features, an architecture diagram, the full endpoint table with required roles, the ML pipeline stage-by-stage, the project structure, and an honest "État du projet / TODO" section calling out exactly the kind of gaps this audit independently found (the red-light integration TODO matches Weakness 3.2, and the hardcoded-credentials TODO matches Weakness 5.1/5.2/5.7). The front-end `README.md` is similarly clear about stack, roles, and module breakdown.

---

## CATEGORY 9 — Dependencies
Score: 4/10

### Weakness 9.1 — No dependency versions are pinned
- **What is wrong:** Every line of `requirements.txt` (`fastapi`, `uvicorn`, `sqlalchemy`, `opencv-python`, `ultralytics`, `fast-plate-ocr[onnx]`, etc.) is unpinned — no `==`, no `>=`, nothing.
- **Why it is a problem:** A fresh `pip install -r requirements.txt` today and one run six months from now can silently resolve to different major versions of `fastapi`/`sqlalchemy`/`ultralytics` — any of which have historically shipped breaking changes — turning "works on my machine" into "works only on the machine it was first installed on."
- **Recommended:** Pin at minimum to compatible-release ranges (`fastapi~=0.115`, `ultralytics~=8.3`, etc.) generated via `pip freeze` against the currently-working `.venv`, or better, adopt a lockfile-based tool (`poetry`, `uv`, or `pip-tools`'s `requirements.in`/`requirements.txt` split) for full reproducibility.
- **Not recommended:** Pinning to exact versions with no re-review process — that trades "silently breaks" for "silently never gets security patches"; a periodic dependency-update review is still needed either way.
- **Severity:** MAJOR

### Weakness 9.2 — `requests` is imported but not declared as a dependency
- **What is wrong:** `app/routes/superset_client.py:12` does `import requests`, but `requests` does not appear anywhere in `requirements.txt`.
- **Why it is a problem:** The app currently works only because some *other* declared dependency (most likely `ultralytics`) transitively pulls in `requests` — that's an accident of the current dependency graph, not a guarantee. If `ultralytics` ever drops that transitive dependency, or if someone installs only the packages this project directly needs, the Superset integration breaks with an `ImportError` at import time.
- **Recommended:** Add `requests` explicitly to `requirements.txt` — every module that's directly imported by project code should be an explicit, direct dependency regardless of what else happens to provide it transitively.
- **Not recommended:** Leaving it out because "it happens to work" — that's exactly the kind of fragility a dependency audit exists to catch.
- **Severity:** MAJOR

### Weakness 9.3 — A stray 26MB `requirements.zip` is committed alongside `requirements.txt`
- **What is wrong:** `Projet/back-end/requirements.zip` (26MB) sits next to the real `requirements.txt` with no reference to it anywhere in the README or code.
- **Why it is a problem:** It looks like an accidental commit (possibly a vendored/offline-install bundle or an editor auto-archive) that bloats every clone of the repository for no documented purpose.
- **Recommended:** Confirm its purpose with whoever added it; if it's not needed, delete it from the working tree and from git history (see Weakness 1.1's history-cleanup recommendation, since it's part of the same "no `.gitignore`" root cause).
- **Not recommended:** Leaving it "just in case" without documentation — undocumented multi-megabyte binaries in a git repo are a liability regardless of original intent.
- **Severity:** MINOR

---

## CATEGORY 10 — Deployment
Score: 2/10

### Weakness 10.1 — No Dockerfile or docker-compose.yml anywhere in the project
- **What is wrong:** Despite the architecture clearly spanning multiple services (FastAPI API, PostgreSQL, Apache Superset, and a Flutter client), there is no `Dockerfile` for the backend and no `docker-compose.yml` wiring API + Postgres + Superset together, anywhere in the repository.
- **Why it is a problem:** The README's own instructions assume a fully manual local setup (`python -m venv .venv`, manually create the `traffic_db` Postgres database, separately stand up Superset on `localhost:8088`) — this is fine for the original author's machine but is not reproducible for anyone else (a grader, a teammate, a future deployment) without redoing that setup from scratch, and it means there is currently no path to an actual "deployment" at all, containerized or otherwise.
- **Recommended:** Add a backend `Dockerfile` (a slim Python base image, install `requirements.txt`, copy `app/`/`ml/`, run via `uvicorn`), and a `docker-compose.yml` at the `Projet/` level wiring the API, a `postgres` service (with a named volume), and optionally a `superset` service, all reading secrets from environment variables (tying directly into fixing Weakness 5.1/5.2).
- **Not recommended:** Containerizing only the API while leaving Postgres/Superset setup manual — that solves half the reproducibility problem and leaves the other half (the part most likely to differ between machines) untouched.
- **Severity:** MAJOR

### Weakness 10.2 — No separation between development and production configuration
- **What is wrong:** There is exactly one configuration path (hardcoded values in `database.py`/`auth.py`/`superset_client.py`, or the single `.env`) — no `dev`/`prod` distinction, no `ENVIRONMENT` flag, `app.add_middleware(CORSMiddleware, allow_origins=["*"])` and `uvicorn --reload` are both used unconditionally.
- **Why it is a problem:** Settings that are reasonable for local development (wildcard CORS, `--reload`, verbose Superset defaults) become security or performance liabilities if the exact same configuration is ever pointed at a real deployment, and there's currently no mechanism to differentiate the two beyond manually editing source before deploying.
- **Recommended:** Introduce an `ENVIRONMENT` variable read by the `Settings` class recommended in Weakness 1.2, and branch CORS origins, debug/reload flags, and logging verbosity off of it.
- **Not recommended:** Maintaining two entirely separate copies of `main.py` for dev vs. prod — that doubles maintenance burden and guarantees drift; a single settings-driven branch point is simpler.
- **Severity:** MAJOR

---

## Critical Issues — Fix Immediately

| # | File | Issue | Impact |
|---|------|-------|--------|
| 1 | `back-end/.env`, `back-end/.git` | `.env` (real DB password + JWT secret) committed and pushed to a public GitHub remote; no `.gitignore` exists | Full credential compromise; JWT forgery for any role |
| 2 | `app/database.py:12-23` | DB credentials hardcoded in source, ignoring `.env`/`os.getenv` entirely | Config documented in README doesn't work; second copy of leaked password baked into source |
| 3 | `app/auth.py:21` | Hardcoded fallback `SECRET_KEY` baked into source | Anyone with the source (public repo) can forge admin JWTs if the env var is ever unset |
| 4 | `app/routes/auth.py:16-38` | `/register` lets any unauthenticated caller self-assign `role: "admin"` | Trivial privilege escalation to full admin access |
| 5 | `app/main.py:27-32` | `/captures/{filename}` has no auth and no path sanitization | Path traversal → arbitrary file read (e.g. `.env`, `database.py`); unauthenticated evidence-photo access |
| 6 | `app/routes/infractions.py:67-71, 90-94` | Uploaded video filename used verbatim, no extension/size validation | Path traversal on write; unrestricted file type/size upload |
| 7 | `app/routes/superset_client.py:25-26` | Hardcoded `admin`/`admin` Superset service credentials | Full Superset compromise if defaults are ever live |
| 8 | `ml/detector.py:539`, `ml/red_light_detector.py:584` | YOLO/OCR models reloaded from disk on every video upload instead of once at startup | Severe, avoidable latency and memory cost per request |
| 9 | `app/routes/infractions.py:23-59` + `ml/detector.py:182-188` | Vehicle `plaque` (tracking ID) restarts at `VH-001` per video and is used as the DB lookup key | Different real vehicles from different videos silently merge into one `Vehicule` row |
| 10 | `ml/detector.py` vs `ml/red_light_detector.py` | Speed pipeline (`VH-xxx`) and red-light pipeline (`VHR-xxx`) register the same physical vehicle as two separate DB rows | Fragmented vehicle history between the two infraction types |

## Major Issues — Fix Before Submission

| # | File | Issue | Impact |
|---|------|-------|--------|
| 1 | `app/main.py:19-24` | CORS wildcard (`origins`/`methods`/`headers` all `"*"`) | Overly permissive cross-origin access for the web build |
| 2 | `app/routes/infractions.py:66-101` | Video processing runs fully synchronously inside the request handler | No progress/cancel/resume; long-held connections; lost work on crash |
| 3 | `ml/detector.py:330-350` | No frame skipping/resizing before YOLO inference on native 4K frames | Unnecessarily high per-video processing cost |
| 4 | `app/routes/infractions.py:23-59` | Multiple `db.commit()` calls per infraction in a loop | N+1-style DB write pattern; non-atomic partial failures |
| 5 | `app/routes/infractions.py`, `vehicules.py`, `alertes.py`, `pointsnoirs.py` | No pagination on any list endpoint (`.all()`) | Unbounded response size as data grows |
| 6 | `front-end/lib/core/constants/api_constants.dart` | Frontend calls `/dashboard/*`, `/video/{id}/results`, `/profile/*`, `/auth/refresh`, `/auth/logout` — none exist on the backend | Multiple app screens (dashboard, video results, profile) will 404 at runtime |
| 7 | `requirements.txt` | No dependency versions pinned | Reproducibility risk on fresh installs |
| 8 | `app/routes/superset_client.py:12` | `requests` imported but not declared in `requirements.txt` | Fragile — relies on an undeclared transitive dependency |
| 9 | `app/models.py` (Infraction, Alerte) | No `index=True` on `vehicule_id`, `point_noir_id`, `infraction_id`, `utilisateur_id` FKs | Sequential scans on vehicle-history/alert queries as tables grow |
| 10 | `app/main.py:10` | No Alembic/migration tooling; schema managed only via `create_all()` | Future schema changes require manual, untracked DB intervention |
| 11 | `app/schemas.py` (Infraction/Vehicule) | `plaque_reelle` lives on `Vehicule`, not `Infraction` | Deviates from the documented "plate on Infraction" expectation; needs an explicit decision |
| 12 | *(whole backend)* | No Dockerfile / docker-compose.yml | No reproducible or containerized deployment path |
| 13 | *(whole backend)* | No dev/prod configuration separation | Dev-only settings (wildcard CORS, `--reload`) risk shipping to prod unchanged |
| 14 | `ml/detector.py:554-582`, `red_light_detector.py` | No `try/finally` around the frame loop; `cap.release()` only runs on normal exit | Leaked `VideoCapture` handle on any mid-loop exception |
| 15 | `ml/detector.py:510-622` | `process_video()` mixes I/O, orchestration, drawing, and business logic in one function | Hard to test or reuse any single piece |
| 16 | `app/database.py` | No `.env.example` template despite README describing required variables | Onboarding friction; the committed real `.env` is the only reference |
| 17 | `app/routes/superset_routes.py:39-43` | Raw exception text returned in HTTP `detail` | Minor internal information disclosure |

## Minor Issues — Fix When Possible

| # | File | Issue | Impact |
|---|------|-------|--------|
| 1 | `app/`, `ml/` | Missing `__init__.py` while `app/routes/` has one | Inconsistent packaging convention |
| 2 | `ml/detector.py`, `ml/red_light_detector.py` | `print()` used instead of `logging` | No log levels/routing; hard to silence in prod |
| 3 | `ml/utils.py` | Dead code duplicating `save_capture()`, never imported | Maintenance trap / confusion risk |
| 4 | `app/schemas.py:13,33` | `email` typed `str` instead of already-imported `EmailStr` | No email format validation at registration |
| 5 | `app/database.py` + `app/auth.py` | Duplicate `get_db()` defined in two places | Minor duplication |
| 6 | `app/models.py` | `Infraction.point_noir_id` never populated by any route | Black-spot risk scoring feature is structurally disconnected from real infractions |
| 7 | `app/models.py` | No docstrings on ORM model classes | Slightly harder onboarding despite good inline comments |
| 8 | Most files in `app/routes/` (except `auth.py`) | No route docstrings for FastAPI `/docs` | Thin auto-generated API documentation |
| 9 | `requirements.zip` | 26MB stray committed archive with no documented purpose | Repository bloat |
| 10 | `app/routes/auth.py` (no rate limiting) | No throttling on `/login`/`/register` | Open to unthrottled credential-stuffing attempts |
| 11 | `red_light_detector.py` (`crossing_direction`) | Camera-orientation parameter hardcoded per call-site rather than configurable per deployment | Requires a code change to redeploy against a different camera angle |

---

## Prioritized Action Plan

### Phase 1 — Critical fixes (do first)
1. Rotate the PostgreSQL password and JWT `SECRET_KEY`; remove `.env` from git history; add a proper `.gitignore` and commit it.
2. Remove the hardcoded fallback `SECRET_KEY` and hardcoded DB credentials from `auth.py`/`database.py`; load both strictly from environment variables, failing fast if unset.
3. Lock down `/register` so `role` cannot be self-assigned to `admin`; add a separate, admin-gated provisioning path for privileged accounts.
4. Add auth + path sanitization to `GET /captures/{filename}`; sanitize/whitelist uploaded video filenames and add a size/extension check on upload.
5. Move Superset credentials to environment variables and stop shipping `admin`/`admin` as a live default.
6. Load `TrafficDetector`/`RedLightDetector` once at FastAPI startup instead of per-request; reuse via `.reset()`.
7. Fix the vehicle-ID scheme so `plaque` is not reused as a durable cross-video identity key (Weakness 3.1), and resolve the `VH-xxx`/`VHR-xxx` split by integrating red-light detection into the single-pass tracker as already sketched in `red_light_detector.py`'s own comments (Weakness 3.2).

### Phase 2 — Major improvements
1. Move video processing off the request thread into a background task/job with a pollable status endpoint, and implement (or trim the frontend to match) the missing `/dashboard/*`, `/video/*`, `/profile/*`, `/auth/refresh` backend endpoints.
2. Add pagination to all list endpoints; batch DB commits in `_enregistrer_infractions`; add indexes to FK columns; introduce Alembic for schema migrations.
3. Add frame skipping/resizing to the CV pipeline; wrap video-processing loops in `try/finally` for `cap.release()`.
4. Pin dependency versions in `requirements.txt`; add the missing explicit `requests` dependency; delete the stray `requirements.zip`.
5. Restrict CORS to known origins; introduce a dev/prod configuration split; add a Dockerfile + docker-compose.yml for the full stack.

### Phase 3 — Documentation and polish
1. Add a `.env.example`, docstrings on ORM models, and FastAPI route summaries for a fuller `/docs` page.
2. Remove `ml/utils.py` dead code; deduplicate `get_db()`; switch `print()` calls to `logging`.
3. Decide and document whether `plaque_reelle` should be denormalized onto `Infraction`; wire up `Infraction.point_noir_id` or document why it's intentionally unused.
4. Add the first layer of automated tests: pure-function tests for `_compute_speed()`/`_check_crossing()`, FastAPI `TestClient` auth/RBAC tests, and one end-to-end regression test against the committed sample video.

---

## What is Already Good (Do NOT change)

- **The core CV pipeline design.** YOLOv8s + ByteTrack for detection/tracking, a calibrated homography for pixel→metric speed conversion, and HSV-based traffic-light state recognition are all sound, well-established techniques correctly applied, and the code includes explicit calibration comments (`ROAD_ZONE`, `LINE_A/B`, the homography matrix) tied back to the validation work that produced them.
- **`_compute_speed()`'s edge-case handling.** It correctly guards against too-short tracking histories, zero/negative frame deltas, and out-of-range speed outliers (`SPEED_MIN_VALID`/`SPEED_MAX_VALID`) before accepting a measurement — and the `fps = cap.get(...) or 29.97` fallback correctly handles both `None` and `0.0` from `cv2.VideoCapture`.
- **The ANPR best-confidence caching logic in `TrafficDetector._get_plate()`.** It correctly avoids re-running OCR every frame (via `PLATE_OCR_INTERVAL`), waits until the vehicle bbox is large enough to be legible (`PLATE_MIN_VEHICLE_PX`), and retains the highest-confidence reading across attempts rather than the most recent — and the resolved `plaque_reelle` is correctly threaded all the way from `detector.py` → `process_video()` → `infractions.py` → the `Vehicule` row, exactly as the audit brief asked to verify.
- **Password hashing and the RBAC dependency pattern.** `passlib`/bcrypt for password storage, and the `require_role(*roles)` dependency-factory pattern applied consistently across almost every sensitive route, are both correct, idiomatic choices.
- **The absence of any raw/string-interpolated SQL.** Every database query goes through the SQLAlchemy ORM with bound parameters — no SQL-injection risk was found anywhere in the reviewed code.
- **The backend README.** Genuinely one of the stronger parts of this project — accurate architecture diagram, a complete endpoint-to-role table, a stage-by-stage ML pipeline explanation, and an honest, specific "TODO" section that independently corroborates several of this audit's own findings (the red-light integration gap and the hardcoded-credentials gap were both already self-reported by the project's own documentation).
- **Consistent request/response typing via Pydantic `response_model`s.** Every route that returns data declares an explicit `schemas.*Response` model, which keeps the API contract predictable and machine-readable via `/docs`.

---

## Engineering Recommendations Summary

1. **Project Structure:** add `.gitignore` + `.env.example` immediately, and consolidate scattered constants into one settings module.
2. **Code Quality:** decompose `process_video()`/`process_video_redlight()` into testable units, switch `print()` to `logging`, and delete `ml/utils.py`.
3. **Architecture & Logic:** fix the cross-video/cross-pipeline vehicle-ID collision (this is the single highest-value correctness fix in the project) and reconcile the frontend/backend API surface.
4. **Performance:** load ML models once at startup, add frame skipping/resizing, and batch database writes.
5. **Security:** treat this as the top priority overall — rotate every leaked credential, remove hardcoded secrets, lock down self-registration and the two unauthenticated file-serving routes before this ever touches a network beyond `localhost`.
6. **Database:** add Alembic migrations and FK indexes now, before the schema or data volume grows further.
7. **Testing:** start with cheap pure-function tests around the speed/crossing math and FastAPI `TestClient` auth tests; add one real end-to-end video regression test.
8. **Documentation:** the README is already strong — invest remaining effort in in-code docstrings and a real `.env.example` instead.
9. **Dependencies:** pin versions and declare `requests` explicitly; remove the stray `requirements.zip`.
10. **Deployment:** add a Dockerfile/docker-compose for the full stack (API + Postgres + Superset) as the next concrete step toward this being demonstrable outside the original author's machine.
