# Airbnb Snowflake dbt Pipeline

A dbt + Snowflake (`sf`) data pipeline that models Airbnb booking, listing, and host data through a layered (bronze → silver → gold) architecture, with slowly changing dimension (SCD Type 2) tracking via dbt snapshots.

## Project Overview

Raw booking, listing, and host data is ingested from CSV sources into Snowflake, then transformed through three progressively refined layers:

- **Bronze** — raw ingestion, minimal transformation, incremental loads.
- **Silver** — cleaned and enriched data (standardized statuses, computed totals, response-rate buckets).
- **Gold** — analytics-ready: a One Big Table (`obt`), per-entity ephemeral views, dimension snapshots (SCD2 history), and a final fact table joining bookings to current dimension state.

The goal is a pipeline that's both queryable for current-state analytics (fact/dim tables) and capable of answering historical questions (e.g. "what was this listing's price on a given date?") via snapshots.

## Architecture Diagram

```
 Sources/*.csv
       │
       ▼
 Snowflake: AIRBNB.STAGING
 (bookings, hosts, listings)
       │
       ▼
┌─────────────┐   incremental
│   BRONZE    │   (raw ingest)
└─────────────┘
       │
       ▼
┌─────────────┐   cleaned + enriched
│   SILVER    │   (standardized, computed cols)
└─────────────┘
       │
       ▼
┌─────────────┐
│  gold.obt   │   one big table (bookings ⋈ listings ⋈ hosts)
└─────────────┘
       │
       ├──────────────┬──────────────┐
       ▼              ▼              ▼
  ephemeral/      ephemeral/      ephemeral/
  bookings        listings          hosts
       │              │              │
       ▼              ▼              ▼
  dim_bookings    dim_listings    dim_hosts        (snapshots, SCD2)
       │              │              │
       └──────────────┴──────────────┘
                       │
                       ▼
                 gold.fact          (joins obt + current dim rows)
```

## Design Pattern: Metadata-Driven Modeling

`obt.sql` and `fact.sql` are deliberately written as a **metadata/config-driven pipeline** rather than plain hand-written SQL, as a learning exercise in this pattern. Instead of writing out each `SELECT`/`JOIN` by hand, each model defines a Jinja list of dicts describing the tables to bring in:

```jinja
{% set congigs = [
    {"table": ..., "columns": "...", "alias": "...", "join": "..."},
    ...
] %}

select
    {% for config in congigs %}
        {{ config.columns }}{% if not loop.last %},{% endif %}
    {% endfor %}
from
    {% for config in congigs %}
        {% if loop.first %}
            {{ config['table'] }} as {{ config['alias'] }}
        {% else %}
            left join {{ config['table'] }} as {{ config['alias'] }}
                on {{ config['join'] }}
        {% endif %}
    {% endfor %}
```

The same loop structure builds both `obt` (joining silver bookings/listings/hosts) and `fact` (joining `obt` with the current dimension snapshots) — the SQL shape is generated from data (the config list) rather than duplicated by hand in each model.

**Trade-off learned from this exercise:** because `obt` is generated at booking-grain (one row per booking), any *other* model that reads from it to represent a different grain (e.g. one row per host, one row per listing) will pick up duplicate rows whenever that host/listing has more than one booking. This showed up concretely in the `ephemeral/hosts` and `ephemeral/listings` models, which read from `obt` and then feed the `dim_hosts`/`dim_listings` snapshots — the snapshots' `unique_key` assumes one row per key per run, so grain mismatches introduced by the shared `obt` source are a real risk to watch for whenever reusing one generated model as the source for multiple different grains.

## Tech Stack

| Layer                | Tool                      |
|-----------------------|---------------------------|
| Warehouse              | Snowflake                 |
| Transformation         | dbt (dbt-snowflake 1.11)  |
| Python tooling         | `uv` (dependency/env mgmt)|
| Version control        | Git + GitHub               |
| IDE                    | VS Code + dbt Power User extension |

## How to Run

1. **Set up credentials** (never commit the real file — it's gitignored):
   ```bash
   cp airbnb_sf_dbt_project/example_profile.yaml airbnb_sf_dbt_project/profile.yaml
   # then fill in your own Snowflake account/user/password
   ```
2. **Install dependencies:**
   ```bash
   uv sync
   ```
3. **From `airbnb_sf_dbt_project/`, sanity-check the project:**
   ```bash
   dbt parse
   ```
4. **Build everything** (models + snapshots + tests, in dependency order):
   ```bash
   dbt build
   ```
   Other useful commands:
   ```bash
   dbt run -s <model_name>       # run a single model
   dbt run --full-refresh        # rebuild table/incremental models from scratch
   dbt snapshot                  # snapshots only
   dbt compile -s <model_name>   # render SQL without executing
   ```

## Key Learnings

- **`{{ }}` vs `{% %}`**: `{{ }}` outputs a value into the compiled SQL (macros, `ref()`, `config()`); `{% %}` is for control flow only (`if`, `for`, `set`). Mixing them (e.g. `{% config(...) %}` or `{{col}}` inside an `{% if %}`) causes parse errors.
- **Jinja `{% if %}` is compile-time, not per-row**: it picks a branch once when dbt renders the SQL. Per-row conditional logic (e.g. bucketing a rate into "high/medium/low") belongs in SQL `CASE WHEN`, which Snowflake evaluates per row at query time.
- **Incremental models don't pick up schema changes automatically** — adding/removing a column requires `dbt run --full-refresh` to rebuild the table; a normal run only inserts new rows into the existing schema.
- **`ref()` vs `this`**: use `{{ this }}` for a model to reference its own already-built table (e.g. incremental logic); using `ref()` on yourself can trip up dbt's static dependency detection, especially inside conditionals.
- **`ephemeral` models never physically exist** in the warehouse — they're inlined as CTEs into whatever references them via `ref()`, including snapshots. No storage cost, but recomputed every time they're referenced.
- **Snapshots implement SCD Type 2**: changes are never overwritten in place — each change appends a new row with `dbt_valid_from`/`dbt_valid_to` marking its active time range, enabling full history queries.
- **Hardcoded table strings break dbt's DAG**: referencing tables as literal strings instead of `{{ ref(...) }}` means dbt can't determine build order, risking a model running against stale upstream data.
- **Secrets hygiene**: real credentials (`profile.yaml`) must be gitignored and never staged; keep a redacted `example_profile.yaml` as the shareable template instead.
- **Metadata-driven SQL generation** (see [Design Pattern](#design-pattern-metadata-driven-modeling) above) is powerful for reducing repeated join/select boilerplate, but it can silently propagate the source's grain to consumers that expect a different one — worth explicitly checking grain whenever a generated model feeds more than one downstream consumer.
