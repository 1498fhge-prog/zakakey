# ZakaKey — License Key System (100% free, GitHub-hosted)

A complete, self-hosted activation system for iOS tweaks / modded apps:

| Component | What it does | Cost |
|---|---|---|
| **Control panel** (`docs/`) | Generate / disable / renew / delete keys | GitHub Pages — free |
| **Database** (`docs/data/keys.json`) | Stores SHA-256 fingerprints only | Git repo — free |
| **`ZakaKey.dylib`** | Checks the key inside the app at launch | GitHub Actions build — free |

**No server, no database service, no credit card.** Everything runs on GitHub's free tier.

## ✅ Live now

| What | URL |
|---|---|
| Control panel | https://1498fhge-prog.github.io/zakakey/ |
| Repository | https://github.com/1498fhge-prog/zakakey |
| Latest dylib build | https://github.com/1498fhge-prog/zakakey/releases/latest |

The dylib is built on a free Ubuntu runner (clang + iOS SDK + ld64.lld) — no macOS queue, no macOS minutes.

---

## How it works

```
  Admin                    GitHub                    iPhone
    │                        │                         │
    ├─ opens panel ─────────►│                         │
    ├─ generates a key ─────►│ keys.json (+fingerprint)│
    │                        │                         │
    │                        │◄──── GET keys.json ─────┤ dylib
    │                        ├───── fingerprints ─────►│
    │                        │                         ├─ hash(typed key) == hash in file ?
    │                        │                         └─ ✅ unlocked / ❌ lock screen
```

The file **never** contains a raw key — only `SHA256(normalized_key + salt)`.
Even if someone downloads `keys.json`, they cannot extract a single working key,
and they cannot forge one either (they'd have to invert SHA-256).

---

## Setup (5 minutes)

### 1. Create the repo

1. Create a new **public** repository on GitHub, e.g. `ZakaKey`.
2. Upload everything in this folder (keep the folder structure — `.github/` matters).

```bash
git init
git add .
git commit -m "ZakaKey init"
git branch -M main
git remote add origin https://github.com/<YOU>/ZakaKey.git
git push -u origin main
```

### 2. Turn on GitHub Pages

**Settings → Pages → Build and deployment → Source: `GitHub Actions`**

Wait ~1 minute. Your panel will be live at:

```
https://<YOU>.github.io/ZakaKey/
```

### 3. Create a token and sign in

1. Open <https://github.com/settings/tokens/new?scopes=repo&description=ZakaKey%20Panel>
2. Scope: **`repo`** (or fine-grained → *Contents: Read and write*)
3. Copy the token, open the panel, paste `username/ZakaKey` + the token.

> The token stays in your browser's local storage only. It never leaves your device.

### 4. Generate your first key

Fill the form → **توليد / Generate** → copy the keys.

⚠️ **This is the only time you will ever see them.** Only fingerprints are stored.
Lost key = generate a new one.

---

## Build the dylib

Push any change inside `dylib/` (or run the workflow manually):

**Actions → Build dylib → Run workflow**

The build automatically injects your repo's real `keys.json` URL, then:

- uploads `ZakaKey.dylib` as a build artifact
- creates a Release tagged `build-<n>` containing the dylib

Download it from **Releases**.

### Local build (macOS)

```bash
cd dylib
ZAKAKEY_URL="https://raw.githubusercontent.com/<YOU>/ZakaKey/main/docs/data/keys.json" \
  ./build.sh
```

---

## Inject into your app / IPA

1. Unzip the IPA → `Payload/YourApp.app/`
2. Create `Frameworks/` inside the `.app` (if missing) and copy `ZakaKey.dylib` there.
3. Add the load command to the binary:

```bash
# with insert_dylib
insert_dylib --inplace --weak @executable_path/Frameworks/ZakaKey.dylib \
  Payload/YourApp.app/YourApp

# or with optool
optool install -c load -p @executable_path/Frameworks/ZakaKey.dylib \
  -t Payload/YourApp.app/YourApp
```

4. Re-sign everything:

```bash
ldid -S Payload/YourApp.app/YourApp
ldid -S Payload/YourApp.app/Frameworks/ZakaKey.dylib
# or just sign the whole IPA with ESign / Sideloadly / TrollStore
```

5. Rezip `Payload/` into a new `.ipa`.

---

## What the user sees

On first launch the app is covered by a lock screen:

- `ZAKA-XXXX-XXXX-XXXX` input field
- **Activate** button
- Device ID with a *Copy* button (send it to you if the key is device-locked)

On success the window disappears and the app runs normally.
The result is cached for **72 hours** so the app still works offline —
after that it re-checks silently in the background.

Error states are already localized: *invalid · disabled · expired · bound to another device · no connection*.

---

## Panel features

- 🔢 **Bulk generate** (up to 50 at once)
- ⏳ **Duration**: 1 / 3 / 10 / 30 / 90 / 180 / 365 days or lifetime
- 📱 **Device lock** — bind a key to one UDID
- 📝 **Notes** — customer name next to each key
- 🔁 **Renew** (adds the key's original duration) · **Enable/Disable** · **Delete** (permanent revoke)
- 🔎 Search + status filters
- 🌐 Arabic / English, RTL by default
- 📊 Live counters

Every action is a Git commit, so you get a full audit history for free.

---

## Security notes

| Topic | Detail |
|---|---|
| Raw keys | Never stored. Only `SHA256(key + salt)`. |
| Salt | In `keys.json` → `salt`. **Never change it** after issuing keys, or every existing key dies. |
| Token | Lives in your browser only. Use a **fine-grained** token limited to this one repo if you want maximum safety. |
| Repo visibility | Can be public — the file is safe to expose. Making it private is even better (raw URL then needs a token, so keep it public unless you know what you're doing). |
| CDN cache | GitHub caches for a few minutes — a disabled key can take up to ~5 min to stop working. |
| Client-side bypass | Like every client-side license check, a determined reverse-engineer can patch the dylib. That's true of all of them; this one stops 99% of casual sharing. |

---

## Troubleshooting

**"Invalid key" even though it's correct**
The key is normalized (uppercase, dashes/spaces stripped) before hashing, so formatting is not the issue.
Check that the salt in `keys.json` hasn't changed, and that you're editing the same repo/branch the dylib points to.

**Panel says "Login failed"**
Token must have `repo` scope (or fine-grained *Contents: Read & write*) **on that specific repo**.

**Build fails on Actions**
Make sure the workflow has `permissions: contents: write` (already set) and that the repo isn't archived.

**The lock screen never appears**
The dylib must be loaded — verify the load command with:
```bash
otool -L Payload/YourApp.app/YourApp | grep ZakaKey
```

---

## File map

```
.
├── docs/                     ← GitHub Pages root
│   ├── index.html            panel UI
│   ├── app.js                panel logic (GitHub API client)
│   ├── style.css
│   └── data/keys.json        ← the database
├── dylib/
│   ├── ZakaKey.h / .m        verification core + cache
│   ├── ZakaKeyUI.m           activation window
│   ├── build.sh              clang build (CI)
│   └── Makefile              theos build
├── tools/genkey.html         offline key generator (optional)
└── .github/workflows/
    ├── build.yml             compiles the dylib → Releases
    └── pages.yml             deploys the panel
```
