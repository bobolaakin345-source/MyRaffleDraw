# MyRaffleDraw

A provably fair raffle smart contract built with Solidity and Foundry, using Chainlink VRF v2.5 for random winner selection.

## How it works

1. Players enter the raffle by paying the entrance fee.
2. When the conditions in `checkUpkeep` are met, `performUpkeep` requests a random number from Chainlink VRF.
3. Chainlink returns the number to `fulfillRandomWords`, which picks the winner.

## Getting started

Requires [Foundry](https://getfoundry.sh).

```bash
git clone --recurse-submodules https://github.com/bobolaakin345-source/MyRaffleDraw.git
cd MyRaffleDraw
forge build
forge test
```

## Test coverage

`src/MyRaffleDraw.sol` has 100% line, statement, branch and function coverage (`forge coverage`).

## Deploy to Sepolia

Set up your `.env` file and a Foundry keystore account, then run:

```bash
make deploy-sepolia ACCOUNT=<your-account-name>
```

Add the deployed contract as a consumer on your Chainlink VRF subscription.

## Deployment

Sepolia: [`0xC2E1Dc39178458C0238bf74dd4f125dCdcF2193B`](https://sepolia.etherscan.io/address/0xC2E1Dc39178458C0238bf74dd4f125dCdcF2193B)
