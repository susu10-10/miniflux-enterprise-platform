# SEC-008: Main Branch Protection

- **Experiment ID:** SEC-008
- **Objective:** To block direct pushes to the `main` branch so every change goes through a Pull Request.
- **Hypothesis:** With branch protection turned on for `main`, running `git push origin main` directly should be rejected by GitHub.
- **Environment:** GitHub repository (`susu10-10/miniflux-enterprise-platform`, branch `main`)
- **Test:** Tried pushing a local commit straight to `main` via `git push origin main`.
- **Expected Result:** GitHub rejects the push with a rule violation requiring a pull request.
- **Actual Result:** PASS — GitHub blocked the push with `GH013: Repository rule violations found for refs/heads/main` (`Changes must be made through a pull request`).

## Evidence

![Security - Main Branch Protection](SEC-008-main-branch-protection.png)

```text
<user>@<host>:~/miniflux-ep$ git status
On branch main
Your branch is ahead of 'origin/main' by 1 commit.
  (use "git push" to publish your local commits)

Changes not staged for commit:
  (use "git add/rm <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
        modified:   README.md
        deleted:    scratch-secret.txt

no changes added to commit (use "git add" and/or "git commit -a")
<user>@<host>:~/miniflux-ep$ git push origin main
Enumerating objects: 4, done.
Counting objects: 100% (4/4), done.
Delta compression using up to 4 threads
Compressing objects: 100% (2/2), done.
Writing objects: 100% (3/3), 344 bytes | 344.00 KiB/s, done.
Total 3 (delta 2), reused 0 (delta 0), pack-reused 0
remote: error: GH013: Repository rule violations found for refs/heads/main.
remote: Review all repository rules at https://github.com/susu10-10/miniflux-enterprise-platform/rules?ref=refs%2Fheads%2Fmain
remote:
remote: - Changes must be made through a pull request.
remote:
To github.com:susu10-10/miniflux-enterprise-platform.git
 ! [remote rejected] main -> main (push declined due to repository rule violations)
error: failed to push some refs to 'github.com:susu10-10/miniflux-enterprise-platform.git'
```
