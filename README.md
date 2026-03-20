# Dispatch Work

This directory is the parent workspace for the local dispatch system.

It is intentionally separate from the application repos:

- `dispatch/` is the Rust repo
- `dispatch-kt/` is the Kotlin repo

This parent directory holds the shared operational assets:

- Docker Compose for local infrastructure
- local setup and verification scripts
- Kubernetes manifests
- wrapper scripts and `Makefile` targets for rebuilding and redeploying the stack

## Repo Boundaries

This parent repo ignores the child repos so you can manage it independently:

- `dispatch/`
- `dispatch-kt/`

## Common Workflows

### Local Docker workflow

Bring up infrastructure and run migrations:

```bash
make local-setup
```

Send a test event and verify the DB write path:

```bash
make local-verify
```

Tear down local infrastructure:

```bash
make local-down
```

### Kubernetes workflow

Build images and load them into the local cluster:

```bash
make k8s-build
```

Deploy the full stack:

```bash
make k8s-deploy
```

Rebuild images and roll the app deployments:

```bash
make k8s-redeploy
```

Verify the event flow inside the cluster:

```bash
make k8s-verify
```

Remove the whole namespace:

```bash
make k8s-teardown
```

## Useful Commands

See current cluster state:

```bash
make k8s-status
```

View logs:

```bash
make k8s-logs
```

Port-forward the Rust API:

```bash
make k8s-port-forward
```
