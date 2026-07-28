# TrafficGuard-BI — Project Organization Report
## Date: 2026-07-28

This report documents the repository reorganization done to prepare
TrafficGuard-BI for its first clean GitHub push, following on from
`AUDIT_REPORT.md` and `FIX_PHASE1_REPORT.md`.

---

## Directory Structure — Before and After

**Before:**
```
Mourad KADRAOUI_Zakarya ZAIR (1)/
├── AUDIT_REPORT.md
├── FIX_PHASE1_REPORT.md
├── L'article/
│   └── Article.pdf
└── Projet/
    ├── back-end/     (own git repo, remote: github.com/mouradkadraoui84/traffic-guard)
    └── front-end/
```

**After:**
```
Mourad KADRAOUI_Zakarya ZAIR (1)/
├── README.md                    ← new root README
├── .gitignore                   ← new root .gitignore
├── AUDIT_REPORT.md
├── FIX_PHASE1_REPORT.md
├── ORGANIZATION_REPORT.md       ← this file
│
├── back-end/                    (moved from Projet/back-end — git repo intact, see below)
│   ├── .gitignore
│   ├── .dockerignore            ← new
│   ├── .env.example
│   ├── Dockerfile               ← new
│   ├── docker-compose.yml       ← new
│   ├── download_models.py       ← new
│   ├── seed_admin.py            ← new
│   ├── README.md                (unchanged — kept as-is, it was already strong)
│   ├── requirements.txt         (versions pinned)
│   ├── app/
│   └── ml/
│       └── weights/
│           └── .gitkeep         ← new
│
├── front-end/                   (moved from Projet/front-end — unchanged otherwise)
│
└── article/                     (moved/renamed from L'article)
    ├── README.md                ← new
    └── Article.pdf
```

`Projet/` and `L'article/` no longer exist — both were removed once their
contents were relocated. The move was done with PowerShell `Move-Item` (git
bash's `mv` hit a permission error, likely OneDrive-related, on the first
attempt against `back-end/`); the retry succeeded and preserved `back-end`'s
`.git` directory, full commit history, and configured remote intact
(verified with `git log`/`git remote -v` post-move).

---

## Files Created

| File | Purpose |
|---|---|
| `README.md` (root) | Ties the three directories together; quick-start for both backend and frontend |
| `.gitignore` (root) | OS/editor cruft + a belt-and-suspenders `.env` exclusion |
| `article/README.md` | Describes the paper: title, authors, abstract |
| `back-end/Dockerfile` | Production image: `python:3.11-slim` + `libgl1`/`libglib2.0-0` for OpenCV, installs `requirements.txt`, runs via `uvicorn` |
| `back-end/.dockerignore` | **Added beyond the original spec** — without it, `COPY . .` in the Dockerfile would have copied `.venv/` (a Windows-native venv, non-functional in a Linux container), `.git/`, and all runtime data into the image |
| `back-end/docker-compose.yml` | Wires the API + a `postgres:14` service together; also bind-mounts `ml/weights/` so downloaded model weights are visible to the container without baking them into the image |
| `back-end/download_models.py` | Fetches/checks model weights — see the important caveat below |
| `back-end/seed_admin.py` | Bootstraps the first admin account (interactive prompt for email/nom/prenom/password) |
| `back-end/ml/weights/.gitkeep` | Keeps the now-empty (gitignored-contents) directory present in git |

## Files Modified

| File | Change |
|---|---|
| `back-end/requirements.txt` | Every dependency pinned to the exact version found installed in the project's own `.venv/Lib/site-packages/*.dist-info` (fastapi 0.136.1, sqlalchemy 2.0.49, ultralytics 8.4.47, opencv-python 4.13.0.92, etc. — see the file for the full list); added `requests==2.33.1`, which was previously imported by `app/routes/superset_client.py` but never declared |
| `back-end/.env.example` | Added `POSTGRES_USER`/`POSTGRES_PASSWORD`/`POSTGRES_DB` for `docker-compose.yml`, with a comment explaining these must stay in sync with `DATABASE_URL`, and that `DATABASE_URL`'s host must be `db` (not `localhost`) when running via Docker Compose |

## Files Removed

| File | Reason |
|---|---|
| `back-end/requirements.zip` (26MB) | Stray committed archive with no documented purpose (`AUDIT_REPORT.md` Weakness 9.3) — deleted from the working tree; still needs to be dropped from git history if a clean history is not started (see below) |

---

## Important Caveats — Please Read Before Pushing

### 1. The Phase 1 manual actions are still outstanding
`FIX_PHASE1_REPORT.md` documented several manual steps that were **not**
done automatically (credential rotation, removing `.env` from git history)
because they require decisions/access only you have. Reorganizing the
repository does not substitute for them — if anything, this is the natural
moment to do them, since you're about to push. At minimum: rotate the
PostgreSQL password and generate a new `SECRET_KEY` before this goes anywhere
near a public remote.

