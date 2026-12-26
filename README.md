# repo-setup

One command to create a personal GitHub repo with the same settings every time.

## Install (once per machine)

Needs `git` and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`.

Replace `~/path/to/your/projects` with the folder where you keep your code.

```bash
gh repo clone jbartels/repo-setup ~/path/to/your/projects/repo-setup
~/path/to/your/projects/repo-setup/install.sh
```

This links `new-repo` into `~/.local/bin`, which must be on your `PATH`.

## Use

New project (it is created inside the current folder, so go to your projects folder first):

```bash
new-repo my-project
```

It asks whether the repo should be public or private. To skip the question, pass
`--private` or `--public`:

```bash
new-repo --private my-project
```

```bash
new-repo --public my-project
```

Without a terminal to ask in, one of the two flags is required.

Apply the settings to repos you already have:

```bash
new-repo --apply repo-one repo-two
```

Add `--dry-run` to either form to see what it would do without changing anything.

## What gets set

| Area | Setting |
|---|---|
| Visibility | `--public` or `--private`, otherwise you are asked (`--apply` never changes it) |
| Merging | Squash only; PR title and body become the commit message |
| Branches | Deleted after merge; "Update branch" offered on PRs |
| Default branch | Changes need a PR; no force pushes or deletion; 0 approvals |
| Security | Dependabot alerts; secret scanning and push protection on public repos |
| Features | Wiki and Projects off |

The default branch rules have no bypass, so they apply to you too.

`--apply` turns the wiki and Projects off on existing repos, which hides any
content they hold until you turn them back on. It only changes settings and the
ruleset named `default-branch`; it adds no files and leaves other rulesets and
classic branch protection alone.

Branch rules on private repos need GitHub Pro.

GitHub can take up to a minute to show changed settings, so wait before checking them.

## Day to day

```bash
git switch -c feature/short-desc
```

Commit, push, open a PR, then squash merge it.

## Changing things

| To change | Edit |
|---|---|
| Merge and feature settings | `settings/repo.json` |
| Branch rules | `settings/ruleset.json` |
| Public-repo security | `settings/public-security.json` |
| Files every new repo starts with | `starter/` |
| PR and issue templates | `starter/.github/` |

After changing a setting, run `./test.sh`, merge your PR, pull, and run
`new-repo --apply <name>` on any existing repo you want to bring up to date.
Starter files are only copied into new repos.

## If something fails partway

If the repo was created but a settings step failed, fix the cause and run
`new-repo --apply <name>`.
