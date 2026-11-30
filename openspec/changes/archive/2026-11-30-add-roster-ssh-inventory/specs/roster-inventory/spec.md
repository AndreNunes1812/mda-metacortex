# roster-inventory Spec Delta

## ADDED Requirements

### Requirement: Inventory lists every catalog host
The CLI SHALL print one row (or JSON object) per host in the catalog, including observed hostname, OS, kernel and packages when the transport returns data.

#### Scenario: fixture inventory
- GIVEN a catalog with three hosts and matching fixture files
- WHEN the operator runs `roster inventory --transport fixture`
- THEN the CLI exits 0 and lists all three host ids

### Requirement: Drift is desired versus observed
The CLI SHALL report a drift item when hostname, os_id, os_version, kernel or an expected package version differs. Hosts with no differences SHALL be omitted from the drift report. If any drift exists, the process SHALL exit 1.

#### Scenario: in-sync host
- GIVEN observed state equal to the catalog for a host
- WHEN the operator runs `roster drift --transport fixture`
- THEN that host is absent from the drift report

#### Scenario: kernel drift
- GIVEN a host whose observed kernel differs from the catalog
- WHEN the operator runs `roster drift --transport fixture`
- THEN the report includes that host and field `kernel`, and the CLI exits 1

### Requirement: Remote observation is read-only
The remote script SHALL NOT contain package install, file deletion, service start, or reboot commands.

#### Scenario: script audit
- GIVEN `scripts/observe.sh`
- WHEN the audit greps for write verbs
- THEN there are no matches

### Requirement: Secrets stay off git
Catalog and fixtures SHALL NOT contain private keys or passwords.

#### Scenario: repo scan
- GIVEN the ticket directory
- WHEN searched for PEM armor or password fields
- THEN none are found in committed files