### 2. `back-end/` has its own git history that predates this reorganization — you need to decide what to do with it
`back-end/.git` still exists (it moved along with the directory) and points
to `origin = https://github.com/mouradkadraoui84/traffic-guard.git`, with 3
commits — one of which contains the leaked `.env` from `AUDIT_REPORT.md`
Weakness 5.1. `front-end/` and `article/` have **no** git repository at all.
This means there is currently no single git repo covering the new unified
`back-end/ + front-end/ + article/` layout — you have three options:

- **Option A — start a single clean history for the whole monorepo
  (recommended for "a clean, professional push"):** discard `back-end/`'s
  existing 3-commit history (it needed scrubbing for the leaked secret
  anyway) and start fresh with everything already organized:
  ```bash
  # From the repository root:
  rm -rf back-end/.git
  git init
  git add .
  git status   # review — confirm no .env, .venv/, *.pt, *.onnx, videos/, captures/ are staged
  git commit -m "chore: initial commit — organized TrafficGuard-BI monorepo"
  git remote add origin https://github.com/<your-username>/traffic-guard.git
  git push -u origin main
  ```
- **Option B — preserve `back-end`'s existing 3 commits**, using
  `git filter-repo --to-subdirectory-filter back-end` to rewrite that
  history so it lives under a `back-end/` prefix, then merging it into a
  fresh root repo. This is meaningfully more advanced and still requires the
  same history-scrubbing step from `FIX_PHASE1_REPORT.md` first (the leaked
  secret is still in there) — only worth it if those 3 commits have value
  you want to keep.
- **Option C — keep `back-end` as its own separate repo** (push it alone,
  after credential rotation + history scrubbing) and create separate
  repos/remotes for `front-end` and `article` if you want them on GitHub
  too, rather than one monorepo.

**I did not run any of the commands above** — same as in
`FIX_PHASE1_REPORT.md`, git history operations are left for you to review
and execute deliberately, since `rm -rf back-end/.git` is irreversible.

### 3. `download_models.py`'s plate-model URL is unverified
The URL for `license-plate-finetune-v1n.pt` in `download_models.py`
(`huggingface.co/morsetechlab/yolov11-license-plate-detection`) was supplied
as an example in the request that produced this script — it has **not**
been confirmed to actually host this project's specific fine-tuned weights,
since that's a custom model, not a stock public asset. The script logs a
warning when it runs and fails loudly if the download doesn't work; treat it
as a starting point, and point `PLATE_MODEL_URL` at wherever you actually
host your real weights (a GitHub release asset is a common choice for a
model this size).

### 4. `ml/weights/yolov8n.pt` appears to be unused
A repo-wide search found no reference to `yolov8n.pt` anywhere in
`ml/detector.py` or `ml/red_light_detector.py` (both default to
`yolov8s.pt`). It's still present in `ml/weights/` and still gitignored
going forward, but it wasn't added to `download_models.py` since nothing in
the code loads it. Worth confirming whether it's dead weight (in both
senses) or reserved for a feature not yet wired up.

### 5. README claims an MIT license, but no `LICENSE` file was added
The root `README.md` includes a `## License MIT` section as given in the
request. Actually licensing a repository is a decision for the project
owner(s) (here, apparently a university-supervised project, where
institutional policy may matter) — I did not create a `LICENSE` file
unprompted. If MIT is genuinely the intended license, add a standard MIT
`LICENSE` file at the root to back up that claim; otherwise update or remove
that section of the README.

---

## Manual Git Commands — Summary Checklist

Regardless of which option (A/B/C) you choose above:

```bash
# Before staging anything, confirm the gitignores are actually excluding
# what they should:
cd back-end && git check-ignore -v .env .venv ml/weights/yolov8s.pt videos captures
```

Then follow the commands under whichever option you picked in section 2.

---

## Verification Checklist

- [x] `back-end/`, `front-end/`, `article/` all present at the repository root
- [x] `Projet/` and `L'article/` removed
- [x] `back-end`'s git repo (history + remote) survived the move intact
- [x] `back-end/.env` is gitignored (not deleted — still needed locally) and
      `.env.example` has placeholders only, now including the Postgres
      compose variables
- [x] `requirements.zip` removed from the working tree
- [x] Model weights (`*.pt`, `*.onnx`) remain gitignored; `ml/weights/.gitkeep`
      keeps the directory itself present in git
- [x] `requirements.txt` fully version-pinned, `requests` added explicitly
- [x] Dockerfile + `.dockerignore` + docker-compose.yml present and mutually
      consistent (weights volume-mounted, not baked into the image)
- [x] Root README ties all three directories together with a working
      quick-start for both stacks
- [ ] **Not done — requires your decision:** which git-history option (A/B/C)
      to use before the actual `git push`
- [ ] **Not done — requires your access:** the credential rotation and
      history-scrubbing steps from `FIX_PHASE1_REPORT.md`
