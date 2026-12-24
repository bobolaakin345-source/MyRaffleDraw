-include .env
.PHONY: all test deploy
build :; forge build
test :; forge test
install :; forge install cyrin/foundry-devops@.2.2 --no-commit && forge install 
smartcontractkit/chainlink-brownie-contracts@1.1.1 --no-commit && forge install foundry-rs/
forge-std@1.8.2 --no-commit && forge install transmission11/solmate@v6 --no-commit
deploy-sepolia:
			@forge script script/DeployMyRaffle --rpc-url $(SEPOLIA_RPC_URL)
			--account default --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY) -vvv