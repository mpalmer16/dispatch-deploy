# Dispatch Kubernetes

This directory contains the Kubernetes manifests for the local dispatch cluster:

- PostgreSQL
- Kafka
- Rust `order-service`
- Go `dispatch-go`
- Kotlin `dispatch-kt`
- a Kafka topic init job
- a database migration job

Operational helper scripts for the cluster live in `../scripts/k8s/`.

## Parent Workflow

Use the parent repo `Makefile` instead of calling the helper scripts directly:

```bash
make k8s-build
make k8s-deploy
make k8s-verify
```

`make k8s-verify` now creates a fresh order through the cluster `order-service`, waits for `dispatch-go` to process the outbox row, and confirms that `dispatch-kt` wrote the corresponding `dispatch_jobs` row.

Useful follow-up commands:

```bash
make k8s-status
make k8s-logs
make k8s-port-forward
```

For teardown:

```bash
make k8s-teardown
```
