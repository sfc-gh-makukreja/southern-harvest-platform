# Lessons Learned

Cross-ticket lessons from Southern Harvest activation.

## SLS-19: Platform Foundation
No lessons recorded (ticket completed without crew corrections or blockers).

## SLS-22: Dashboard Artifacts

### 1. Spec File Must Be Written Before Hand-Off
**Cause:** spec  
**What happened:** Triage handed off SLS-22 with `brief.json` only; the spec (`docs/specs/<KEY>-spec.md`, triage.md step 5) was skipped because the pasted instructions omitted it.  
**Rule:** Before handing off, read `bots/triage.md` in the factory and write `docs/specs/<KEY>-spec.md` first, then `brief.json`.

### 2. Branch Naming Convention Must Be Verified in Review
**Cause:** review  
**What happened:** Branch `SLS-22-dashboard-artifacts` was missing the `sfc-gh-makukreja/` prefix required by `factory.toml`. Reviewer approved without flagging the naming convention miss.  
**Rule:** Verify branch name follows `factory.toml` convention (`sfc-gh-makukreja/<KEY>-<slug>`) in the scope/parity checks before approval.

## SLS-17: Cortex Agent
- **Check the push landed.** Rule: after every push run `git status -sb` and `git ls-remote`, never trust `git push -q`. A detached HEAD sent four commits to no branch and review approved code that was not in the PR.
- **Env roles, not SYSADMIN, in deploy files.** Rule: files in `agent/<env>/` run as the environment role with no `USE ROLE` switch and no `GRANT`; privileges the role lacks (CREATE SEMANTIC VIEW, CREATE AGENT, eval privileges) are a human grant request up front.
- **Verified queries must be run, not just validated.** Rule: confirm `verified_query_used` in the agent trace; validation passed on SQL the agent then rejected.
- **Use the named skill from the start.** Rule: load the agent-studio sub-skills before building; the first pass worked from docs and skipped validation and eval, and had to be redone.
