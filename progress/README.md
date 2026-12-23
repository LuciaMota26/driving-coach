# Feature register

`features.json` contains a top-level `features` array. The Leader owns the
register. Preserve existing entry fields, including `name`, `description`,
`requiresSDD` and `specPath`; do not rename or remove them.

## Entry fields

| Field | Meaning |
| --- | --- |
| `id` | Stable feature or change identifier. |
| `name` | Human-readable name. |
| `description` | Brief description of the feature or change. |
| `requiresSDD` | Boolean: `true` for full SDD, `false` for simplified work. |
| `specPath` | Repository-relative directory containing the specification artifacts; `null` if there is no specification directory. |
| `branch` | Dedicated Git branch; `null` until created. |
| `status` | Current workflow status. |
| `approvals` | Human approval records; empty until an approval is granted. |
| `reviews` | Independent review records; empty until a review is returned. |

Statuses are `pending`, `specifying`, `spec_ready`, `in_progress`, `in_review`,
`awaiting_approval` and `done`. `spec_ready` means independent specification
review passed but human design and task approval is still pending. Simplified
work skips `specifying` and `spec_ready`. Follow the Leader workflow for
rollback, re-review and renewed approval. Only mark an entry `done` after the
approved merge.

## Approval records

Each record has a `gate`, `approvedBy`, `date` (`YYYY-MM-DD`) and `target`.
Use one of these gate and target combinations:

| `gate` | `target` |
| --- | --- |
| `requirements` | `artifacts`: the repository-relative requirements file path and its full Git commit SHA. |
| `design_and_tasks` | `artifacts`: the repository-relative design and task file paths, each with its full Git commit SHA. |
| `simplified_authorization` | `scope` and `acceptanceCriteria`: the exact wording authorized by the human. |
| `final_acceptance` | `commit`: the full Git SHA of the candidate approved for merge. |

Each item in `artifacts` is an object with `path` and `commit`. Record what
the human actually approved; a feature name, branch name or moving file path
alone is not sufficient. Append renewed approvals rather than overwriting old
ones. An older approval does not authorize changed artifacts or scope.

Updating completion checkboxes in `tasks.md` does not invalidate approval
of the task plan, provided that task definitions, scope and acceptance
criteria remain unchanged.

## Review records

Each record has a `phase` (`specification` or `implementation`), a `target`,
a `verdict` (`PASS` or `FAIL`) and `evidence`. For specification review, use
`target.artifacts` to identify every reviewed path and commit. For
implementation review, use `target.commit` for the reviewed candidate SHA.

Keep the evidence in the register or point to a repository-relative report
at an exact commit. Include the relevant checks and results: artifact and
verification-plan checks for specification review; commands and actual
results for implementation review. Append re-reviews rather than overwriting
earlier verdicts.

## Example

Illustrative only; do not add this entry to `features.json`.

```json
{
  "id": "DC-001",
  "name": "Correct help heading typo",
  "description": "Correct a spelling mistake in the Help heading.",
  "requiresSDD": false,
  "specPath": null,
  "branch": "fix/dc-001-help-heading",
  "status": "in_progress",
  "approvals": [
    {
      "gate": "simplified_authorization",
      "approvedBy": "Human developer",
      "date": "2026-12-23",
      "target": {
        "scope": "Change only the Help heading from 'Practise qustions' to 'Practise questions'.",
        "acceptanceCriteria": [
          "The Help heading reads 'Practise questions'.",
          "No other text or behaviour changes."
        ]
      }
    }
  ],
  "reviews": []
}
```

## Commit ownership

The Leader commits specification and progress records; the Implementer
commits verified task changes. After the approved merge, the Leader records
final acceptance, `done` status and the history update in a metadata-only
closure commit on `main`.

## Manual verification

Walk through a simplified change without authorization, a failed
implementation review, and a review that changes approved requirements.

Confirm that:

- None can advance on stale evidence.
- Each approval identifies exactly what was approved.
- A specification review can pass without runtime results.
- Every change has an assigned commit owner.
- Updating task completion checkboxes does not invalidate the approved
  task plan.