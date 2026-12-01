# cluster-dashboard

## Requirements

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

### Requirement: Snapshot reads the current kubeconfig context
The snapshot SHALL read `current-context` from the kubeconfig and list pods, deployments, services and Warning events from that cluster. It SHALL NOT be built from a hardcoded list of YAML files.

#### Scenario: live context
- GIVEN a kubeconfig with current-context set
- WHEN snapshot is built
- THEN the payload includes `context.context`, `pods`, `deployments`, `services` and `events`

#### Scenario: no kubeconfig
- GIVEN the kubeconfig file is missing
- WHEN snapshot is built
- THEN lists are empty and `context.erro` is set
