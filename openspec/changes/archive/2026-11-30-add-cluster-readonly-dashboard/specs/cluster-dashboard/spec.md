# cluster-dashboard Spec Delta

## ADDED Requirements

### Requirement: Dashboard is read-only
The HTTP server SHALL accept GET for `/` and `/api/snapshot`. POST, PUT, PATCH and DELETE SHALL return 405. The dashboard codebase SHALL NOT contain kubectl write verbs.

#### Scenario: POST is rejected
- GIVEN the server is running
- WHEN a client sends POST `/api/snapshot`
- THEN the response status is 405

#### Scenario: write verbs fail the guard
- GIVEN `scripts/assert-readonly.sh`
- WHEN run against the dashboard tree
- THEN it exits 0
- WHEN a file containing `kubectl apply` is present
- THEN it exits 1

### Requirement: Snapshot uses T01 and T02 skills
The snapshot SHALL include verificar.rb results for the kube-news manifesto and triar.rb results for the three planted incidents.

#### Scenario: healthy kube-news
- GIVEN the T01 kube-news YAML
- WHEN snapshot is built
- THEN compliance for that file is ready-to-apply true and triage findings are empty

#### Scenario: planted incidents
- GIVEN the three T02 incident files
- WHEN snapshot is built
- THEN triage lists selector mismatch, 24Mi OOM, and missing Loom tag
