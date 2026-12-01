import base64
import datetime
import json
import time
from unittest.mock import patch

from allauth.mfa.totp.internal.auth import TOTP, hotp_value
from allauth.socialaccount.models import SocialAccount
from django.contrib.auth import get_user_model
from django.test import Client, TestCase
from django.urls import reverse
from django.utils import timezone

from .finance import (
    COMMISSION_PCT,
    MIN_PAYOUT_KOPECKS,
    FinanceError,
    ack_payout_notices,
    add_business_days,
    admin_finance_action,
    calc_commission_kopecks,
    cancel_payout_request,
    convert_micros_to_kopecks,
    create_payout_request,
    pending_payout_notices,
    record_school_purchase,
    save_payout_account,
    school_balances,
)
from .membership import student_group
from .models import (
    CommissionEntry,
    Employee,
    Group,
    PayoutAccount,
    PayoutNotice,
    PayoutRequest,
    PurchaseOrder,
    School,
    SchoolAttribution,
)


def _valid_account_data(suffix="0001"):
    return {
        "entity_type": PayoutAccount.EntityType.OOO,
        "legal_name": "ООО «Автошкола Альфа»",
        "inn": "7701234567",
        "kpp": "770101001",
        "bank_name": "ПАО Сбербанк",
        "bik": "044525225",
        "corr_account": "30101810400000000225",
        "settlement_account": f"4070281090000000{suffix}",
    }


