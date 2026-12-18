# Done When (Definition of Done)

An item only counts as **done** when all 5 checks below are true and verifiable in the repo:

1. **Merged through a Pull Request:** No direct commits to `main`.
   - **Verify:** Merged PR link (`https://github.com/<owner>/<repo>/pull/<number>`).
2. **CI pipeline passes:** All automated validation and security jobs go green on the PR before merge (from 11 Dec).
   - **Verify:** Green status checks on the PR's GitHub Actions `Checks` tab.
3. **Evidence is saved in `evidence/`:** Redacted logs, command outputs, digests, or screenshots proving the change works are committed and indexed.
   - **Verify:** Matching file exists in `evidence/` and is linked in the `README.md` Evidence Index.
4. **Reasoning is written down:** The trade-offs or operational steps behind the change are documented.
   - **Verify:** Matching entry exists in `architecture/adr/` (for architecture decisions) or `docs/` / runbooks (for operations).
5. **Zero secrets committed:** No passwords, tokens, private keys, or sensitive env files exist in the diff or Git history.
   - **Verify:** Both Betterleaks (pre-commit + CI) and GitHub Push Protection pass with zero findings.
