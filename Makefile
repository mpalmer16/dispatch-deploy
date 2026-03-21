ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
SCRIPTS_DIR := $(ROOT)/scripts
LOCAL_SCRIPTS_DIR := $(SCRIPTS_DIR)/local
K8S_SCRIPTS_DIR := $(SCRIPTS_DIR)/k8s
NAMESPACE := dispatch

.DEFAULT_GOAL := help

.PHONY: help
.PHONY: local-setup local-start local-stop local-status local-logs local-verify local-down
.PHONY: k8s-build k8s-load k8s-deploy k8s-redeploy k8s-verify k8s-status k8s-logs k8s-port-forward k8s-teardown

help: ## Show available workspace commands
	@awk 'BEGIN {FS = ":.*## "}; /^[a-zA-Z0-9_-]+:.*## / {printf "%-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

local-setup: ## Start local infra, run migrations, and create Kafka topic
	$(LOCAL_SCRIPTS_DIR)/setup.sh

local-start: ## Build and start the local application containers
	$(LOCAL_SCRIPTS_DIR)/start.sh

local-stop: ## Stop the local application containers
	$(LOCAL_SCRIPTS_DIR)/stop.sh

local-status: ## Show the status of the local application containers
	$(LOCAL_SCRIPTS_DIR)/status.sh

local-logs: ## Show recent logs for the local application containers
	$(LOCAL_SCRIPTS_DIR)/logs.sh

local-verify: ## Create an order through Rust and verify the full local event flow
	$(LOCAL_SCRIPTS_DIR)/verify-flow.sh

local-down: ## Stop local app processes, then stop Docker services and remove volumes
	$(LOCAL_SCRIPTS_DIR)/stop.sh
	cd $(ROOT) && docker compose --profile apps down -v

k8s-build: ## Build application images and load them into the local cluster
	$(K8S_SCRIPTS_DIR)/build-images.sh

k8s-load: ## Load already-built images into the local cluster
	$(K8S_SCRIPTS_DIR)/load-images.sh

k8s-deploy: ## Apply Kubernetes manifests and wait for the stack to become ready
	$(K8S_SCRIPTS_DIR)/deploy.sh

k8s-redeploy: ## Rebuild images and restart Kubernetes app deployments
	$(K8S_SCRIPTS_DIR)/redeploy.sh

k8s-verify: ## Create an order through order-service and verify the full cluster event flow
	$(K8S_SCRIPTS_DIR)/verify.sh

k8s-status: ## Show Kubernetes resources in the dispatch namespace
	kubectl get all -n $(NAMESPACE)

k8s-logs: ## Show application logs in the dispatch namespace
	kubectl logs deployment/order-service -n $(NAMESPACE)
	kubectl logs deployment/dispatch-go -n $(NAMESPACE)
	kubectl logs deployment/dispatch-kt -n $(NAMESPACE)

k8s-port-forward: ## Expose order-service on localhost:3000
	kubectl port-forward svc/order-service 3000:3000 -n $(NAMESPACE)

k8s-teardown: ## Delete the dispatch namespace from the local cluster
	kubectl delete namespace $(NAMESPACE) --ignore-not-found=true