class SchoolFinanceEngineTests(TestCase):
    def setUp(self):
        User = get_user_model()
        self.manager_a = User.objects.create_user(
            username="mgr_a", email="mgr_a@example.test", password="Password123!"
        )
        self.instructor_a = User.objects.create_user(
            username="inst_a", email="inst_a@example.test", password="Password123!"
        )
        self.manager_b = User.objects.create_user(
            username="mgr_b", email="mgr_b@example.test", password="Password123!"
        )

        self.school_a = School.objects.create(name="Автошкола Альфа")
        self.school_b = School.objects.create(name="Автошкола Бета")

        self.emp_mgr_a = Employee.objects.create(
            school=self.school_a,
            user=self.manager_a,
            name="Анна Управляющая",
            role=Employee.Role.MANAGER,
            terms_version="test",
        )
        self.emp_inst_a = Employee.objects.create(
            school=self.school_a,
            user=self.instructor_a,
            name="Иван Инструктор",
            role=Employee.Role.INSTRUCTOR,
            terms_version="test",
        )
        self.emp_mgr_b = Employee.objects.create(
            school=self.school_b,
            user=self.manager_b,
            name="Борис Бета",
            role=Employee.Role.MANAGER,
            terms_version="test",
        )

        self.group_a = Group.objects.create(
            instructor=self.emp_mgr_a, name="Группа А-1"
        )
        self.group_b = Group.objects.create(
            instructor=self.emp_mgr_b, name="Группа Б-1"
        )

    def _join(self, account_id, group, name="Иван СекретныйСтудент"):
        _, snap = student_group(account_id, "preview", {"invite": group.invite_code})
        status, body = student_group(
            account_id,
            "join",
            {
                "invite": group.invite_code,
                "version": snap["version"],
                "consentVersion": snap["consentVersion"],
                "name": name,
            },
        )
        self.assertEqual(status, 200)
        return body["version"]

    def test_controller_370_partial_and_full_refund_math_and_idempotency(self):
        self._join("acc_1", self.group_a)
        charged = timezone.now().isoformat()

        # Sale: 370 RUB -> +111 RUB (11_100 kopecks)
        res = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-370",
                "accountId": "acc_1",
                "productId": "premium_year",
                "chargedAt": charged,
                "paid": True,
                "grossKopecks": 37_000,
                "netKopecks": 37_000,
            }
        )
        self.assertEqual(res["confirmed_commission_kopecks"], 11_100)
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 11_100)

        # Replay of identical webhook is idempotent
        replay = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-370",
                "accountId": "acc_1",
                "productId": "premium_year",
                "chargedAt": charged,
                "paid": True,
                "grossKopecks": 37_000,
                "netKopecks": 37_000,
            }
        )
        self.assertEqual(replay["confirmed_commission_kopecks"], 11_100)
        self.assertEqual(CommissionEntry.objects.filter(school=self.school_a).count(), 1)

        # Partial refund: 100 RUB returned -> net 270 RUB -> target 81 RUB -> delta -30 RUB
        res2 = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-370",
                "accountId": "acc_1",
                "productId": "premium_year",
                "chargedAt": charged,
                "paid": True,
                "partialRefund": True,
                "grossKopecks": 37_000,
                "netKopecks": 27_000,
            }
        )
        self.assertEqual(res2["status"], PurchaseOrder.Status.PARTIAL_REFUND)
        self.assertEqual(res2["confirmed_commission_kopecks"], 8_100)
        entries = list(
            CommissionEntry.objects.filter(school=self.school_a).order_by("pk")
        )
        self.assertEqual([e.amount_kopecks for e in entries], [11_100, -3_000])

        # Stale sale replay after partial refund must NOT increase commission back
        record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-370",
                "accountId": "acc_1",
                "productId": "premium_year",
                "chargedAt": charged,
                "paid": True,
                "grossKopecks": 37_000,
                "netKopecks": 37_000,
            }
        )
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 8_100)

        # Full refund -> target 0 -> delta -81 RUB
        res3 = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-370",
                "accountId": "acc_1",
                "productId": "premium_year",
                "chargedAt": charged,
                "paid": False,
                "refunded": True,
            }
        )
        self.assertEqual(res3["status"], PurchaseOrder.Status.REFUNDED)
        self.assertEqual(res3["confirmed_commission_kopecks"], 0)
        entries = list(
            CommissionEntry.objects.filter(school=self.school_a).order_by("pk")
        )
        self.assertEqual([e.amount_kopecks for e in entries], [11_100, -3_000, -8_100])
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 0)

    def test_attribution_prejoin_leave_switch_and_refund_original_school(self):
        t0 = timezone.now() - datetime.timedelta(days=20)
        # Join School A
        with patch("django.utils.timezone.now", return_value=t0):
            v1 = self._join("acc_switch", self.group_a)

        # Pre-join purchase -> 0 RUB
        pre = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-prejoin",
                "accountId": "acc_switch",
                "chargedAt": (t0 - datetime.timedelta(days=1)).isoformat(),
                "paid": True,
                "originalCurrency": "RUB",
                "grossKopecks": 100_000,
                "netKopecks": 100_000,
            }
        )
        self.assertEqual(pre["status"], PurchaseOrder.Status.UNATTRIBUTED)
        self.assertIsNone(pre["school_id"])

        # Student leaves School A at t1, then buys at t2 before joining School B -> School A still credited (A2)!
        t1 = t0 + datetime.timedelta(days=5)
        with patch("django.utils.timezone.now", return_value=t1):
            st, _ = student_group("acc_switch", "leave", {"version": v1})
            self.assertEqual(st, 200)
        t2 = t1 + datetime.timedelta(days=2)
        post_leave = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-postleave",
                "accountId": "acc_switch",
                "chargedAt": t2.isoformat(),
                "paid": True,
                "grossKopecks": 100_000,
                "netKopecks": 100_000,
            }
        )
        self.assertEqual(post_leave["school_id"], self.school_a.pk)
        self.assertEqual(post_leave["confirmed_commission_kopecks"], 30_000)

        # Student switches to School B at t3
        t3 = t1 + datetime.timedelta(days=5)
        with patch("django.utils.timezone.now", return_value=t3):
            self._join("acc_switch", self.group_b)

        # Purchase >= t3 credits School B
        after_switch = record_school_purchase(
            {
                "channel": "googleplay",
                "environment": "production",
                "externalId": "GPA.AFTER-SWITCH",
                "accountId": "acc_switch",
                "chargedAt": (t3 + datetime.timedelta(seconds=1)).isoformat(),
                "paid": True,
                "originalCurrency": "RUB",
                "grossKopecks": 200_000,
                "netKopecks": 200_000,
            }
        )
        self.assertEqual(after_switch["school_id"], self.school_b.pk)
        self.assertEqual(after_switch["confirmed_commission_kopecks"], 60_000)

        # Purchase with date before t3 (delayed notification) credits School A
        delayed_old = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-delayed-old",
                "accountId": "acc_switch",
                "chargedAt": (t3 - datetime.timedelta(hours=1)).isoformat(),
                "paid": True,
                "originalCurrency": "RUB",
                "grossKopecks": 50_000,
                "netKopecks": 50_000,
            }
        )
        self.assertEqual(delayed_old["school_id"], self.school_a.pk)
        self.assertEqual(delayed_old["confirmed_commission_kopecks"], 15_000)

        # Refund of post_leave purchase after student is in School B debits School A, not B!
        refund_a = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-postleave",
                "accountId": "acc_switch",
                "chargedAt": t2.isoformat(),
                "paid": False,
                "refunded": True,
            }
        )
        self.assertEqual(refund_a["school_id"], self.school_a.pk)
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 15_000)
        self.assertEqual(school_balances(self.school_b)["available_kopecks"], 60_000)

    def test_refund_before_sale_trials_and_sandbox_yield_zero(self):
        self._join("acc_edge", self.group_a)
        now = timezone.now().isoformat()

        # Refund arrives before sale
        r1 = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-rbs",
                "accountId": "acc_edge",
                "chargedAt": now,
                "paid": False,
                "refunded": True,
            }
        )
        self.assertTrue(r1["refunded"])
        self.assertEqual(r1["confirmed_commission_kopecks"], 0)

        # Late sale arrival for same transaction must stay refunded=True and commission=0
        r2 = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-rbs",
                "accountId": "acc_edge",
                "chargedAt": now,
                "paid": True,
                "refunded": False,
                "originalCurrency": "RUB",
                "grossKopecks": 100_000,
                "netKopecks": 100_000,
            }
        )
        self.assertTrue(r2["refunded"])
        self.assertEqual(r2["confirmed_commission_kopecks"], 0)

        # Trial & Sandbox yield 0
        trial = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-trial",
                "accountId": "acc_edge",
                "chargedAt": now,
                "paid": False,
            }
        )
        sandbox = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "sandbox",
                "externalId": "apple-sandbox",
                "accountId": "acc_edge",
                "chargedAt": now,
                "paid": True,
                "isTest": True,
                "originalCurrency": "RUB",
                "grossKopecks": 100_000,
                "netKopecks": 100_000,
            }
        )
        self.assertEqual(trial["confirmed_commission_kopecks"], 0)
        self.assertEqual(sandbox["confirmed_commission_kopecks"], 0)
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 0)

    def test_fx_conversion_pending_review_and_recalculate(self):
        self._join("acc_fx", self.group_a)
        charged = timezone.now().isoformat()

        # Known USD rate: $10.00 @ 90.00 RUB/USD = 900.00 RUB -> 270.00 RUB (27_000 kopecks)
        usd_ok = record_school_purchase(
            {
                "channel": "googleplay",
                "environment": "production",
                "externalId": "GPA.USD-1",
                "accountId": "acc_fx",
                "chargedAt": charged,
                "paid": True,
                "originalCurrency": "USD",
                "originalMicros": 10_000_000,
                "netOriginalMicros": 10_000_000,
                "fxRateMicros": 90_000_000,
                "fxDate": "2026-11-30",
            }
        )
        self.assertEqual(usd_ok["net_kopecks"], 90_000)
        self.assertEqual(usd_ok["confirmed_commission_kopecks"], 27_000)

        # Partial refund $7.00 net -> 630 RUB -> target 189 RUB -> delta -81 RUB
        usd_part = record_school_purchase(
            {
                "channel": "googleplay",
                "environment": "production",
                "externalId": "GPA.USD-1",
                "accountId": "acc_fx",
                "chargedAt": charged,
                "paid": True,
                "partialRefund": True,
                "originalCurrency": "USD",
                "originalMicros": 10_000_000,
                "netOriginalMicros": 7_000_000,
            }
        )
        self.assertEqual(usd_part["net_kopecks"], 63_000)
        self.assertEqual(usd_part["confirmed_commission_kopecks"], 18_900)

        # Missing FX -> pending_review until CBR FX arrives
        missing_fx = record_school_purchase(
            {
                "channel": "appstore",
                "environment": "production",
                "externalId": "apple-eur-1",
                "accountId": "acc_fx",
                "chargedAt": charged,
                "paid": True,
                "originalCurrency": "EUR",
                "originalMicros": 5_000_000,
                "netOriginalMicros": 5_000_000,
            }
        )
        self.assertEqual(missing_fx["status"], PurchaseOrder.Status.PENDING_REVIEW)
        self.assertEqual(missing_fx["review_reason"], "fx_unavailable")
        self.assertEqual(school_balances(self.school_a)["pending_review_count"], 1)

        # Operator / CBR recalculation at 100 RUB/EUR -> 500 RUB -> +150 RUB (15_000 kopecks)
        st, recalced = admin_finance_action(
            "recalculate_fx",
            {
                "purchaseId": missing_fx["id"],
                "fxRateMicros": 100_000_000,
                "fxDate": "2026-12-01",
                "operatorName": "cbr-sync",
            },
        )
        self.assertEqual(st, 200)
        self.assertEqual(recalced["status"], PurchaseOrder.Status.CONFIRMED)
        self.assertEqual(recalced["confirmed_commission_kopecks"], 15_000)
        self.assertEqual(school_balances(self.school_a)["pending_review_count"], 0)
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 33_900)

        # Mismatch order -> pending_review -> operator rejects
        mismatch = record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-mismatch",
                "accountId": "acc_fx",
                "chargedAt": charged,
                "paid": True,
                "needsReview": True,
                "reviewReason": "mismatch",
                "grossKopecks": 50_000,
                "netKopecks": 50_000,
            }
        )
        self.assertEqual(mismatch["status"], PurchaseOrder.Status.PENDING_REVIEW)
        st, rejected = admin_finance_action(
            "resolve_purchase",
            {
                "purchaseId": mismatch["id"],
                "decision": "reject",
                "note": "Сумма не сошлась",
                "operatorName": "ops",
            },
        )
        self.assertEqual(st, 200)
        self.assertEqual(rejected["status"], PurchaseOrder.Status.REJECTED)
        self.assertEqual(rejected["confirmed_commission_kopecks"], 0)

    def test_business_days_negative_balance_payout_lifecycle_and_privacy(self):
        # Verify RF business days skip New Year Jan 1-8 and weekends
        ny = datetime.datetime(2026, 12, 30, 12, 0, tzinfo=datetime.timezone.utc)
        due = add_business_days(ny, 10)
        # 2026-12-31 is Thursday (1st business day), Jan 1-8 holidays + Jan 9-10 weekend, Jan 11 Mon .. Jan 22 Thu (10th)
        self.assertEqual(due.astimezone(datetime.timezone(datetime.timedelta(hours=3))).date(), datetime.date(2027, 1, 21))

        self._join("acc_pay", self.group_a, name="СЕКРЕТНОЕ ИМЯ УЧЕНИКА")
        charged = timezone.now().isoformat()
        # Earn 1 200 RUB commission from 4 000 RUB purchase
        record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-4000",
                "accountId": "acc_pay",
                "chargedAt": charged,
                "paid": True,
                "grossKopecks": 400_000,
                "netKopecks": 400_000,
            }
        )
        acc_v1 = save_payout_account(self.school_a, self.manager_a, _valid_account_data("1111"))
        self.assertEqual(acc_v1.version, 1)

        # Below minimum fails
        with self.assertRaises(FinanceError) as cm:
            create_payout_request(self.school_a, self.manager_a, 99_999, "k1")
        self.assertEqual(cm.exception.code, "below_minimum")

        # 1 000 RUB succeeds + idempotency key deduplicates
        p1, created = create_payout_request(self.school_a, self.manager_a, 100_000, "k-idem")
        self.assertTrue(created)
        p1_dup, created2 = create_payout_request(self.school_a, self.manager_a, 100_000, "k-idem")
        self.assertFalse(created2)
        self.assertEqual(p1.pk, p1_dup.pk)

        # Exceeding remaining 200 RUB fails
        with self.assertRaises(FinanceError) as cm2:
            create_payout_request(self.school_a, self.manager_a, 100_000, "k-second")
        self.assertEqual(cm2.exception.code, "insufficient_funds")

        # Payout account edit creates v2 while p1 retains v1
        acc_v2 = save_payout_account(self.school_a, self.manager_a, _valid_account_data("2222"))
        self.assertEqual(acc_v2.version, 2)
        p1.refresh_from_db()
        self.assertEqual(p1.payout_account.version, 1)

        # Pending notice for Telegram NEVER includes bank account or student PII
        notices = pending_payout_notices()
        self.assertEqual(len(notices), 1)
        notices_json = json.dumps(notices, ensure_ascii=False)
        self.assertNotIn("40702810", notices_json)
        self.assertNotIn("7701234567", notices_json)
        self.assertNotIn("СЕКРЕТНОЕ ИМЯ", notices_json)
        self.assertNotIn("acc_pay", notices_json)

        # Refund creates negative balance (-1 200 RUB -> net 0 - 1 000 reserved = -1 000 available)
        # Active NEW payout is automatically moved to ON_CHECK and blocked from payout_pay!
        record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-4000",
                "accountId": "acc_pay",
                "chargedAt": charged,
                "paid": False,
                "refunded": True,
            }
        )
        p1.refresh_from_db()
        self.assertEqual(p1.status, PayoutRequest.Status.ON_CHECK)
        bal = school_balances(self.school_a)
        self.assertEqual(bal["available_kopecks"], -100_000)
        self.assertTrue(bal["reconciliation_ok"])

        st, err = admin_finance_action(
            "payout_pay",
            {"payoutId": p1.pk, "bankReference": "PP-1", "operatorName": "op"},
        )
        self.assertEqual(st, 409)
        self.assertEqual(err["error"], "negative_balance")

        # Cancel refused because status is ON_CHECK (only NEW is cancelable)
        with self.assertRaises(FinanceError):
            cancel_payout_request(self.school_a, self.manager_a, p1.pk)

        # Operator adds +1000 adjustment restoring balance -> reopen -> pay with mandatory bankReference
        admin_finance_action(
            "adjust_school",
            {
                "schoolId": self.school_a.pk,
                "amountKopecks": 100_000,
                "reason": "Компенсация",
                "operatorName": "op",
                "idempotencyKey": "adj-1",
            },
        )
        self.assertEqual(school_balances(self.school_a)["available_kopecks"], 0)
        st, _ = admin_finance_action("payout_reopen", {"payoutId": p1.pk, "operatorName": "op"})
        self.assertEqual(st, 200)
        st_no_ref, _ = admin_finance_action("payout_pay", {"payoutId": p1.pk, "operatorName": "op"})
        self.assertEqual(st_no_ref, 400)
        st_ok, paid = admin_finance_action(
            "payout_pay",
            {"payoutId": p1.pk, "bankReference": "ПП-7788", "operatorName": "op"},
        )
        self.assertEqual(st_ok, 200)
        self.assertEqual(paid["status"], PayoutRequest.Status.PAID)
        bal_final = school_balances(self.school_a)
        self.assertEqual(bal_final["paid_kopecks"], 100_000)
        self.assertTrue(bal_final["reconciliation_ok"])

        ack_payout_notices([{"notice_id": notices[0]["notice_id"], "ok": True}])
        self.assertEqual(pending_payout_notices(), [])


