# HourChain Protocol

> **A Bitcoin-native time-banking marketplace built on Stacks.**
> Exchange skills and services using time as currency — building community resilience and economic sovereignty, one hour at a time.

---

## 🌐 System Overview

HourChain transforms the ancient concept of **mutual aid** into a **trustless, Bitcoin-secured protocol**. Instead of money, users exchange services measured in **time credits**.

* **1 hour = 1 unit of value**, regardless of profession or skill.
* **Providers** earn time credits when their services are completed.
* **Requesters** spend time credits to access services.
* All balances, service listings, transactions, and reputation scores are tracked **on-chain** via Stacks smart contracts anchored to Bitcoin.

This design eliminates intermediaries and enables a **peer-to-peer, reputation-driven economy** where wealth is based on **expertise and participation** rather than capital.

---

## 🏗️ Contract Architecture

The HourChain Clarity smart contract is structured around **five core data primitives**:

1. **Users** – Maintains identity, balance, reputation, and activity.
2. **Services** – Registry of service listings including provider, requester, and status.
3. **Ratings** – Bilateral review system ensuring accountability and trust.
4. **Transactions** – Immutable ledger for all time-credit flows and service payments.
5. **Reputation Mechanism** – Dynamic score adjustment based on feedback and service history.

### Key Features

* **User Registration**
  Users onboard by registering a profile tied to their principal address.

* **Service Creation & Discovery**
  Providers create listings with metadata: title, description, category, time requirement.

* **Service Request & Execution**
  Requesters lock in a service by committing required time credits. Providers then confirm completion.

* **Reputation System**
  After service completion, both parties leave ratings (1–5) and feedback. Scores dynamically adjust reputation over time.

* **Time Credit Ledger**
  All transactions (payments, credit grants, reputation updates) are transparently recorded for auditability.

---

## 🔑 Data Structures

### Users

```clarity
principal => {
  time-balance: uint,
  reputation-score: uint,
  total-services-completed: uint,
  total-services-requested: uint,
  is-active: bool,
  joined-at: uint
}
```

### Services

```clarity
service-id => {
  provider: principal,
  requester: (optional principal),
  title: string-ascii(100),
  description: string-ascii(500),
  time-required: uint,
  category: string-ascii(50),
  is-completed: bool,
  is-active: bool,
  created-at: uint,
  completed-at: (optional uint)
}
```

### Transactions

```clarity
transaction-id => {
  from: principal,
  to: principal,
  amount: uint,
  service-id: (optional uint),
  transaction-type: string-ascii(20),
  timestamp: uint
}
```

### Ratings

```clarity
service-id => {
  provider-rating: (optional uint),
  requester-rating: (optional uint),
  provider-feedback: (optional string-ascii(200)),
  requester-feedback: (optional string-ascii(200))
}
```

---

## 🔄 Data Flow (High-Level)

1. **User Onboarding**

   * User calls `register-user`.
   * System creates profile with default reputation = 100.

2. **Service Creation**

   * Provider calls `create-service`.
   * Service ID is issued and listing activated.

3. **Service Request**

   * Requester calls `request-service`.
   * System validates balance and locks the requester in.

4. **Service Completion**

   * Provider calls `complete-service`.
   * Time credits are deducted from requester → credited to provider.
   * Transaction is logged immutably.

5. **Reputation Feedback**

   * Both parties call `rate-service`.
   * Reputation dynamically recalibrates based on ratings.

---

## 📜 Public Functions

* `register-user` – Create user profile.
* `create-service` – Publish a service offering.
* `request-service` – Reserve a service.
* `complete-service` – Finalize service and transfer credits.
* `rate-service` – Submit feedback and rating.
* `add-time-credits` – (Admin) Mint credits for bootstrap or incentives.

### Read-Only Queries

* `get-user` – Fetch user profile.
* `get-service` – Retrieve service details.
* `get-service-rating` – Review ratings/feedback.
* `get-time-balance` – Check balance.
* `get-reputation` – Check reputation score.
* `get-transaction` – Lookup historical transactions.

---

## ⚙️ Governance & Security

* **Contract Owner**: Holds admin privilege to issue credits (`add-time-credits`).
* **Decentralization Goal**: Future versions may transition ownership to DAO governance.
* **Immutable Ledger**: All service and credit flows are stored on-chain for full transparency.
* **Reputation Protection**: Bilateral feedback prevents unilateral manipulation.

---

## 📌 Roadmap

* [ ] **v1** – Core protocol: user registration, services, credits, reputation.
* [ ] **v2** – Off-chain service discovery indexing (API + UI).
* [ ] **v3** – DAO governance for credit issuance & dispute arbitration.
* [ ] **v4** – Cross-chain compatibility (sBTC payments alongside time credits).

---

## 🛠️ Developer Notes

* Contract is written in **Clarity** for **Stacks** Layer-2 settlement on Bitcoin.
* All time-related values are measured in **block heights** for determinism.
* `ERR-*` constants are defined for precise error handling.

---

## 📖 License

MIT License – Free to use, modify, and build upon.
