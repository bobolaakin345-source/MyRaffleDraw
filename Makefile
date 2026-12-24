
.PHONY: build test coverage

build:
	forge build

test:
	forge test

coverage:
	forge coverage

.PHONY: install

install:
	git submodule update --init --recursive
