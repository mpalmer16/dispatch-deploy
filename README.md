# Dispatch Work

`dispatch-work` is the parent workspace for the dispatch system. It holds the shared operational assets that sit above the application repos:

- local infrastructure setup with Docker Compose
- shared workflow scripts under `scripts/`
- Kubernetes manifests under `k8s/`
- a root `Makefile` for common workspace commands

The application repos live alongside those shared assets:

- `dispatch-rs/` contains the Rust order API
- `dispatch-go/` contains the Go outbox relay
- `dispatch-kt/` contains the Kotlin dispatch planning consumer

## System Flow

The current local flow looks like this:

1. A client sends `POST /orders` to the Rust service.
2. The Rust service writes to `orders` and `order_outbox` in one transaction.
3. The Go relay polls `order_outbox`, publishes the stored event to Kafka, and marks the row processed.
4. The Kotlin service consumes `orders.created` and writes a `dispatch_jobs` row.

## Root Commands

The root `Makefile` is the main entrypoint for the workspace:

```bash
make local-setup
make local-start
make local-status
make local-logs
make local-verify
make local-down
make k8s-build
make k8s-load
make k8s-deploy
make k8s-redeploy
make k8s-verify
make k8s-status
make k8s-logs
make k8s-port-forward
make k8s-teardown
```

`make local-setup` starts Docker infrastructure, creates Kafka topics, and runs the Rust SQL migrations for both the main and test databases.

`make local-start` builds and starts the local application containers for:

- `dispatch-rs` as `order-service`
- `dispatch-go`
- `dispatch-kt`

`make local-verify` creates an order through the Rust API and verifies the full local flow through the outbox relay and Kotlin consumer.

The parent repo is organized like this:

- `scripts/local`
  Local Docker setup and verification
- `scripts/k8s`
  Image build, deploy, and cluster verification helpers
- `k8s`
  Kubernetes manifests only

## Local End-to-End Flow

The parent repo now supports the full local flow directly:

```bash
make local-setup
make local-start
make local-verify
```

To create an order manually against the local stack:

```bash
curl -X POST http://localhost:3000/orders \
  -H "content-type: application/json" \
  -H "Idempotency-Key: local-test-$(date +%s)" \
  -d '{"customer_id":"customer-local-1","total_cents":4999}'
```

To inspect the local app containers:

```bash
make local-status
make local-logs
```

## Kubernetes

The `k8s/` directory contains the current cluster manifests and helper scripts used by the root `Makefile`.

The parent repo supports the full cluster flow directly:

```bash
make k8s-build
make k8s-deploy
make k8s-verify
```

To inspect the deployed applications:

```bash
make k8s-status
make k8s-logs
```

For cluster-specific details, see [k8s/README.md](/Users/mpalmer/Documents/Development/rust/dispatch-work/k8s/README.md).
