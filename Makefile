BLOOD ?= blood

.PHONY: check test lint arch

check:
	$(BLOOD) check
	$(BLOOD) test
	$(BLOOD) lint
	sh tools/check_architecture.sh

test:
	$(BLOOD) test

lint:
	$(BLOOD) lint

arch:
	sh tools/check_architecture.sh
