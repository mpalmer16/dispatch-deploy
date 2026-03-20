ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
DISPATCH_DIR := $(ROOT)/dispatch
DISPATCH_KT_DIR := $(ROOT)/dispatch-kt
K8S_DIR := $(ROOT)/k8s
NAMESPACE := dispatch

.PHONY: local-setup local-verify local-down
.PHONY: k8s-build k8s-load k8s-deploy k8s-redeploy k8s-verify k8s-status k8s-logs k8s-port-forward k8s-teardown

local-setup:
	$(ROOT)/setup-dev.sh

local-verify:
	$(ROOT)/verify-flow.sh

local-down:
	cd $(ROOT) && docker compose down -v

k8s-build:
	$(ROOT)/build-images.sh

k8s-load:
	bash $(K8S_DIR)/load-images.sh

k8s-deploy:
	$(ROOT)/deploy-k8s.sh

k8s-redeploy:
	$(ROOT)/redeploy-k8s.sh

k8s-verify:
	$(ROOT)/verify-cluster.sh

k8s-status:
	kubectl get all -n $(NAMESPACE)

k8s-logs:
	kubectl logs deployment/order-service -n $(NAMESPACE)
	kubectl logs deployment/dispatch-kt -n $(NAMESPACE)

k8s-port-forward:
	kubectl port-forward svc/order-service 3000:3000 -n $(NAMESPACE)

k8s-teardown:
	kubectl delete namespace $(NAMESPACE) --ignore-not-found=true
