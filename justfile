set shell := ["bash", "-cu"]

default:
  @just --list

help:
  @just --list

local-setup:
  ./scripts/local/setup.sh

local-start:
  ./scripts/local/start.sh

local-stop:
  ./scripts/local/stop.sh

local-status:
  ./scripts/local/status.sh

local-logs service="":
  ./scripts/local/logs.sh "{{service}}"

local-verify:
  ./scripts/local/verify-flow.sh

local-down:
  ./scripts/local/down.sh

k8s-build:
  ./scripts/k8s/build-images.sh

k8s-load:
  ./scripts/k8s/load-images.sh

k8s-deploy:
  ./scripts/k8s/deploy.sh

k8s-redeploy:
  ./scripts/k8s/redeploy.sh

k8s-dev:
  ./scripts/k8s/redeploy.sh

k8s-verify:
  ./scripts/k8s/verify.sh

k8s-status:
  ./scripts/k8s/status.sh

k8s-logs workload="":
  ./scripts/k8s/logs.sh "{{workload}}"

k8s-port-forward port="3000":
  kubectl port-forward svc/order-service {{port}}:3000 -n dispatch

k8s-teardown:
  ./scripts/k8s/teardown.sh
