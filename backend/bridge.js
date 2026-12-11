require("dotenv").config();
const fs = require("fs");
const { ethers } = require("ethers");

const {
  L1_RPC_URL,
  L2_RPC_URL,
  L1_BRIDGE_ADDRESS,
  L2_BRIDGE_ADDRESS,
  RELAYER_PRIVATE_KEY,
} = process.env;

if (!L1_RPC_URL || !L2_RPC_URL || !L1_BRIDGE_ADDRESS || !L2_BRIDGE_ADDRESS || !RELAYER_PRIVATE_KEY) {
  console.log("Please fill all values in backend/.env first");
  process.exit(1);
}

const BRIDGE_ABI = [
  "event TokensBurned(address indexed user, uint256 amount, uint256 transferId)",
  "function mintTokens(address user, uint256 amount, uint256 transferId)",
  "function processedTransfers(uint256 transferId) view returns (bool)",
];

const l1Provider = new ethers.JsonRpcProvider(L1_RPC_URL);
const l2Provider = new ethers.JsonRpcProvider(L2_RPC_URL);

const l1Wallet = new ethers.Wallet(RELAYER_PRIVATE_KEY, l1Provider);
const l2Wallet = new ethers.Wallet(RELAYER_PRIVATE_KEY, l2Provider);

const l1Bridge = new ethers.Contract(L1_BRIDGE_ADDRESS, BRIDGE_ABI, l1Wallet);
const l2Bridge = new ethers.Contract(L2_BRIDGE_ADDRESS, BRIDGE_ABI, l2Wallet);

const CONFIRMATIONS = 5;
const POLL_TIME = 10000;
const STATE_FILE = __dirname + "/bridge-state.json";

function loadState() {
  if (fs.existsSync(STATE_FILE)) {
    return JSON.parse(fs.readFileSync(STATE_FILE, "utf8"));
  }
  return { l1LastBlock: null, l2LastBlock: null };
}

function saveState(state) {
  fs.writeFileSync(STATE_FILE, JSON.stringify(state, null, 2));
}

const state = loadState();

async function relay(fromBridge, toBridge, fromBlock, toBlock, label) {
  const events = await fromBridge.queryFilter(
    fromBridge.filters.TokensBurned(),
    fromBlock,
    toBlock
  );

  for (const event of events) {
    const { user, amount, transferId } = event.args;
    console.log(
      `${label}: burn found, user=${user} amount=${ethers.formatEther(amount)} transferId=${transferId}`
    );

    const alreadyDone = await toBridge.processedTransfers(transferId);
    if (alreadyDone) {
      console.log(`${label}: transferId ${transferId} already minted, skipping`);
      continue;
    }

    const tx = await toBridge.mintTokens(user, amount, transferId);
    console.log(`${label}: minting... tx=${tx.hash}`);
    await tx.wait();
    console.log(`${label}: minted ${ethers.formatEther(amount)} to ${user}`);
  }
}

async function relayL1ToL2() {
  const latest = await l1Provider.getBlockNumber();
  const toBlock = latest - CONFIRMATIONS;

  if (state.l1LastBlock === null) state.l1LastBlock = toBlock;
  if (toBlock <= state.l1LastBlock) return;

  await relay(l1Bridge, l2Bridge, state.l1LastBlock + 1, toBlock, "L1 -> L2");
  state.l1LastBlock = toBlock;
  saveState(state);
}

async function relayL2ToL1() {
  const latest = await l2Provider.getBlockNumber();
  const toBlock = latest - CONFIRMATIONS;

  if (state.l2LastBlock === null) state.l2LastBlock = toBlock;
  if (toBlock <= state.l2LastBlock) return;

  await relay(l2Bridge, l1Bridge, state.l2LastBlock + 1, toBlock, "L2 -> L1");
  state.l2LastBlock = toBlock;
  saveState(state);
}

async function main() {
  console.log("Bridge backend started");
  console.log("Relayer wallet:", l1Wallet.address);

  while (true) {
    try {
      await relayL1ToL2();
      await relayL2ToL1();
    } catch (error) {
      console.log("Error:", error.message);
    }
    await new Promise((resolve) => setTimeout(resolve, POLL_TIME));
  }
}

main();