class SchoolFinanceViewsAndReauthTests(TestCase):
    def setUp(self):
        User = get_user_model()
        self.manager = User.objects.create_user(
            username="mgr", email="mgr@example.test", password="StrongPassword1!"
        )
        self.instructor = User.objects.create_user(
            username="inst", email="inst@example.test", password="StrongPassword1!"
        )
        self.school = School.objects.create(name="Школа Драйв")
        self.emp_mgr = Employee.objects.create(
            school=self.school,
            user=self.manager,
            name="Директор Драйва",
            role=Employee.Role.MANAGER,
            terms_version="test",
        )
        Employee.objects.create(
            school=self.school,
            user=self.instructor,
            name="Инструктор",
            role=Employee.Role.INSTRUCTOR,
            terms_version="test",
        )
        self.group = Group.objects.create(instructor=self.emp_mgr, name="Б-1")

    def test_instructor_forbidden_and_manager_no_pii_and_cancel_new(self):
        inst_client = Client()
        inst_client.force_login(self.instructor)
        for route in [
            reverse("finance"),
            reverse("finance_reauth"),
            reverse("finance_account"),
        ]:
            self.assertEqual(inst_client.get(route).status_code, 403)

        _, snap = student_group("acc_secret_999", "preview", {"invite": self.group.invite_code})
        student_group(
            "acc_secret_999",
            "join",
            {
                "invite": self.group.invite_code,
                "version": snap["version"],
                "consentVersion": snap["consentVersion"],
                "name": "Пётр Секретов",
            },
        )
        record_school_purchase(
            {
                "channel": "web",
                "environment": "production",
                "externalId": "platega-5000",
                "accountId": "acc_secret_999",
                "productId": "premium_year",
                "chargedAt": timezone.now().isoformat(),
                "paid": True,
                "grossKopecks": 500_000,
                "netKopecks": 500_000,
            }
        )

        mgr = Client()
        mgr.force_login(self.manager)
        # Fresh login allows /finance/account/ directly
        resp_acc = mgr.post(reverse("finance_account"), _valid_account_data())
        self.assertRedirects(resp_acc, reverse("finance"))

        # Withdraw 1 000 RUB triggers X-School-Payout-Ping header
        resp_w = mgr.post(
            reverse("finance_withdraw"),
            {"amount": "1000", "idempotency_key": "web-idem-1"},
        )
        self.assertEqual(resp_w.status_code, 302)
        self.assertEqual(resp_w["X-School-Payout-Ping"], "1")
        payout = PayoutRequest.objects.get(school=self.school)

        # Ledger view contains anonymized public_code, NO student name or account_id
        resp_fin = mgr.get(reverse("finance"))
        self.assertEqual(resp_fin.status_code, 200)
        html = resp_fin.content.decode()
        self.assertIn(payout.public_code, html)
        self.assertNotIn("Пётр Секретов", html)
        self.assertNotIn("acc_secret_999", html)

        # Cancel NEW payout via POST
        resp_cancel = mgr.post(reverse("finance_cancel_payout", args=[payout.pk]))
        self.assertRedirects(resp_cancel, reverse("finance"))
        payout.refresh_from_db()
        self.assertEqual(payout.status, PayoutRequest.Status.CANCELED)
        self.assertEqual(school_balances(self.school)["available_kopecks"], 150_000)

    def test_stale_reauth_password_totp_and_pdd_sso_reauth(self):
        secret = base64.b32encode(b"12345678901234567890").decode("ascii")
        TOTP.activate(self.manager, secret)

        mgr = Client()
        mgr.force_login(self.manager)
        # Note: has_totp triggers session check in school_view; simulate enrolled session like login flow
        session = mgr.session
        session["totp_enrolled_user"] = self.manager.pk
        session["school_reauth_at"] = time.time() - 3600  # stale > 15m
        session.save()

        # Stale session redirects finance_account and finance_withdraw to finance_reauth
        resp = mgr.get(reverse("finance_account"))
        self.assertEqual(resp.status_code, 302)
        self.assertIn(reverse("finance_reauth"), resp["Location"])

        resp_w = mgr.post(
            reverse("finance_withdraw"),
            {"amount": "1000", "idempotency_key": "stale-1"},
        )
        self.assertEqual(resp_w.status_code, 302)
        self.assertIn(reverse("finance_reauth"), resp_w["Location"])

        # Reauth requires valid password AND TOTP
        bad = mgr.post(
            reverse("finance_reauth"),
            {"password": "StrongPassword1!", "otp_code": "000000", "next": reverse("finance_account")},
        )
        self.assertEqual(bad.status_code, 200)
        self.assertTrue(bad.context["form"].errors)

        code = f"{hotp_value(secret, int(time.time()) // 30):06d}"
        ok = mgr.post(
            reverse("finance_reauth"),
            {"password": "StrongPassword1!", "otp_code": code, "next": reverse("finance_account")},
        )
        self.assertRedirects(ok, reverse("finance_account"), fetch_redirect_response=True)

        # PDD SSO reauth checks matching linked SocialAccount
        SocialAccount.objects.create(user=self.manager, provider="yandex", uid="y-mgr-1")
        session = mgr.session
        session["school_reauth_at"] = time.time() - 3600
        session.save()

        start_resp = mgr.post(
            reverse("pdd_login"), {"process": "reauth", "next": reverse("finance")}
        )
        self.assertEqual(start_resp.status_code, 302)
        state = mgr.session["school_pdd_login"]["state"]

        # Mismatched user rejected with 403
        with patch(
            "portal.pdd_login.redeem",
            return_value={"provider": "yandex", "uid": "y-someone-else"},
        ):
            bad_sso = mgr.get(
                reverse("pdd_callback"), {"code": "a" * 64, "state": state}
            )
            self.assertEqual(bad_sso.status_code, 403)

        # Restart and succeed with owner's PDD account
        mgr.post(reverse("pdd_login"), {"process": "reauth", "next": reverse("finance")})
        state2 = mgr.session["school_pdd_login"]["state"]
        with patch(
            "portal.pdd_login.redeem",
            return_value={"provider": "yandex", "uid": "y-mgr-1"},
        ):
            ok_sso = mgr.get(
                reverse("pdd_callback"), {"code": "b" * 64, "state": state2}
            )
            self.assertEqual(ok_sso.status_code, 302)
            self.assertEqual(ok_sso["Location"], reverse("finance"))
        self.assertEqual(mgr.get(reverse("finance_account")).status_code, 200)
