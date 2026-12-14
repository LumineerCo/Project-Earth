# LumineerCo • Optional UPI checkout

**Status on 14 December 2026 — development integration, real payments disabled. Do not send funds.**

This [MIT-licensed component](LICENSE) includes the merchant terminal and [client receipt verifier](../game-client/scripts/economy/IslandCheckout.gd). It creates a UPI payment intent and supports manual bank reconciliation, followed by an offline signed receipt. It provides no acquiring bank, merchant onboarding, payment guarantee, automated settlement feed or automatic refund. The game never asks for a PIN, card, bank login, OTP, photo or device identifier. Its public recipient configuration is the VPA supplied by LumineerCo. Account ownership, business eligibility and the displayed beneficiary name remain unverified.

| SKU | Optional finish | Exact charge | Reference prefix |
|---|---|---:|---|
| aurora | Sea glass | ₹5.00, 500 paise | PEA |
| sunset | Rose gold | ₹10.00, 1,000 paise | PES |

## Before enabling a merchant build

1. **Finance** must verify control of the VPA with the receiving bank and obtain any necessary merchant approval. Confirm that the bank provides both the full order reference and an independent transaction ID on a settled credit. If the bank drops or truncates the reference, keep checkout disabled and use a suitable merchant PSP with authenticated order lookup.
2. **Distribution** must review the intended channel. Do not ship this external payment flow for digital goods on Google Play without satisfying applicable billing requirements and any applicable alternative-billing program. Review [the payments policy](https://support.google.com/googleplay/android-developer/answer/9858738) and [India alternative billing requirements](https://support.google.com/googleplay/android-developer/answer/12570971). Keep the public alpha and web unmonetized.
3. **Support** must supply a monitored contact, promised response time, clear refund and replacement terms, consent and age protections, storage and deletion policy, and migration or recovery for lost devices. A paid cosmetic currently attaches to one local profile. A new journey, uninstall or corrupted storage can lose access. A copied save may also copy the entitlement. Resolve account recovery and entitlement revocation before public sales.
4. **Engineering** must protect the merchant terminal. Use a private, access-controlled directory outside both the Git checkout and exported content. The Python 3.10+ terminal needs SQLite and the OpenSSL CLI. Back up the key and ledger separately. Test with throwaway data first.

```bash
umask 077
mkdir -p "$HOME/earth-merchant"
cd "$HOME/earth-merchant"
openssl genrsa -out merchant.pem 2048
openssl rsa -in merchant.pem -pubout -out public.pem
```

5. An approved build must put **only** the text of public.pem into MERCHANT_KEY and a verified support address into CONTACT in IslandCheckout.gd, using a multiline GDScript string for the public key. Preserve line breaks. Keep the private key on the merchant terminal. Changing the public key breaks verification of old receipts. Add multi-key verification and a rotation drill before any rollout.
6. Run the repository verifier on the unconfigured source. It intentionally fails if this public alpha accepts payments. Separately test an isolated merchant build using a mock app and test key. Validate amount, payee, order reference and the app handoff on every supported Android version. Test offline, cancelled, pending, timeout, duplicate, delayed, failed, reversed and restored transactions. Validate refunds and receipt delivery with the provider before permitting public payments. The current release has **no live provider test**.

## Order flow

1. In an enabled build, **Shop & pets → Optional finishes → Review order** shows the beneficiary handle, price, one-journey scope, support contact and order reference. The player must explicitly choose to open a UPI app.
2. The game records a pending item before handoff. The reference uses a SKU prefix and 18 hexadecimal characters derived from the local player ID, SKU and payee. Each profile can have one entitlement per SKU. The order reference deliberately stays stable on retry, and only one pending item can be opened at a time. A provider requiring a fresh reference per attempt needs a server-side attempt ledger before use.
3. A launch result, redirect, app success message, screenshot, transaction number supplied by a player or pending state never grants an item. The merchant checks the receiving bank's own ledger for a **settled INR credit** with the exact payee, amount, reference and unique bank transaction number. Compare with [Google Pay India response guidance](https://developers.google.com/pay/india/api/web/handle-response) and [Android integration guidance](https://developers.google.com/pay/india/api/android/overview).
4. Only after that check, an authorized operator uses the terminal. Replace variable values from independent records. Read the 12-digit UTR from the bank and enter it at the hidden prompt. Unsupported formats or missing references require manual investigation. Never guess an identifier.

```bash
python3 gateway/merchant.py --ledger "$HOME/earth-merchant/orders.db" issue \
  --key "$HOME/earth-merchant/merchant.pem" --order "$PLAYER_ORDER" \
  --bank-ref "$CREDIT_REFERENCE" --payee "$CREDIT_PAYEE" \
  --paise "$CREDIT_PAISE" --confirmed
```

5. The ledger stores order, digest of the UTR, paise, code, issue and reversal times. Treat these as sensitive records. Duplicate settlement of the same order and credit returns the original receipt. A different credit for the same order or reuse of one credit across orders is refused. Investigate and resolve duplicate debits directly through the provider.
6. Deliver the receipt privately to the verified requester. The player chooses the same item, opens **Redeem signed receipt**, and pastes the code. The game verifies an RSA-2048 SHA-256 signature binding the specific profile reference, SKU, price, currency and VPA. A fictional game balance cannot buy a signed receipt. Public preview never grants or persists a finish.
7. If a payment is pending, leave it pending and reconcile. Clear it only after a confirmed failure without debit. A successful launch can still mean a failed or cancelled transfer. If money was debited, investigate the original order before any retry.

## Refunds, incidents and controls

- Complete any refund using approved banking procedures first. Then record it with `python3 gateway/merchant.py --ledger "$HOME/earth-merchant/orders.db" record-refund --order "$PLAYER_ORDER"`. This command marks a ledger entry only. It moves no money. A reversed order cannot be reissued through the terminal.
- Offline copies cannot receive revocations. No local integrity check can stop a determined player from changing a client they control. Keep paid content cosmetic. Add a provider-backed entitlement service, signed event validation, server-side deduplication, reconciliation, customer recovery and revocations before public commercialization.
- If a key is exposed or the ledger is lost, stop issuing receipts and disable new orders. Reconcile actual bank credits, restore the ledger and move clients to a new verified key under an incident plan. Never ask for private banking access in chat.
- Run `python3 -B gateway/test_merchant.py` for synthetic operator tests. The integrated `bash game-client/tools/verify.sh` also tests a synthetic receipt against the Godot client. No test contacts a payment provider.
