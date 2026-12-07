# Working together on Project Apex

How the two of us share the project on GitHub, each with our own Claude Code. Read [docs/PRD.md](docs/PRD.md) first for what the game is.

Repo: https://github.com/ParsanjeetSingh312/PROJECT-APEX (public)

---

## Part 1: one-time setup

### The repo owner does this
1. Ask your friend for his **GitHub username**.
2. On GitHub, open the repo, then **Settings → Collaborators → Add people**. Type his username and send the invite.
3. Send him the `reference/` folder **privately** (a zip on Google Drive or Discord). It is kept out of the repo on purpose: those are other people's images and the repo is public.
4. *(Optional, recommended)* **Settings → Branches → Add branch protection rule** for `main`: tick "Require a pull request before merging". Then nobody can push straight to `main` by accident.

### The friend does this
1. Accept the invite (GitHub email or https://github.com/notifications).
2. Install:
   - **Git** and **Git LFS** (https://git-scm.com, https://git-lfs.com). Then run `git lfs install` once.
   - **Godot 4.7.2-stable**, standard build, not .NET: https://godotengine.org/download/archive/. It must be **exactly 4.7.2**, because other versions rewrite the scene files.
   - **Claude Code** (the desktop app or the CLI): https://claude.com/claude-code
   - *(Optional)* VS Code with godot-tools, and GitHub Desktop if you prefer buttons to commands. See [docs/TOOLS.md](docs/TOOLS.md).
3. Download the project:
   ```powershell
   git clone https://github.com/ParsanjeetSingh312/PROJECT-APEX.git
   ```
4. Put the `reference/` folder you were sent inside the project folder. Git ignores it automatically.
5. Tell Claude where Godot is. In PowerShell (it remembers this for new windows):
   ```powershell
   [Environment]::SetEnvironmentVariable("GODOT", "C:\path\to\Godot_v4.7.2-stable_win64_console.exe", "User")
   ```
6. Open `game/project.godot` in Godot once (the first open imports everything), then press **Play**. You should be driving on the Miami track.
   Check that everything works on your PC by running all the tests (about 5 minutes). Compare with the results in `docs/features/*/testing.md` (2 car checks fail on purpose right now; see the PRD's known issues):
   ```powershell
   & .\game\tests\run_all.ps1
   ```
7. Open Claude Code **in the `PROJECT-APEX` folder**. It reads [CLAUDE.md](CLAUDE.md) automatically, so it follows the same rules as the owner's Claude. A good first message:
   > Read docs/PRD.md and tell me where the project is and what I could work on.

---

## Part 2: the everyday loop

```
pull  →  branch  →  build with Claude  →  commit  →  push the branch  →  pull request  →  partner reviews  →  merge
```

1. **Say what you're taking**, in Discord or as a GitHub issue ("I'm doing P3.5 lap timer"). Never both on the same task or the same scene.
2. **Get the latest work:**
   ```powershell
   git checkout main
   git pull
   ```
3. **Make a branch** named after the task:
   ```powershell
   git checkout -b p3.5-lap-timer
   ```
4. **Build with Claude.** It proposes, you say yes, it builds, runs the game and shows screenshots.
5. **Commit** (Claude can do this when you agree):
   ```powershell
   git add -A
   git commit -m "P3.5: lap timer with 3 sectors"
   ```
6. **Push the branch:**
   ```powershell
   git push -u origin p3.5-lap-timer
   ```
7. **Open a pull request** on GitHub (it shows a "Compare & pull request" button). Write what changed and add a screenshot.
8. **Your partner reviews it:** pulls the branch, plays it, and comments or approves. Then click **Merge**, and delete the branch.
9. Both of you run `git checkout main` and `git pull`.

When you come back to your own Claude, it starts with `git pull`, so it sees your partner's merged work.

---

## Part 3: rules that prevent trouble

| Rule | Why |
|---|---|
| Same Godot version (4.7.2) on both PCs | Other versions rewrite `.tscn` and `project.godot`, which causes conflicts |
| One person per `.tscn` at a time | Scene files are text but merge badly; fix one person's version, don't mix |
| Split by area: one on the **track**, one on the **car**, or one on **Tech**, one on **Art & Audio** | You rarely touch the same files |
| Never edit `game/tracks/miami/miami_greybox.tscn` by hand | It's generated from `tools/track_gen/miami_layout.py` |
| Never commit `reference/` | Other people's images; the repo is public |
| Big files (`.blend`, `.glb`, `.png`, audio) go through Git LFS | Already set up in `.gitattributes`; just run `git lfs install` once |
| Pull before you start, push when you finish | Keeps you both close to the same version |
| Docs change with the code | Your partner and their Claude read the docs to understand your work |

## If you get a merge conflict
1. Don't panic. Nothing is lost.
2. Ask Claude: *"I have a merge conflict, explain it and help me fix it."*
3. For a `.tscn` conflict, keep one person's whole version of the file (`git checkout --theirs <file>` or `--ours`), then redo the other person's small change in the Godot editor.
4. For a generated track, run the generator again instead of merging.

## Who does what (suggested)
From the [Roadmap](docs/ROADMAP.md): one of you leans **Tech** (physics, code, AI), the other **Art & Audio** (Blender, textures, sound). Swap for one task in every phase so you both learn both sides.
