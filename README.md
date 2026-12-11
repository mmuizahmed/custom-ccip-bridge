# Custom Cross-Chain Bridge (No Chainlink)

A simple burn-and-mint bridge between two chains (L1 and L2),
without Chainlink. Our own backend relays the transfers.

## How it works

1. User approves the bridge and calls `burnTokens(amount)` on L1.
   Tokens are **burned** and a `TokensBurned` event is emitted
   with a unique `transferId`.
2. Backend (`backend/bridge.js`) watches for `TokensBurned`
   events, waits 5 confirmations, then calls
   `mintTokens(user, amount, transferId)` on L2.
3. Same amount is **minted** to the user on L2. Each
   `transferId` can be minted only once (`processedTransfers`
   mapping), so no double minting.
4. Reverse also works: burn on L2, mint on L1.

Burning on one side and minting on the other keeps total supply
across both chains the same.

## Contracts

- `src/BridgeToken.sol` — simple ERC20, only bridge can mint.
  Deployed on both chains.
- `src/Bridge.sol` — one bridge contract deployed on both chains.
  `burnTokens()` for users, `mintTokens()` only for backend
  relayer wallet.

## Backend

Node.js + ethers, in `backend/`. See `backend/README.md`.

Note: relayer is trusted — if its key leaks, someone could mint
without burning. That is the main trade-off vs Chainlink CCIP,
where a decentralized network verifies the message instead of
one backend.

## Test

In tests both chains are simulated in one EVM: two token and two
bridge instances, and the test plays the role of backend relayer.

```bash
forge build
forge test
```

## Deploy

Run deploy script once on each chain (L1 with initial supply,
L2 with supply 0):

```bash
RELAYER=0x... INITIAL_SUPPLY=1000000 forge script \
  script/DeployBridge.s.sol --rpc-url <L1_RPC_URL> --broadcast

RELAYER=0x... INITIAL_SUPPLY=0 forge script \
  script/DeployBridge.s.sol --rpc-url <L2_RPC_URL> --broadcast
```
