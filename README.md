Here's a professional **README** draft for your **Smart Will – Decentralized Digital Inheritance Protocol**:

---

# Smart Will – Decentralized Digital Inheritance Protocol

Secure, automated digital asset inheritance on the **Stacks blockchain**, featuring **multi-signature guardians**, **time-lock execution**, and **automated STX transfers**.

---

## 📜 Overview

Smart Will enables **testators** (asset owners) to lock STX tokens in a trustless smart contract and define **beneficiaries** who can claim the inheritance if the testator becomes inactive.
Key features:

* **Multi-sig guardian approvals**: Trusted parties confirm or object to will execution.
* **Time-lock inheritance**: Execution only after inactivity triggers.
* **Dynamic beneficiary allocations**: Percentages and fund top-ups supported.
* **Emergency objection system**: Guardians can halt execution.
* **Protocol revenue tracking**: Fees for creating, updating, claiming, and guardian management.
* **Admin controls**: Pausing protocol and fee withdrawal by the owner.

---

## 🚀 Features

* **Create Wills**: Lock funds and define inactivity periods.
* **Add Beneficiaries**: Specify percentages, messages, and allocations.
* **Add Guardians**: Enhance security with trusted approvers.
* **Inactivity Check-ins**: Prevent premature execution.
* **Execute & Claim**: Automatically distribute funds after approval and inactivity.
* **Cancel or Fund Wills**: Testators can top-up or cancel before execution.
* **Protocol Admin Tools**: Pause or withdraw earned fees.

---

## 📂 Contract Structure

* **Maps**

  * `wills`: Stores all wills and metadata.
  * `beneficiaries`: Holds beneficiary details and allocations.
  * `guardians`: Tracks guardian approvals/objections.
  * `claims`: Records completed claims.
  * `user-wills`: Keeps a list of will IDs for each user.
* **Constants**: Fees, minimums, and operational parameters.
* **Global Counters**: Tracks total value locked, wills executed, beneficiaries, and protocol revenue.

---

## 🛠 Usage

### 1. **Create a Will**

```clarity
(create-will u10000000 u4320 "ipfs://message-hash")
```

* `value`: Amount of STX locked.
* `inactivity-blocks`: Blocks of inactivity before triggering execution.
* `message-uri`: Optional metadata/message.

### 2. **Add Beneficiary**

```clarity
(add-beneficiary u1 'SP123... u5000 "ipfs://beneficiary-message")
```

* Percentage is in basis points (e.g., `u5000` = 50%).

### 3. **Add Guardian**

```clarity
(add-guardian u1 'SP456...)
```

### 4. **Periodic Check-in**

```clarity
(check-in u1)
```

### 5. **Guardian Approval**

```clarity
(guardian-approve u1)
```

### 6. **Execute Will**

```clarity
(execute-will u1)
```

### 7. **Claim Inheritance**

```clarity
(claim-inheritance u1)
```

### 8. **Cancel Will**

```clarity
(cancel-will u1)
```

### 9. **Admin Controls**

* Pause protocol:

  ```clarity
  (pause-protocol true)
  ```
* Withdraw fees:

  ```clarity
  (withdraw-fees u1000000)
  ```

---

## ⚙️ Protocol Parameters

| Parameter           | Value     | Description                           |
| ------------------- | --------- | ------------------------------------- |
| `min-inheritance`   | 1 STX     | Minimum value for creating a will.    |
| `max-beneficiaries` | 20        | Maximum beneficiaries per will.       |
| `inactivity-period` | \~30 days | Minimum inactivity before triggering. |
| `guardian-fee`      | 2 STX     | Fee per guardian added.               |
| `setup-fee`         | 5 STX     | Fee to create a new will.             |
| `claim-fee`         | 0.1 STX   | Fee for beneficiaries to claim.       |

---

## 🔒 Security Features

* **Multi-sig Guardians**: Prevents single point of failure.
* **Emergency Objections**: Guardians can delay execution if suspicious.
* **Paused Mode**: Contract owner can halt operations during exploits.
* **Checked Transfers**: Uses `stx-transfer?` with assertions for safety.

---

## 📊 Protocol Metrics

* `get-total-value-locked` – Returns total STX locked.
* `get-protocol-stats` – Summarizes wills, beneficiaries, executions, and revenue.

---

## 🧪 Testing

Use [Clarinet](https://github.com/hirosystems/clarinet) or a Stacks testnet wallet to simulate:

* Creating wills and adding beneficiaries.
* Guardian approvals and objections.
* Executing and claiming inheritance.
* Edge cases like exceeding max beneficiaries or insufficient funds.

---

## 📜 License

This project is licensed under the **MIT License**.

---

Would you like me to tailor this README for **GitHub formatting** (with badges, table of contents, or contribution guidelines)?
