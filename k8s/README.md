# Dispatch Kubernetes

This directory contains a minimal local-cluster deployment for the dispatch stack:

- PostgreSQL
- Kafka
- Rust `order-service`
- Kotlin `dispatch-kt`
- a Kafka topic init job
- a database migration job

## Parent Workflow

Use the parent repo commands instead of calling the individual steps directly:

```bash
make k8s-build
make k8s-deploy
make k8s-verify
```

For teardown:

```bash
make k8s-teardown
```
