SHELL := /bin/bash

.PHONY: preflight deploy reset destroy

preflight:
	./scripts/preflight.sh

deploy:
	./scripts/deploy.sh

reset:
	./scripts/reset.sh

destroy:
	./scripts/destroy.sh
