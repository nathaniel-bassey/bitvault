# BitVault Protocol

**Advanced Bitcoin-Collateralized Lending Platform on Stacks**

---

## 📖 Overview

**BitVault Protocol** is a next-generation **Bitcoin-backed decentralized lending system** built on **Stacks Layer 2**, combining **Bitcoin’s unmatched security** with the **programmability of Clarity smart contracts**.

The protocol enables users to **deposit STX as collateral** and borrow STX-denominated liquidity while preserving exposure to Bitcoin’s long-term value. BitVault introduces **dynamic risk controls**, **automated liquidation mechanisms**, and **real-time collateral monitoring**—bridging institutional-grade lending standards with DeFi-native transparency.

---

## ⚙️ System Features

* **Dynamic Overcollateralization Engine**
  Ensures borrower safety by enforcing conservative collateral requirements.

* **Automated Liquidation System**
  Protects protocol solvency by liquidating undercollateralized positions.

* **Real-Time Health Monitoring**
  Continuously evaluates collateral-to-debt ratios to prevent systemic risks.

* **Multi-Layer Risk Controls**
  Configurable collateral ratios, liquidation thresholds, and protocol fees.

* **Bitcoin-Native Architecture**
  Layer 2 scalability (Stacks) secured by Bitcoin’s finality.

* **Transparent Fee Structure**
  Sustainable and fair protocol fees configurable via governance.

---

## 🏛️ Contract Architecture

The protocol is structured into modular **Clarity smart contract components** for clarity, auditability, and extensibility.

### **1. Governance & Administration**

* Defines **contract owner** authority.
* Provides **administrative controls** for risk parameters:

  * `set-minimum-collateral-ratio`
  * `set-liquidation-threshold`
  * `set-protocol-fee`

### **2. Risk Management Parameters**

* **Constants & Bounds**:

  * `MAX-COLLATERAL-RATIO`, `MIN-COLLATERAL-RATIO`, `MAX-PROTOCOL-FEE`.
* **Dynamic Variables**:

  * `minimum-collateral-ratio` (default 150%)
  * `liquidation-threshold` (default 130%)
  * `protocol-fee` (default 1%)

### **3. Core Lending Operations**

* `deposit` → Lock STX as collateral.
* `borrow` → Borrow STX against collateral.
* `repay` → Repay borrowed STX to reduce debt.
* `withdraw` → Withdraw collateral (if safety ratio is preserved).

### **4. Liquidation Engine**

* `liquidate` → Permissionless liquidation of undercollateralized accounts.
* Automatically seizes collateral and updates protocol balances.

### **5. State Tracking**

* **Global Metrics**:

  * `total-deposits`
  * `total-borrows`
* **User Portfolios (`user-positions`)**:

  * `total-collateral`
  * `total-borrowed`
  * `loan-count`
* **Loan Records (`loans`)**: Detailed loan tracking for extensibility.

---

## 🔄 Data Flow

Below is the **end-to-end flow of user interactions**:

1. **Deposit Flow**

   * User deposits STX → updates global `total-deposits` and user portfolio.

2. **Borrow Flow**

   * Protocol validates **collateral ratio**.
   * If healthy, STX transferred to borrower, `total-borrows` updated.

3. **Repay Flow**

   * User transfers STX back to protocol.
   * Outstanding debt reduced, `total-borrows` updated.

4. **Withdraw Flow**

   * User requests collateral withdrawal.
   * System validates post-withdrawal ratio ≥ minimum.
   * Collateral released if safe.

5. **Liquidation Flow**

   * Anyone can trigger liquidation when user ratio < threshold.
   * Collateral is seized, debt removed from protocol metrics.

---

## 📊 Protocol Queries

* `get-user-position(user)` → Returns collateral, borrowed balance, and loan count.
* `get-protocol-stats()` → Returns deposits, borrows, collateral ratio, liquidation threshold, and fee structure.

---

## 🔐 Security & Design Principles

* **Conservative Defaults** → Default 150% collateral ratio ensures robust protection.
* **Fail-Safe Liquidation** → Protocol security prioritized over user preference in insolvency scenarios.
* **Transparency** → All protocol state and risk parameters are on-chain and queryable.
* **Permissionless Liquidation** → Ensures healthy incentives and decentralized enforcement.

---

## 🚀 Future Extensions

* Support for **multi-collateral assets** (beyond STX).
* Dynamic interest rate models.
* DAO-based governance for parameter adjustments.
* Integration with **Bitcoin-native oracles** for pricing.

---

## 📂 Repository Structure

```
/contracts
   bitvault.clar   # Core protocol smart contract
/docs
   README.md       # Protocol documentation (this file)
```

---

## ✅ Deployment & Usage

1. Deploy contract to Stacks chain.
2. Fund contract with initial liquidity (if required).
3. Users interact via:

   * `deposit` to add collateral
   * `borrow` to draw liquidity
   * `repay` to settle debt
   * `withdraw` to reclaim collateral
   * `liquidate` to enforce solvency
