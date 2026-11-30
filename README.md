# Southern Harvest platform

Customer-specific implementation for Southern Harvest Group (fictional ANZ agribusiness exporter), worked by the 12-persona SnowBots crew.

## Layout

| Folder | Act | Jira |
|---|---|---|
| `platform/` | Platform foundation (blueprints) | [SLS-19](https://snowflakecomputing.atlassian.net/browse/SLS-19), [SLS-21](https://snowflakecomputing.atlassian.net/browse/SLS-21) |
| `migration/` | Azure SQL/Synapse to Snowflake | [SLS-20](https://snowflakecomputing.atlassian.net/browse/SLS-20) |
| `weather/` | Marketplace weather data | [SLS-18](https://snowflakecomputing.atlassian.net/browse/SLS-18) |
| `agent/` | Semantic view and Cortex agent | [SLS-17](https://snowflakecomputing.atlassian.net/browse/SLS-17) |

Each folder has `dev/`, `test/` and `prod/`.

## Documentation

- **Specs** - [docs/specs/](docs/specs/) - Technical blueprints written before implementation
- **Runbooks** - [docs/runbooks/](docs/runbooks/) - Post-deployment guides for this customer
- **Playbooks** - [southern-harvest-factory](https://github.com/sfc-gh-makukreja/southern-harvest-factory) - Reusable crew patterns (moved to factory repo)

## Promotion

Branch -> PR -> Verifier checks in DEV, then TEST -> human approves merge -> Deployer applies to PROD.

Environments are databases `SOUTHERN_HARVEST_DEV`, `_TEST` and `_PROD` in one account, with a role per environment. Epic: [SLS-16](https://snowflakecomputing.atlassian.net/browse/SLS-16).

## Rules

- No credentials in this repo. Use `cortex secret`.
- Every change references an SLS ticket in the branch name and PR title.
