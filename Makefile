.PHONY: validate fmt

validate:
	./scripts/validate.sh

fmt:
	tofu fmt -recursive infra/opentofu
