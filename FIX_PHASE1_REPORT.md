# TrafficGuard-BI — Phase 1 Fix Report
## Critical Security & Correctness Fixes
## Date: 2026-07-28

This report documents the fixes applied against the CRITICAL findings in
`AUDIT_REPORT.md`. All changes were made directly to the backend source
(`Projet/back-end/`); no destructive git operations were performed (see
"Manual Actions Required" for the steps that must be done by a human with
repository/production access).

---

## Fixes Applied

### Fix 1 — `.gitignore` + `.env.example` (AUDIT_REPORT.md 1.1 / 5.1)
**Files added:** `Projet/back-end/.gitignore`, `Projet/back-end/.env.example`

- Added a `.gitignore` excluding `.env`, `__pycache__/`, `*.pyc`, `.venv/`,
  model weight binaries (`*.pt`, `*.onnx`), the `videos/`/`captures/`/`exports/`
  runtime directories, and stray `*.zip` archives — none of which should
  ever have been tracked in git.
- Added `.env.example` with placeholder values for `DATABASE_URL`,
  `SECRET_KEY`, and the Superset variables, matching what `app/database.py`,
  `app/auth.py`, and `app/routes/superset_client.py` now actually read from
  the environment (see Fix 2/3 below).
- **Why:** the repository had no `.gitignore` at all, which is how the real
  `.env` (containing the live DB password and JWT secret) ended up
  committed and pushed to a public GitHub remote.

### Fix 2 — Load `DATABASE_URL` from the environment (AUDIT_REPORT.md 5.2)
**File:** `app/database.py`

- Removed the hardcoded `DATABASE_URL` and the duplicate credential block
  inside `connect_args`.
- Added `load_dotenv()` + `os.getenv("DATABASE_URL")`, raising a clear
  `RuntimeError` at import time if the variable is unset.
- **Why:** the app previously ignored `.env` entirely — the README's own
  configuration instructions did not work, and the hardcoded value was a
  second copy of the already-leaked password.

### Fix 3 — Remove hardcoded JWT secret fallback (AUDIT_REPORT.md 5.3)
**File:** `app/auth.py`

- Replaced `os.getenv("SECRET_KEY", "<hardcoded-hex-string>")` with
  `os.getenv("SECRET_KEY")` and a `RuntimeError` if it's missing.
- **Why:** the hardcoded fallback was baked into source that has been
  pushed to a public repo — it must be treated as a known, compromised
  signing key. Removing the fallback ensures the app cannot silently start
  with it.

### Fix 4 — Lock down self-registration as admin (AUDIT_REPORT.md 5.4)
**File:** `app/routes/auth.py`

- `POST /api/auth/register` now ignores the client-supplied `role` entirely
  and always creates the account with a fixed `DEFAULT_PUBLIC_ROLE = "agent"`.
- Added a new endpoint, `POST /api/auth/create-user`, gated by
  `Depends(require_role("admin"))`, which is now the only way to create an
  `admin` or `decideur` account.
- **Why:** any unauthenticated caller could previously `POST` a `role:
  "admin"` registration and obtain full administrative access — a direct
  privilege-escalation vulnerability.
- **Trade-off introduced:** `schemas.UtilisateurCreate.role` is still a
  required field (unchanged, to minimize scope), so public callers must
  still send *some* role string on `/register` even though its value is now
  discarded. This is cosmetic, not a security issue, and can be cleaned up
  later by splitting the request schema if desired.

### Fix 5 — Path traversal + missing auth on `/captures/{filename}` (AUDIT_REPORT.md 5.5)
**File:** `app/main.py`

- The captures route now requires `Depends(require_role("admin", "agent",
  "decideur"))`, matching the access level of the rest of the infraction
  data.
- The requested path is resolved with `pathlib.Path.resolve()` and checked
  with `is_relative_to(CAPTURES_DIR)` before being served; anything that
  would resolve outside `captures/` is rejected with `400`.
- **Why:** the previous implementation built the path with
  `os.path.join("captures", filename)` directly from client input and had
  no authentication at all — both a path-traversal (arbitrary file read)
  vulnerability and an unauthenticated data-exposure issue.

