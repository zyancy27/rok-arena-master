# Character creation

- [x] Add quick concept and regular creation choices for guests and signed-in users.
- [x] Preserve name, power, and notes through existing drafts and save paths.
- [x] Verify quick creation and the unchanged regular choice (15 tests; guest final save step; signed-in save and book read-back).

# Selected security findings

- [x] Restrict world reads according to existing profile privacy and social sharing.
- [x] Restrict subscription reads while preserving public founder badges.
- [x] Restrict campaign participant reads and battle invitation creation.
- [x] Restrict individual vote history reads while preserving community totals.
- [x] Apply protections, confirm eight selected findings removed by rescan, call finding management, and verify ordinary-user access and voting through a real session.
- [ ] Community suggestions sharing: awaiting user confirmation before restricting the intentionally shared feed; selected finding remains active and is not ignored.
- [x] Keep rollback-only integration tests for privileged test environments; managed database restrictions prevent running that suite here, so ordinary-user live checks were run instead.