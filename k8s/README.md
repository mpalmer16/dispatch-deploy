# Dispatch Kubernetes

This directory contains the Kubernetes manifests for the local dispatch cluster:

- PostgreSQL
- Kafka
- Rust `order-service`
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

For teardown:

```bash
make k8s-teardown
```
