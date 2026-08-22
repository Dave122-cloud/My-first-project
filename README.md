
# 🏦 SavingsVault — On-Chain Piggy Bank

A Solidity smart contract that lets anyone create a personal savings goal, deposit ETH toward it over time, and withdraw only once their unlock date has passed. Think of it as a blockchain piggy bank: you set a target and a lock date, drop ETH in whenever you want, and the contract enforces the lock — no early withdrawals, no exceptions.

Built as Week 2 of a self-directed Solidity learning path (following Cyfrin Updraft), focused on state management, structs, mappings, events, and time-based logic.

---

## 📖 How It Works

1. **Create a goal** — set a target amount (in ETH) and how long the funds should stay locked.
2. **Deposit** — send ETH toward your goal, as many times as you like, until you hit your target (or beyond).
3. **Track progress** — check your saved amount, remaining amount, and unlock date at any time.
4. **Withdraw** — once the unlock time arrives, pull your ETH back out. Before that, withdrawals are rejected.

Each wallet address gets exactly one active savings goal at a time.

---

## ✨ Features

- 🎯 **Create a savings goal** — target amount + lock duration, one active goal per address
- 💰 **Deposit ETH** — add funds to your goal at any time before or after the target is reached
- 🔒 **Time-locked withdrawals** — funds are only withdrawable once `block.timestamp >= unlockTime`
- 📊 **Progress tracking** — anyone can check a given address's target, saved amount, remaining amount, and withdrawal eligibility
- 📡 **Events** — `GoalCreated`, `Deposit`, and `Withdrawal` are emitted for every state-changing action, so a frontend (or Etherscan) can track activity without polling
- 🛡️ **Custom errors** — gas-efficient, descriptive reverts instead of generic string-based `require` messages
- 🔁 **Re-entrancy safe** — balances are reset before ETH is sent out, following the checks-effects-interactions pattern

---

## 🛠️ Tech Stack

- **Solidity** `^0.8.18`
- Built and tested in **Remix IDE** (JavaScript VM for local testing)
- No external dependencies — pure Solidity, no imports

---

## 📜 Contract Overview

**File:** `SavingsVault.sol`

| Function | Type | Description |
|---|---|---|
| `createGoal(uint256 targetAmount, uint256 lockDurationSeconds)` | write | Creates a new savings goal for the caller |
| `deposit()` | write, payable | Adds ETH to the caller's existing goal |
| `withdraw()` | write | Withdraws saved ETH once unlocked, resets balance to 0 |
| `getGoal(address user)` | read | Returns a user's target, saved amount, unlock time, and existence flag |
| `getRemaining(address user)` | read | Returns how much more ETH is needed to hit the target |
| `canWithdraw(address user)` | read | Returns whether a user is currently eligible to withdraw |

### Custom Errors

- `GoalAlreadyExists()` — caller already has an active goal
- `NoActiveGoal()` — caller has no goal yet
- `ZeroTarget()` — target amount can't be 0
- `ZeroDeposit()` — deposit amount can't be 0
- `TooEarlyToWithdraw()` — unlock time hasn't passed yet
- `NothingToWithdraw()` — saved balance is already 0

### Events

- `GoalCreated(address indexed user, uint256 targetAmount, uint256 unlockTime)`
- `Deposit(address indexed user, uint256 amount, uint256 newSavedAmount)`
- `Withdrawal(address indexed user, uint256 amount)`

---

## 🚀 Getting Started (Remix)

1. Open [Remix IDE](https://remix.ethereum.org)
2. Create a new file `SavingsVault.sol` and paste in the contract
3. Go to the **Solidity Compiler** tab, select version `0.8.18+`, and compile
4. Go to the **Deploy & Run Transactions** tab
5. Set **Environment** to `Remix VM (Cancun)` for local testing (no real ETH or wallet required)
6. Click **Deploy**
7. Interact with the deployed contract's functions directly from the Remix UI

### Example test flow

```
createGoal(100000000000000000, 60)   // 0.1 ETH target, unlocks in 60 seconds
deposit()                             // set Value = 0.05 ETH before calling
getGoal(<your address>)               // check progress
withdraw()                            // will revert — still locked
// wait 60+ seconds
withdraw()                            // succeeds — funds returned to wallet
```

---

## 🧪 Testing

Planned test coverage:

- [ ] Goal creation succeeds with valid input
- [ ] Duplicate goal creation is rejected
- [ ] Zero-target goal creation is rejected
- [ ] Deposit succeeds and updates saved amount
- [ ] Zero-value deposit is rejected
- [ ] Deposit without an active goal is rejected
- [ ] Withdrawal before unlock time is rejected
- [ ] Withdrawal after unlock time succeeds
- [ ] Saved balance resets to 0 after withdrawal
- [ ] Withdrawal with zero balance is rejected

---

## 🗺️ Roadmap

- [x] Core contract: goal creation, deposits, time-locked withdrawals
- [x] Progress-tracking view functions
- [x] Events for all state-changing actions
- [ ] Unit tests
- [ ] Deploy to a public testnet (Sepolia)
- [ ] Vanilla HTML/CSS/JS frontend with ethers.js + MetaMask integration
- [ ] Bonus: emergency owner recovery function, countdown timer UI, event log display

---

## 📄 License

MIT