### Fix 6 — Validate uploaded video filenames (AUDIT_REPORT.md 5.6)
**File:** `app/routes/infractions.py`

- Added a shared `_save_uploaded_video()` helper used by both
  `/upload-video` and `/upload-video-redlight`, which:
  - whitelists the extension (`.mp4`, `.avi`, `.mov`),
  - **never** uses the client-supplied filename for the on-disk path —
    generates `f"{uuid4().hex}{suffix}"` instead,
  - streams the upload to disk in 1MB chunks with a hard 500MB cap,
    deleting the partial file and returning `413` if exceeded.
- Removed the now-unused `shutil` import (the manual `shutil.copyfileobj`
  save logic was replaced by the streaming writer above).
- **Why:** the previous code wrote to `f"videos/{file.filename}"` verbatim
  — a path-traversal risk on write, with no extension or size limits.

### Fix 7 — Load ML models once at startup (AUDIT_REPORT.md 4.1, CRITICAL)
**Files:** `app/main.py`, `ml/detector.py`, `ml/red_light_detector.py`

- `ml/detector.py`: added a module-level singleton and `get_detector()`
  factory; `process_video()` now calls `get_detector()` + `detector.reset()`
  instead of constructing a new `TrafficDetector()` (which reloads YOLOv8s,
  the plate-detection YOLO, and the ONNX OCR session from disk) on every
  call.
- `ml/red_light_detector.py`: same pattern via `get_redlight_detector()`.
  `RedLightDetector.reset()` was extended to optionally accept
  `stop_line_y`/`crossing_direction` overrides, since the singleton can no
  longer be reconstructed per-call to change those parameters — reusing the
  loaded model while still letting each video request its own crossing
  direction.
- `app/main.py`: added a `@app.on_event("startup")` handler that calls both
  `get_detector()` and `get_redlight_detector()` once, so the models are
  loaded when the server starts rather than on the first (or every)
  request.
- **Why:** this was flagged as the textbook "load-per-request" anti-pattern
  — every video upload was paying the full model-load cost again.

### Fix 8 — Fix cross-video vehicle ID collision (AUDIT_REPORT.md 3.1, CRITICAL)
**Files:** `ml/detector.py`, `ml/red_light_detector.py`, `app/routes/infractions.py`

- Both `TrafficDetector._get_custom_id()` and
  `RedLightDetector._get_custom_id()` now prefix the sequential ID with an
  8-character hash of the video source filename (`_video_ref()`), e.g.
  `"a1b2c3d4-VH-001"` instead of a bare `"VH-001"`.
- Added a clarifying comment in `_enregistrer_infractions()`
  (`app/routes/infractions.py`) stating explicitly that `plaque` is a
  per-video tracking label, not a durable cross-video identity — only
  `plaque_reelle` (the OCR-read plate) plays that role.
- Applied the same namespacing to `RedLightDetector` for consistency, even
  though the fix spec only listed `ml/detector.py` — it's the identical bug
  pattern in the sibling module.
- **Why:** the ID counter previously restarted at `001` for every video,
  and `_enregistrer_infractions()` looks up/creates the `Vehicule` row by
  that exact string — so the first tracked vehicle in *every* video became
  `"VH-001"` and got silently merged into the same database row as the
  first vehicle from every other video ever processed.
- **What this does NOT fix (deferred, see below):** it does not merge the
  separate `VH-xxx` (speed) and `VHR-xxx` (red-light) ID spaces for the
  *same* physical vehicle in the *same* video (AUDIT_REPORT.md Weakness
  3.2) — that requires the larger single-pass pipeline integration already
  sketched in `red_light_detector.py`'s own comments, which is out of scope
  for a critical/quick fix pass.

---

## Manual Actions Required (cannot be automated from here)

These require repository/production access this session does not have, or
are operational decisions for the project owner:

- [ ] **Rotate the PostgreSQL password** used in the (now-removed-from-source)
      connection string, and update it in each environment's real `.env`.
- [ ] **Generate a new `SECRET_KEY`** (`openssl rand -hex 32`) and set it in
      each environment's real `.env` — every JWT issued under the old key
      should be considered forgeable and must expire/be superseded.
