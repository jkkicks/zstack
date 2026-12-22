# Upstream sources

Skills that started as someone else's. The first commit in this repo imports
them unmodified, so `git diff <import commit> -- skills/<name>` shows exactly
what changed here.

| Skill | Source | Imported at | License |
| --- | --- | --- | --- |
| `council` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/council) | `b4260d8` | MIT |
| `full-send` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/full-send) | `b4260d8` | MIT |
| `full-stop` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/full-stop) | `b4260d8` | MIT |
| `babysit-pr` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/babysit-pr) | `b4260d8` | MIT |
| `file-pr` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/file-pr) | `b4260d8` | MIT |
| `leaving-pr-comments` | [t3dotgg/tstack](https://github.com/t3dotgg/tstack/tree/main/skills/leaving-pr-comments) | `b4260d8` | MIT |
| `grill-me` | [mattpocock/skills](https://github.com/mattpocock/skills/tree/main/skills/productivity) (`grill-me` + `grilling`, merged) | `6634aff` | MIT |
| `taste-skill` | [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill/releases/tag/v2.6.0) (compact `design-taste-frontend` release zip, not the 120 MB folder) | `7de35f0` | MIT |

## Checking for upstream improvements

```sh
gh api repos/t3dotgg/tstack/compare/b4260d8...main --jq '.files[].filename'
gh api repos/mattpocock/skills/compare/6634aff...main --jq '.files[].filename' | grep grill
gh api repos/Leonxlnx/taste-skill/releases/latest --jq .tag_name  # have v2.6.0
```

Port anything worth keeping by hand, then update the commit in the table.
