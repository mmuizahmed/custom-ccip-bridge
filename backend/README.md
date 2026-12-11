# Bridge Backend

Simple Node.js backend that relays transfers between L1 and L2.

## How it works

```
User burns tokens on L1 (burnTokens)
        |
        v
Backend sees TokensBurned event (waits 5 confirmations)
        |
        v
Backend calls mintTokens on L2 -> user gets tokens on L2
```

Same flow works reverse: burn on L2, mint on L1.

Backend saves last checked block in `bridge-state.json`, and also
checks `processedTransfers` on-chain before minting, so a transfer
is never minted twice.

## Run

```bash
cd backend
npm install
cp .env.example .env   # then fill your values in .env
npm start
```

Note: start the backend before burning, or edit `bridge-state.json`
to an older block if you want it to catch old burns.

## Security note

Relayer wallet is trusted. If its private key leaks, someone can
mint without burning. Keep `.env` private, never commit it.
