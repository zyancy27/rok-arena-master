# Architecture

- Share the character creation mode selector and quick fields between guest and signed-in creation; keep existing draft-to-character mappers and save handlers authoritative to avoid divergent persistence.
- World read policies inherit profile visibility through profile reads so shared worlds honor existing privacy rules.
- Use the badge-only founder function for other users' profiles; subscription rows remain owner/admin-only to protect account details.
- Use the caller-scoped campaign membership function for participant reads to avoid recursive policies while preserving recruiting and party access.