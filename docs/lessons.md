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
