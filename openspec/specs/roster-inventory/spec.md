# roster-inventory

## Requirements

### Requirement: Inventory lists every catalog host
The CLI SHALL print one row (or JSON object) per host in the catalog, including observed hostname, OS, kernel and packages when the transport returns data.

#### Scenario: fixture inventory
- GIVEN a catalog with three hosts and matching fixture files
- WHEN the operator runs `roster inventory --transport fixture`
- THEN the CLI exits 0 and lists all three host ids

### Requirement: Eleven CIS SSH baseline rules
The CLI SHALL evaluate CIS Distribution Independent Linux controls 5.2.1 through 5.2.11 for every host. Each rule SHALL receive exactly one of `conforme`, `desvio`, or `nao_verificado`. Missing observation SHALL be `nao_verificado`, not `conforme`.

#### Scenario: aligned host
- GIVEN fixture data matching all eleven expected values
- WHEN the operator runs `roster baseline --transport fixture`
- THEN that host has eleven `conforme` verdicts

#### Scenario: SSH deviation
- GIVEN PermitRootLogin yes or MaxAuthTries greater than 4
- WHEN the operator runs `roster baseline`
- THEN those rules are `desvio` and the CLI exits 1

#### Scenario: unverified files
- GIVEN no mode/owner for sshd_config in the observation
- WHEN the operator runs `roster baseline`
- THEN rule 5.2.1 is `nao_verificado`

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
