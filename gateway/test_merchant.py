"""Synthetic ledger only. Export one disposable signature for the real Godot verifier."""
import concurrent.futures
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

import merchant


class MerchantTest(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.key = Path(root.name, "key")
        self.db = Path(root.name, "ledger")
        subprocess.run(["openssl", "genrsa", "-out", self.key, "2048"], check=True)
        self.key.chmod(0o600)
        order = merchant.order_for("test-profile", "aurora")
        self.data = dict(order=order, bank_ref=order, credit_id="000001234567",
                         paise=500, payee=merchant.VPA, confirmed=True)

    def grant(self, **change):
        return merchant.issue(self.db, self.key, **{**self.data, **change})

    def test_receipt(self):
        receipt = self.grant()
        self.assertEqual(len(receipt), 344)
        self.assertEqual(receipt, self.grant())
        if path := os.environ.get("PE_QA"):
            pub = subprocess.check_output(["openssl", "rsa", "-in", self.key, "-pubout"],
                                          stderr=subprocess.DEVNULL)
            Path(path, "test-public.pem").write_bytes(pub)
            Path(path, "test.sig").write_text(receipt)

    def test_rejections(self):
        for changes in [dict(paise=5), dict(paise=500.0), dict(payee="someone@example"),
                        dict(confirmed=False), dict(bank_ref="unmatched"), dict(credit_id="test"),
                        dict(order="unmatched", bank_ref="unmatched")]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                self.grant(**changes)

    def test_duplicate(self):
        self.grant()
        other = merchant.order_for("other-profile", "sunset")
        with self.assertRaises(ValueError):
            self.grant(order=other, bank_ref=other, paise=1000)
        with self.assertRaises(ValueError):
            self.grant(credit_id="000002345678")
        self.assertEqual(len(self.grant(order=other, bank_ref=other, paise=1000,
                                        credit_id="000002345678")), 344)

    def test_refund(self):
        self.grant()
        merchant.mark_refunded(self.db, self.data["order"])
        with self.assertRaises(ValueError):
            self.grant()
        with self.assertRaises(ValueError):
            merchant.mark_refunded(self.db, self.data["order"])

    def test_race(self):
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            codes = list(pool.map(lambda _: self.grant(), range(6)))
        self.assertEqual(len(set(codes)), 1)


if __name__ == "__main__":
    unittest.main()
