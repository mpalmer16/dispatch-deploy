# Dispatch Work

`dispatch-work` is the parent workspace for the dispatch system. It holds the shared operational assets that sit above the application repos:

- local infrastructure setup with Docker Compose
- shared workflow scripts under `scripts/`
- Kubernetes manifests under `k8s/`
- a root `Makefile` for common workspace commands

The application repos live alongside those shared assets:

- `dispatch/` contains the Rust order API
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

`make local-verify` currently verifies the Kafka-to-Kotlin leg directly by publishing a fresh `orders.created` event and checking `dispatch_jobs`.

The parent repo is organized like this:

- `scripts/local`
  Local Docker setup and verification
- `scripts/k8s`
  Image build, deploy, and cluster verification helpers
- `k8s`
  Kubernetes manifests only

## Local End-to-End Flow

For the full outbox-based flow, start the applications from their own repos after `make local-setup`.

Rust API:

```bash
cd dispatch
cargo run -p order-service
```

Go relay:

```bash
cd dispatch-go
DATABASE_URL=postgres://dispatch:dispatch@localhost:5432/dispatch \
KAFKA_BOOTSTRAP_SERVERS=localhost:9092 \
KAFKA_TOPIC=orders.created \
go run ./cmd/relay
```

Kotlin consumer:

```bash
cd dispatch-kt
./gradlew bootRun
```

Create an order with a fresh idempotency key:

```bash
curl -X POST http://localhost:3000/orders \
  -H "content-type: application/json" \
  -H "Idempotency-Key: local-test-$(date +%s)" \
  -d '{"customer_id":"customer-local-1","total_cents":4999}'
```

## Kubernetes

The `k8s/` directory contains the current cluster manifests and helper scripts used by the root `Makefile`.

For cluster-specific details, see [k8s/README.md](/Users/mpalmer/Documents/Development/rust/dispatch-work/k8s/README.md).
