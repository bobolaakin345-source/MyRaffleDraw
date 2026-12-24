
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

-include .env

.PHONY: deploy-sepolia

deploy-sepolia:
	forge script script/DeployMyRaffleDraw.s.sol:DeployMyRaffleDraw --rpc-url $(SEPOLIA_RPC_URL) --account $(ACCOUNT) --broadcast -vvvv
