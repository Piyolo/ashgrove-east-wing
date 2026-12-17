# Pushing this repository to GitHub

Everything is already committed on branch `main` with an annotated tag `v1.0.0` — you only need to create an empty repository on GitHub and push. **Nothing has been pushed for you.**

Replace these placeholders before running commands:

- `YOUR_GITHUB_USERNAME` — your GitHub username or organization
- `ashgrove-east-wing` — the repository name (any name works; update URLs if you change it)
- `Your Name` / `you@example.com` — your Git author identity (optional, see step 1)

---

## 0. Unpack and check

```bash
unzip ashgrove-repo.zip -d ~/projects/ashgrove-east-wing
cd ~/projects/ashgrove-east-wing

git status            # should be clean, on branch main
git log --oneline     # 3 commits
git tag -n            # v1.0.0
```

The zip/tar includes the `.git` directory, so the history and the `v1.0.0` tag are already there.

## 1. (Optional) Set your Git identity

The existing commits use placeholder author `ASHGROVE: EAST WING <ashgrove@localhost>`. To have your own name on new commits (and optionally on the existing history):

```bash
git config user.name  "Your Name"
git config user.email "you@example.com"
```

If you want **all existing commits** attributed to you, rewrite the three commits before pushing (safe because nothing is pushed yet):

```bash
git rebase --root --exec 'git commit --amend --no-edit --reset-author'
git tag -fa v1.0.0 -m "ASHGROVE: EAST WING v1.0.0"
```

## 2. (Optional) Put your username in the README clone command

The README contains one placeholder URL:

```bash
# replace YOUR_GITHUB_USERNAME with your real GitHub username, e.g.:
sed -i "s/YOUR_GITHUB_USERNAME/octocat/g" README.md   # or edit by hand
git add README.md
git commit -m "docs: use real repository URL in clone instructions"
git tag -fa v1.0.0 -m "ASHGROVE: EAST WING v1.0.0"
```

## 3. Create the GitHub repository and push

### Option A — GitHub CLI (fastest)

```bash
gh auth login                                   # if not already logged in
gh repo create ashgrove-east-wing --public --source=. --remote=origin --push
git push origin v1.0.0                          # pushes the tag -> CI builds + creates the release
```

> `gh repo create --push` pushes `main` and sets `origin`. Push the tag separately (line 3).

### Option B — Create the repo on github.com (web UI)

1. Go to <https://github.com/new>.
2. Repository name: `ashgrove-east-wing`; visibility: Public; **do not** add a README, `.gitignore` or license (the repo already has them).
3. Click **Create repository**, then run the commands GitHub shows, adapted below:

```bash
cd ~/projects/ashgrove-east-wing
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/ashgrove-east-wing.git
git branch -M main
git push -u origin main
git push origin v1.0.0
```

(SSH alternative: `git remote add origin git@github.com:YOUR_GITHUB_USERNAME/ashgrove-east-wing.git`.)

## 4. Release binaries

When you push the tag, `.github/workflows/build.yml` runs on GitHub Actions and automatically creates the **v1.0.0** release with these assets:

- `ashgrove-windows-x64.zip` — Windows x64, single self-contained `ashgrove.exe` + README
- `ashgrove-linux-x64.zip` — Linux x64 binary + README
- `ashgrove-web.zip` — Web build (serve with any static HTTP server)
- `SHA256SUMS.txt`

You can watch it under **Actions → Build**. If you prefer to attach the pre-built files yourself (or Actions is disabled/failed):

**Using GitHub CLI**

```bash
gh release view v1.0.0 --repo YOUR_GITHUB_USERNAME/ashgrove-east-wing   # release may already exist from CI
# If the release does not exist yet (tag push did not trigger CI):
gh release create v1.0.0 --title "ASHGROVE: EAST WING v1.0.0" --generate-notes
gh release upload v1.0.0 \
  ashgrove-windows-x64.zip \
  ashgrove-linux-x64.zip \
  ashgrove-web.zip \
  --clobber
```

**Using the web UI**

1. Open `https://github.com/YOUR_GITHUB_USERNAME/ashgrove-east-wing/releases`.
2. Edit the `v1.0.0` release (or click **Draft a new release**, choose tag `v1.0.0`).
3. Drag `ashgrove-windows-x64.zip`, `ashgrove-linux-x64.zip`, `ashgrove-web.zip` into the attachments box.
4. Click **Update release** / **Publish release**.

Pre-built release assets are provided next to this repo as `ashgrove-v1.0.0-release-assets.zip` (unzip it to get the three platform zips). The Windows `.exe` alone is also available as `ashgrove-windows-x64.zip` if you only want to share that one.

> The Windows exe is an unsigned Godot export: warn users that SmartScreen may show "Windows protected your PC" → *More info → Run anyway*.

## 5. (Optional) Enable GitHub Pages for the Web build

1. On GitHub: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
2. Go to **Actions → Deploy Web build to GitHub Pages → Run workflow** (branch `main`), or push another tag.
3. After it finishes, the game is playable at:

```
https://YOUR_GITHUB_USERNAME.github.io/ashgrove-east-wing/
```

Add that URL to the README/About panel on the repo page (the Web export is single-threaded, so no cross-origin isolation headers or custom server config are required).

## 6. Finishing touches on github.com (optional)

- Add the **About** description: *PS1-style first-person horror short rebuilt in Godot 4.8* and topics `godot`, `gdscript`, `horror-game`, `ps1-style`, `webgl`, `game`.
- Make `main` the default branch (it already is after the first push with `git branch -M main`).
- Replace `YOUR_GITHUB_USERNAME` in `README.md` if you did not do step 2, and commit/push.

## 7. Verify CI locally before pushing (optional)

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/test_game.gd   # expect 107/107
```

CI needs no secrets: `permissions: contents: write` is already declared in the workflow so `GITHUB_TOKEN` can create the release; Actions is enabled by default on new repositories.

---

### Troubleshooting

| Problem | Fix |
|---|---|
| `git push` rejected (non-fast-forward / remote contains work) | You created the GitHub repo *with* a README/license. Delete it and create an empty one, or `git pull --rebase origin main` then push. |
| Tag push did not create a release | Check **Actions** is enabled: repo **Settings → Actions → General → Allow all actions**. Or upload the pre-built zips manually (step 4). |
| CI export fails downloading Godot | The workflow downloads `Godot_v4.8-stable_linux.x86_64.zip` and `Godot_v4.8-stable_export_templates.tpz` from the official Godot 4.8-stable GitHub release; check that release still exists or update `RELEASE_BASE`/names in `.github/workflows/build.yml` and `pages.yml`. |
| Pages 404 | Ensure **Settings → Pages → Source** is *GitHub Actions* and the Pages workflow finished successfully; the first deployment can take a minute. |
| `git` complains about `ashgrove@localhost` | Set your identity (step 1) and optionally rewrite the commits with the rebase command. |
