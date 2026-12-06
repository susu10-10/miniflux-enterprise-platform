# SEC-008 Main Branch Protection

Experiment ID: SEC-008
Objective: Prevent direct pushes to the main branch.
Hypothesis: Blocking direct pushes to the main branch to help ensure that all changes are reviewed and approved before being merged into the production environment.
Environment: local kind 
Test: ![Security - Main Branch Protection](SEC-008-main-branch-protection.png)
Evidence: 
```
suu@SU-FLEX:~/miniflux-ep$ git status
On branch main
Your branch is ahead of 'origin/main' by 1 commit.
  (use "git push" to publish your local commits)

Changes not staged for commit:
  (use "git add/rm <file>..." to update what will be committed)
  (use "git restore <file>..." to discard changes in working directory)
        modified:   README.md
        deleted:    scratch-secret.txt

no changes added to commit (use "git add" and/or "git commit -a")
suu@SU-FLEX:~/miniflux-ep$ git push origin main
Enumerating objects: 4, done.
Counting objects: 100% (4/4), done.
Delta compression using up to 4 threads
Compressing objects: 100% (2/2), done.
Writing objects: 100% (3/3), 344 bytes | 344.00 KiB/s, done.
Total 3 (delta 0), reused 0 (delta 0), pack-reused 0
remote: This repository moved. Please use the new location:
remote:   git@github.com:susu10-10/miniflux-enterprise-platform.git
remote: error: GH013: Repository rule violations found for refs/heads/main.
remote: Review all repository rules at https://github.com/susu10-10/miniflux-enterprise-platform/rules?ref=refs%2Fheads%2Fmain
remote: 
remote: - Changes must be made through a pull request.
remote: 
To github.com:susu10-10/fluxmini-ep.git
 ! [remote rejected] main -> main (push declined due to repository rule violations)
error: failed to push some refs to 'github.com:susu10-10/fluxmini-ep.git'
```
Result: ![Security - Main Branch Protection](SEC-008-main-branch-protection.png)