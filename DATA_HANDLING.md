# Data handling

## Where data lives

| Data | Location (outside this repo) | Contains PII? | Custodian |
|----|----|----|----|
| NORC National Participation Tracker public-use archive (person records) | `tools::R_user_dir("tidynpt", "cache")`, downloaded from NORC by [`get_tracker()`](https://chrischizinski.com/tidynpt/reference/get_tracker.md) | No. NORC de-identifies the public-use file | NORC |

The package reads NORC’s public-use file. It contains no names, contact
details, or addresses, and its geography stops at region and metro
status. The person records are still not committed or shipped with the
package: NORC distributes them, and the archive is about 21 MB. Tests
that need them run only when `TIDYNPT_ARCHIVE` points to a local copy.

What the repository holds:

- Synthetic fixtures built inside tests.
- `inst/extdata/check_all_*.csv` and
  `inst/extdata/readable_names_*.csv`: lists of column names, built by
  `data-raw/check_all.R` or written by hand. No records.
- Published aggregates quoted in tests and docs, such as NORC’s 2025
  fishing totals.

## Credentials

The package needs none: NORC’s archive is a public download. Do not add
credentials to code or to files in this repository. A credential that
appears in a commit, log, or chat transcript is treated as compromised
and rotated.

## Safeguards in this repo

- `.gitignore` is deny-by-default for data formats, archives, and
  credential files. Package metadata is whitelisted by path.
- A local pre-commit hook (pii-guard and gitleaks) blocks staged data
  files and secrets. Install it with
  `~/.claude/skills/pii-guard/scripts/install_precommit.sh`; hooks are
  not cloned with the repository.

## If something leaks

Follow the pii-guard sandbox remediation protocol: back up, rewrite
history in a throwaway clone, verify with count-only checks, force-push,
clean the server, realign local copies, and rotate any exposed
credential.
