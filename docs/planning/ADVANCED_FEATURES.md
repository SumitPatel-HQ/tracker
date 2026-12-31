# ADVANCED_FEATURES.md — Mindful Spend V2.0+ Future Possibilities

- **Date:** 2026-12-31 (Revised — future possibilities, NOT guaranteed commitments)
- **Stage:** **`V2.0+ — Advanced Features`** — **8 Future Possibilities** (`F-034`–`F-037`, `F-039`, `F-040`, `F-042`, `F-043`)
- **Estimated Total Solo-Dev Effort:** **`44.0 d` min / `59+ d` open-ended** *(bounded maxima sum to `59 d` treating `10+` and `8+` at face value; separate investigations required)*
- **Rule:** Treat these as **optional future explorations**, never committed roadmap promises. Each requires written demand plus a dedicated privacy, permission, or accounting ADR before starting.

---

## 1. Future Possibilities (8 Features)

| Feature ID | Feature Name | Priority | Complexity | Dependencies | Est. Effort | Key Constraint / Risk |
|---|---|---|---|---|---:|---|
| `F-034` | Multi-Currency Ledgers & FX Conversion | P3 | High | `F-003` | 5–7 d | FX rounding & rate staleness; historic snapshots immutable. |
| `F-035` | Savings Goals & Sinking-Fund Milestones | P3 | Medium | `F-004`, `F-010` | 2–3 d | Reservation view only; never double-count account cash. |
| `F-036` | Lending, Borrowing & IOU Tracking | P3 | High | `F-003`, `F-010` | 4–5 d | Principal vs interest semantics; partial settlements. |
| `F-037` | Advanced Credit Card Management (Cycles & Statements) | P3 | High | `F-004`, `F-010` | 4–6 d | Statement close dates, due dates, minimum due, fees. |
| `F-039` | Automatic UPI / SMS / Notification Detection | P3 | High | Privacy review | 5–10 d | Play Store scrutiny on SMS/notification listeners; draft-only. |
| `F-040` | On-Device Receipt Scanning & OCR | P3 | High | Privacy review | 6–10 d | APK bloat (`20–40MB+`), thermal-paper errors; draft-only. |
| `F-042` | Optional Cloud Sync (E2EE) & Multi-Device | P3 | High | Security review | 10+ d | Breaks zero-network guarantee; server ops, CRDT conflicts. |
| `F-043` | Shared Household Budgets & Expenses | P3 | High | `F-042` | 8+ d | Effectively a second product (Splitwise-like); counted in V2.0+ today, potential removal candidate if staying strictly personal. |

---

## 2. Recommended for Complete Removal (Insufficient Value for Expense Tracker)

| Feature ID | Feature Name | Previous Stage | Why Remove |
|---|---|---|---|
| `F-032` | Batch Split & Edit Enhancements | V1.5 | High invariant risk across splits/refunds for minimal personal-tracking value. |
| `F-033` | Off-Budget / Tracking & Investment Accounts | V2.0+ | Turns a simple expense tracker into a net-worth/wealth platform. |
| `F-041` | Voice-Based Expense Entry | V2.0+ | High complexity, accent/Hinglish/amount ambiguity, `RECORD_AUDIO` permission & APK bloat for a `< 5s` tap flow. |
| `F-044` | Optional Supporter / Pro Tier | V2.0+ | Premature monetization/billing complexity (`INTERNET` permission) for a local-first personal tool. |

*Moved out of V2.0+:* **`F-038` Recurring Expense & Subscription Management** was moved **into V1.5** per user roadmap restructuring.

---

## 3. Privacy & Architecture Gate for Any V2.0+ Feature

1. **V1.0 (`19 features`)** shipped and stable with zero `T01`–`T04`, `T06`, `T09` regressions.
2. **Written user demand** justifying maintenance complexity.
3. **Dedicated ADR** covering manifest permissions (`CAMERA`, `INTERNET`, `READ_SMS`/`NotificationListener`), zero-knowledge E2EE, and transparent privacy policy updates.
