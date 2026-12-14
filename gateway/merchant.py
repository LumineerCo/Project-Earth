"""Offline merchant terminal. No network listener and no client-controlled grants."""
import argparse
import base64
import hashlib
import os
from pathlib import Path
import re
import sqlite3
import subprocess

VPA = "lumineerco@ibl"
PRICES = {"A": ("aurora", 500), "S": ("sunset", 1000)}


def order_for(profile, sku):
    prefix = next(code for code, row in PRICES.items() if row[0] == sku)
    digest = hashlib.sha256(f"{profile}|{sku}|{VPA}".encode()).hexdigest()
    return "PE" + prefix + digest[:18].upper()


def issue(db_file, key, *, order, bank_ref, credit_id, paise, payee, confirmed):
    """Operator MUST read the credit and reference from the receiving bank."""
    if confirmed is not True or payee != VPA or bank_ref != order:
        raise ValueError("Unconfirmed credit, payee or reference mismatch")
    if not re.fullmatch(r"PE[AS][0-9A-F]{18}", order):
        raise ValueError("Invalid order")
    sku, price = PRICES[order[2]]
    if type(paise) is not int or paise != price or not re.fullmatch(r"[0-9]{12}", credit_id):
        raise ValueError("Wrong amount or invalid bank transaction number")
    if key.stat().st_mode & 0o077:
        raise ValueError("Keep the private key owner-only (chmod 600)")
    canonical = f"PE1|{order}|{sku}|{price}|INR|{VPA}".encode()
    tx = hashlib.sha256(credit_id.encode()).hexdigest()
    db = sqlite3.connect(db_file, timeout=5)
    try:
        db.execute("""CREATE TABLE IF NOT EXISTS credits (
            order_id TEXT PRIMARY KEY, credit_digest TEXT UNIQUE NOT NULL,
            paise INTEGER NOT NULL, receipt TEXT NOT NULL,
            issued_at TEXT DEFAULT CURRENT_TIMESTAMP, reversed_at TEXT)""")
        db.execute("BEGIN IMMEDIATE")
        row = db.execute("SELECT credit_digest,receipt,reversed_at FROM credits WHERE order_id=?",
                         (order,)).fetchone()
        if row:
            if row[0] != tx or row[2] is not None:
                raise ValueError("Already issued or reversed. Check for duplicate payment.")
            return row[1]
        if db.execute("SELECT 1 FROM credits WHERE credit_digest=?", (tx,)).fetchone():
            raise ValueError("Bank credit already matched to another order")
        sig = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(key)],
                             input=canonical, check=True, capture_output=True).stdout
        if len(sig) != 256:
            raise ValueError("Use an RSA 2048 merchant key")
        code = base64.b64encode(sig).decode()
        db.execute("INSERT INTO credits(order_id,credit_digest,paise,receipt) VALUES(?,?,?,?)",
                   (order, tx, price, code))
        db.commit()
        return code
    finally:
        db.close()


def mark_refunded(db_file, order):
    """Record an already completed bank refund. Does not move funds."""
    if not Path(db_file).is_file():
        raise ValueError("Ledger missing")
    with sqlite3.connect(db_file) as db:
        changed = db.execute("""UPDATE credits SET reversed_at=CURRENT_TIMESTAMP
                             WHERE order_id=? AND reversed_at IS NULL""", (order,))
        if changed.rowcount != 1:
            raise ValueError("Unknown or already reversed order")


def main():
    os.umask(0o077)
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--ledger", type=Path, required=True)
    actions = p.add_subparsers(dest="action", required=True)
    verify = actions.add_parser("issue", help="Only after verifying the settled bank credit")
    verify.add_argument("--key", type=Path, required=True)
    for field in ["order", "bank-ref", "payee"]:
        verify.add_argument("--"+field, required=True)
    verify.add_argument("--paise", type=int, required=True)
    verify.add_argument("--confirmed", action="store_true", required=True)
    reverse = actions.add_parser("record-refund", help="Record a completed bank refund")
    reverse.add_argument("--order", required=True)
    args = vars(p.parse_args())
    ledger = args.pop("ledger")
    try:
        if args.pop("action") == "issue":
            from getpass import getpass
            print(issue(ledger, credit_id=getpass("Receiving bank UTR (12 digits) "), **args))
        else:
            mark_refunded(ledger, args["order"])
    except (ValueError, OSError, sqlite3.Error, subprocess.CalledProcessError) as exc:
        p.error(str(exc))


if __name__ == "__main__":
    main()