- [ ] **Rotate the Superset `admin`/`admin` service credentials**
      (`app/routes/superset_client.py` still hardcodes them — this file was
      *not* in the Phase 1 fix list and remains a known open item; see
      "What Was NOT Changed" below).
- [ ] `git rm --cached .env` (and any other now-`.gitignore`d files still
      tracked from before this fix) and commit that removal.
- [ ] Remove `.env` from git history entirely using `git filter-repo` or
      the BFG Repo-Cleaner, since the plain `git rm --cached` above only
      stops tracking it going forward — the secret remains recoverable from
      old commits otherwise.
- [ ] Force-push the rewritten history **with the team's explicit
      awareness** (this rewrites commit hashes for everyone with a clone).
- [ ] **Bootstrap the first admin account.** Because `/register` now always
      creates `role: "agent"` and `/create-user` (which can create admins)
      itself requires an existing admin, there is currently no way to
      create the very first admin account through the API. Seed one
      directly in the database (e.g. a one-off script calling
      `hash_password()` and inserting a row with `role="admin"`), then use
      that account's token to call `/create-user` for any further
      privileged accounts.
- [ ] Copy `.env.example` to `.env` in every environment and fill in real
      values — the app will now refuse to start (`RuntimeError`) until
      `DATABASE_URL` and `SECRET_KEY` are both set.

---

## Verification Checklist

- [x] All 7 modified Python files pass `python -m py_compile` (syntax-valid)
      and `ast.parse()` — verified in this session using system Python 3.12,
      since the project's own `.venv` was built for a Python 3.14
      interpreter no longer present on this machine and could not be
      invoked to run a full import/runtime check.
- [ ] **Not verified in this session (requires a working environment):**
      app actually starts against a real PostgreSQL instance and fails
      clearly if `.env` is missing; `/register` creates only `agent`
      accounts end-to-end; `/captures` rejects `../` traversal attempts
      against a real file layout; models visibly load once at startup
      (single log/latency spike) rather than per upload; two videos
      processed back-to-back produce non-colliding vehicle IDs. These
      should be exercised manually or via the automated tests recommended
      in `AUDIT_REPORT.md` Category 7 before this is considered
      production-verified.

---

## What Was NOT Changed and Why

Everything below is a real finding in `AUDIT_REPORT.md` that was
deliberately left untouched in this pass, because it was outside the
explicit Phase 1 CRITICAL-fix scope:

- **Weakness 3.2** (duplicate `Vehicule` rows between the speed and
  red-light pipelines for the same physical vehicle) — requires the larger
  single-pass tracker integration, not a quick fix.
- **Weakness 3.3** (frontend calling backend endpoints that don't exist:
  `/dashboard/*`, `/video/*`, `/profile/*`, `/auth/refresh`) — a
  product/scope decision, not a Phase 1 item.
- **Weakness 3.4** (synchronous video processing inside the request
  handler) and **Weakness 4.2** (no frame skipping/resizing) — Phase 2
  performance work.
- **Weakness 2.4** (`cap.release()` not wrapped in `try/finally`) — flagged
  in the audit as MAJOR, not in the 8-item Phase 1 list; still open.
- **Weakness 5.7** (hardcoded Superset `admin`/`admin` credentials in
  `app/routes/superset_client.py`) and **5.8** (wildcard CORS) — not in the
  Phase 1 file list; both remain hardcoded/permissive.
- **Weakness 4.3/4.4** (multiple commits per infraction; no pagination on
  list endpoints) and **Category 6** (no Alembic migrations, missing FK
  indexes) — Phase 2 database/performance work.
- **Category 7** (zero automated tests) — no tests were added in this pass;
  the verification checklist above is manual/static only.
- **Category 9** (unpinned dependencies, missing explicit `requests`
  dependency, stray `requirements.zip`) and **Category 10** (no
  Dockerfile/docker-compose) — untouched.
- **Weakness 2.5** (`email` typed `str` instead of `EmailStr`) — untouched;
  registration still accepts any string as an email.

These are all still open and tracked in `AUDIT_REPORT.md`; this report only
covers the 8 fixes explicitly scoped for Phase 1.
