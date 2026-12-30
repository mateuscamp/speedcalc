BLOOD ?= blood

.PHONY: check check-selftest test lint arch selftest secrets gate hooks bench

check:
	$(BLOOD) check
	$(BLOOD) test
	$(BLOOD) lint
	sh tools/check_architecture.sh

selftest:
	sh tools/check_selftest.sh

check-selftest:
	sh tools/check_selftest.sh

test:
	$(BLOOD) test

lint:
	$(BLOOD) lint

arch:
	sh tools/check_architecture.sh

secrets:
	sh tools/check_secrets.sh

gate:
	sh tools/gate.sh

bench:
	$(BLOOD) bench

hooks:
	git config core.hooksPath .githooks
