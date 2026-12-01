import datetime
import re
from zoneinfo import ZoneInfo

from django.db import IntegrityError, transaction
from django.db.models import F, Q, Sum
from django.utils import timezone
from django.utils.dateparse import parse_datetime

from .models import (
    CommissionEntry,
    Event,
    PayoutAccount,
    PayoutNotice,
    PayoutRequest,
    PurchaseOrder,
    School,
    SchoolAttribution,
    new_finance_code,
)

MOSCOW_TZ = ZoneInfo("Europe/Moscow")
COMMISSION_PCT = 30
MIN_PAYOUT_KOPECKS = 100_000
PAYOUT_SLA_BUSINESS_DAYS = 10
REAUTH_MAX_AGE_SECONDS = 15 * 60
MICROS_SCALE = 1_000_000

PRODUCT_LABELS = {
    "premium_1m": "Премиум на 1 месяц",
    "premium_month": "Премиум на 1 месяц",
    "premium_monthly": "Премиум на 1 месяц",
    "premium_3m": "Премиум на 3 месяца",
    "premium_6m": "Премиум на 6 месяцев",
    "premium_12m": "Премиум на 1 год",
    "premium_1y": "Премиум на 1 год",
    "premium_year": "Премиум на 1 год",
    "premium_annual": "Премиум на 1 год",
    "premium_lifetime": "Премиум навсегда",
    "premium": "Премиум-доступ",
}

CHANNEL_LABELS = {
    PurchaseOrder.Channel.WEB: "СБП / Platega",
    PurchaseOrder.Channel.APPSTORE: "App Store",
    PurchaseOrder.Channel.GOOGLEPLAY: "Google Play",
}

# Fixed Russian public holidays under Labor Code Art. 112 (month, day).
RF_FIXED_HOLIDAYS = {
    (1, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (1, 5),
    (1, 6),
    (1, 7),
    (1, 8),
    (2, 23),
    (3, 8),
    (5, 1),
    (5, 9),
    (6, 12),
    (11, 4),
}


class FinanceError(Exception):
    def __init__(self, code, message, status=400):
        super().__init__(message)
        self.code = code
        self.message = message
        self.status = status


def calc_commission_kopecks(net_kopecks):
    """Return 30% rounded to nearest kopeck (half-up for positive amounts)."""
    amount = int(net_kopecks or 0)
    if amount <= 0:
        return 0
    return (amount * COMMISSION_PCT + 50) // 100


def convert_micros_to_kopecks(amount_micros, fx_rate_micros):
    """Convert original currency micros (1e-6 units) via RUB/unit rate (1e-6) to kopecks."""
    if amount_micros is None or fx_rate_micros is None:
        return None
    micros = int(amount_micros)
    rate = int(fx_rate_micros)
    if rate <= 0 or micros < 0:
        return None
    if micros == 0:
        return 0
    # amount_rub * 100 = (micros / 1e6) * (rate / 1e6) * 100 = (micros * rate) / 1e10
    return (micros * rate + 5_000_000_000) // 10_000_000_000


def convert_milliunits_to_kopecks(amount_milliunits, fx_rate_micros):
    if amount_milliunits is None or fx_rate_micros is None:
        return None
    return convert_micros_to_kopecks(int(amount_milliunits) * 1000, fx_rate_micros)


def is_rf_business_day(date_obj):
    if date_obj.weekday() >= 5:
        return False
    return (date_obj.month, date_obj.day) not in RF_FIXED_HOLIDAYS


def add_business_days(start_dt, business_days=PAYOUT_SLA_BUSINESS_DAYS):
    """Add N Russian business days in Moscow time."""
    if timezone.is_naive(start_dt):
        local = timezone.make_aware(start_dt, MOSCOW_TZ)
    else:
        local = start_dt.astimezone(MOSCOW_TZ)
    day = local.date()
    remaining = int(business_days)
    while remaining > 0:
        day += datetime.timedelta(days=1)
        if is_rf_business_day(day):
            remaining -= 1
    end_of_day = datetime.datetime.combine(day, datetime.time(18, 0), tzinfo=MOSCOW_TZ)
    return end_of_day.astimezone(datetime.timezone.utc)


def format_rub_kopecks(kopecks, *, signed=False):
    value = int(kopecks or 0)
    sign = ""
    if value < 0:
        sign = "-"
        value = -value
    elif signed and value > 0:
        sign = "+"
    rub = value // 100
    kop = value % 100
    rub_grouped = f"{rub:,}".replace(",", " ")
    if kop == 0:
        return f"{sign}{rub_grouped} ₽"
    return f"{sign}{rub_grouped},{kop:02d} ₽"


def parse_rub_to_kopecks(raw):
    """Parse decimal RUB input like '1000', '1 250.50', '1250,5' into integer kopecks."""
    text = str(raw or "").strip().replace("\u00a0", "").replace(" ", "").replace(",", ".")
    if not re.fullmatch(r"\d+(?:\.\d{1,2})?", text):
        raise ValueError("invalid_amount")
    if "." in text:
        whole, frac = text.split(".", 1)
        frac = frac.ljust(2, "0")
    else:
        whole, frac = text, "00"
    return int(whole) * 100 + int(frac)


def product_label(product_id):
    key = (product_id or "").strip().lower()
    if not key:
        return "Премиум-доступ"
    if key in PRODUCT_LABELS:
        return PRODUCT_LABELS[key]
    for candidate, label in PRODUCT_LABELS.items():
        if candidate in key:
            return label
    return "Премиум-доступ"


def resolve_attribution(account_id, charged_at):
    """Return active SchoolAttribution for account_id at charged_at, or None."""
    if not account_id or not charged_at:
        return None
    return (
        SchoolAttribution.objects.select_related("school")
        .filter(membership__account_id=account_id, started_at__lte=charged_at)
        .filter(Q(ended_at__isnull=True) | Q(ended_at__gt=charged_at))
        .order_by("-started_at", "-pk")
        .first()
    )


def _unique_public_code(model, prefix):
    code = new_finance_code(prefix)
    while model.objects.filter(public_code=code).exists():
        code = new_finance_code(prefix)
    return code


def _parse_dt(value, *, default_now=False):
    if value is None or value == "":
        return timezone.now() if default_now else None
    if isinstance(value, (int, float)):
        ts = float(value)
        if ts > 1e12:
            ts /= 1000.0
        return datetime.datetime.fromtimestamp(ts, tz=datetime.timezone.utc)
    if isinstance(value, datetime.datetime):
        return (
            timezone.make_aware(value, datetime.timezone.utc)
            if timezone.is_naive(value)
            else value
        )
    parsed = parse_datetime(str(value))
    if parsed is None:
        return timezone.now() if default_now else None
    return (
        timezone.make_aware(parsed, datetime.timezone.utc)
        if timezone.is_naive(parsed)
        else parsed
    )


def _int_or_none(value):
    if value is None or value == "":
        return None
    return int(value)


def _build_entry_note(order, kind):
    channel_name = CHANNEL_LABELS.get(order.channel, order.channel)
    prod = product_label(order.product_id)
    if kind == CommissionEntry.Kind.REFUND:
        suffix = "полный возврат" if order.refunded else "частичный возврат"
        return f"{channel_name} · {prod} ({suffix})"
    return f"{channel_name} · {prod}"


def school_balances(school):
    """Compute signed kopeck balances satisfying confirmed_net == available + reserved + paid."""
    confirmed_net = (
        CommissionEntry.objects.filter(school=school).aggregate(
            total=Sum("amount_kopecks")
        )["total"]
        or 0
    )
    reserved = (
        PayoutRequest.objects.filter(
            school=school,
            status__in=[
                PayoutRequest.Status.NEW,
                PayoutRequest.Status.IN_PROGRESS,
                PayoutRequest.Status.ON_CHECK,
            ],
        ).aggregate(total=Sum("amount_kopecks"))["total"]
        or 0
    )
    paid = (
        PayoutRequest.objects.filter(
            school=school, status=PayoutRequest.Status.PAID
        ).aggregate(total=Sum("amount_kopecks"))["total"]
        or 0
    )
    on_check_payouts = (
        PayoutRequest.objects.filter(
            school=school, status=PayoutRequest.Status.ON_CHECK
        ).aggregate(total=Sum("amount_kopecks"))["total"]
        or 0
    )
    pending_orders = list(
        PurchaseOrder.objects.filter(
            school=school, status=PurchaseOrder.Status.PENDING_REVIEW
        ).only("net_kopecks", "gross_kopecks")
    )
    pending_purchase_commission = sum(
        calc_commission_kopecks(p.net_kopecks or p.gross_kopecks)
        for p in pending_orders
        if (p.net_kopecks or p.gross_kopecks) > 0
    )
    available = confirmed_net - reserved - paid
    return {
        "confirmed_net_kopecks": confirmed_net,
        "available_kopecks": available,
        "withdrawable_kopecks": max(0, available),
        "reserved_kopecks": reserved,
        "paid_kopecks": paid,
        "on_check_payouts_kopecks": on_check_payouts,
        "pending_review_count": len(pending_orders),
        "pending_review_kopecks": pending_purchase_commission,
        "reconciliation_ok": confirmed_net == available + reserved + paid,
    }


def _enforce_non_negative_balance(school):
    balances = school_balances(school)
    if balances["available_kopecks"] >= 0:
        return 0
    return PayoutRequest.objects.filter(
        school=school,
        status__in=[PayoutRequest.Status.NEW, PayoutRequest.Status.IN_PROGRESS],
    ).update(
        status=PayoutRequest.Status.ON_CHECK,
        operator_note="Автопроверка: отрицательный баланс после возврата",
        updated_at=timezone.now(),
    )


def _post_commission_delta(order, target_commission, occurred_at):
    delta = target_commission - order.confirmed_commission_kopecks
    if delta == 0 or not order.school_id:
        return None
    school = School.objects.select_for_update().get(pk=order.school_id)
    kind = (
        CommissionEntry.Kind.PURCHASE if delta > 0 else CommissionEntry.Kind.REFUND
    )
    entry = CommissionEntry.objects.create(
        school=school,
        purchase=order,
        public_code=order.public_code,
        kind=kind,
        amount_kopecks=delta,
        base_net_kopecks=order.net_kopecks,
        note=_build_entry_note(order, kind),
        author="system",
        occurred_at=occurred_at,
    )
    order.confirmed_commission_kopecks = target_commission
    if delta < 0:
        _enforce_non_negative_balance(school)
    return entry


def _resolve_rub_amounts(order, payload):
    currency = (order.original_currency or "RUB").strip().upper() or "RUB"
    if currency == "RUB":
        if not order.fx_rate_micros:
            order.fx_rate_micros = MICROS_SCALE
        gross_kop = _int_or_none(payload.get("grossKopecks"))
        net_kop = _int_or_none(payload.get("netKopecks"))
        if gross_kop is None and order.original_micros is not None:
            gross_kop = convert_micros_to_kopecks(order.original_micros, MICROS_SCALE)
        if net_kop is None and order.net_original_micros is not None:
            net_kop = convert_micros_to_kopecks(order.net_original_micros, MICROS_SCALE)
        if gross_kop is None and net_kop is not None:
            gross_kop = net_kop
        return gross_kop, net_kop, True

    rate = order.fx_rate_micros
    if not rate or rate <= 0:
        return None, None, False
    gross_kop = (
        convert_micros_to_kopecks(order.original_micros, rate)
        if order.original_micros is not None
        else order.gross_kopecks or None
    )
    net_kop = (
        convert_micros_to_kopecks(order.net_original_micros, rate)
        if order.net_original_micros is not None
        else None
    )
    if gross_kop is None and net_kop is not None:
        gross_kop = net_kop
    return gross_kop, net_kop, True


@transaction.atomic
def record_school_purchase(payload):
    """Idempotently ingest purchase/renewal/refund event and post 30% delta commission."""
    if not isinstance(payload, dict):
        raise FinanceError("invalid_payload", "Expected JSON object")

    channel = str(payload.get("channel") or "").strip().lower()
    if channel not in {
        PurchaseOrder.Channel.WEB,
        PurchaseOrder.Channel.APPSTORE,
        PurchaseOrder.Channel.GOOGLEPLAY,
    }:
        raise FinanceError("invalid_channel", "Unsupported channel")

    environment = str(
        payload.get("environment") or PurchaseOrder.Environment.PRODUCTION
    ).strip().lower()
    if environment not in {
        PurchaseOrder.Environment.PRODUCTION,
        PurchaseOrder.Environment.SANDBOX,
    }:
        environment = PurchaseOrder.Environment.PRODUCTION

    external_id = str(payload.get("externalId") or "").strip()
    if not external_id:
        raise FinanceError("missing_external_id", "externalId is required")

    charged_at = _parse_dt(payload.get("chargedAt"), default_now=True)
    occurred_at = _parse_dt(payload.get("occurredAt"), default_now=True)
    account_id = str(payload.get("accountId") or "").strip()

    try:
        with transaction.atomic():
            order = PurchaseOrder.objects.select_for_update().get(
                channel=channel, environment=environment, external_id=external_id
            )
            created = False
    except PurchaseOrder.DoesNotExist:
        try:
            with transaction.atomic():
                order = PurchaseOrder.objects.create(
                    channel=channel,
                    environment=environment,
                    external_id=external_id,
                    public_code=_unique_public_code(PurchaseOrder, "TRX"),
                    account_id=account_id,
                    product_id=str(payload.get("productId") or "")[:120],
                    country=str(payload.get("country") or "")[:8].upper(),
                    charged_at=charged_at,
                )
                created = True
        except IntegrityError:
            order = PurchaseOrder.objects.select_for_update().get(
                channel=channel, environment=environment, external_id=external_id
            )
            created = False

    if account_id and not order.account_id:
        order.account_id = account_id
    if payload.get("productId"):
        order.product_id = str(payload.get("productId"))[:120]
    if payload.get("country"):
        order.country = str(payload.get("country"))[:8].upper()
    if created and charged_at:
        order.charged_at = charged_at

    if environment == PurchaseOrder.Environment.SANDBOX or payload.get("isTest"):
        order.is_test = True

    in_currency = str(payload.get("originalCurrency") or "").strip().upper()
    if in_currency and (created or order.original_currency == "RUB"):
        order.original_currency = in_currency[:8]

    in_gross_micros = _int_or_none(payload.get("originalMicros"))
    if in_gross_micros is None:
        in_gross_micros = _int_or_none(payload.get("grossMicros"))
    in_net_micros = _int_or_none(payload.get("netOriginalMicros"))
    if in_net_micros is None:
        in_net_micros = _int_or_none(payload.get("netMicros"))
    if in_gross_micros is None and in_net_micros is not None and not payload.get("partialRefund"):
        in_gross_micros = in_net_micros

    if in_gross_micros is not None and (order.original_micros is None or in_gross_micros > order.original_micros):
        order.original_micros = in_gross_micros

    in_fx = _int_or_none(payload.get("fxRateMicros"))
    if in_fx and in_fx > 0 and (not order.fx_rate_micros or order.status == PurchaseOrder.Status.PENDING_REVIEW):
        order.fx_rate_micros = in_fx
        order.fx_date = str(payload.get("fxDate") or "")[:10]

    partial_refund = bool(payload.get("partialRefund"))
    full_refund = bool(payload.get("refunded")) and not partial_refund
    if full_refund:
        order.refunded = True

    if order.refunded:
        order.net_original_micros = 0
    elif in_net_micros is not None:
        if (
            order.net_original_micros is not None
            and order.status == PurchaseOrder.Status.PARTIAL_REFUND
            and not partial_refund
        ):
            order.net_original_micros = min(order.net_original_micros, in_net_micros)
        else:
            order.net_original_micros = max(0, in_net_micros)

    if order.school_id is None and order.account_id:
        attr = resolve_attribution(order.account_id, order.charged_at)
        if attr:
            order.attribution = attr
            order.school = attr.school

    if order.status == PurchaseOrder.Status.REJECTED:
        order.save()
        return _serialize_purchase_result(order)

    gross_kop, net_kop, fx_ok = _resolve_rub_amounts(order, payload)
    if gross_kop is not None and gross_kop > order.gross_kopecks:
        order.gross_kopecks = gross_kop

    if order.refunded:
        order.net_kopecks = 0
    elif net_kop is not None:
        if (
            order.status == PurchaseOrder.Status.PARTIAL_REFUND
            and not partial_refund
            and order.net_kopecks > 0
        ):
            order.net_kopecks = min(order.net_kopecks, max(0, net_kop))
        else:
            order.net_kopecks = max(0, net_kop)

    paid = payload.get("paid")
    needs_review = bool(payload.get("needsReview"))
    review_reason = str(payload.get("reviewReason") or "")[:120]

    if order.is_test:
        order.status = PurchaseOrder.Status.IGNORED
        order.review_reason = ""
        _post_commission_delta(order, 0, occurred_at)
        order.save()
        return _serialize_purchase_result(order)

    if order.school_id is None:
        order.status = (
            PurchaseOrder.Status.REFUNDED
            if order.refunded
            else PurchaseOrder.Status.UNATTRIBUTED
        )
        order.review_reason = ""
        order.save()
        return _serialize_purchase_result(order)

    if order.refunded:
        order.status = PurchaseOrder.Status.REFUNDED
        order.review_reason = ""
        _post_commission_delta(order, 0, occurred_at)
        order.save()
        return _serialize_purchase_result(order)

    if needs_review:
        order.status = PurchaseOrder.Status.PENDING_REVIEW
        order.review_reason = review_reason or "manual_check"
        order.save()
        return _serialize_purchase_result(order)

    if not fx_ok:
        order.status = PurchaseOrder.Status.PENDING_REVIEW
        order.review_reason = review_reason or "fx_unavailable"
        order.save()
        return _serialize_purchase_result(order)

    if paid is False and not partial_refund:
        order.net_kopecks = 0
        order.status = PurchaseOrder.Status.IGNORED
        order.review_reason = ""
        _post_commission_delta(order, 0, occurred_at)
        order.save()
        return _serialize_purchase_result(order)

    if paid is None or net_kop is None:
        order.status = PurchaseOrder.Status.PENDING_REVIEW
        order.review_reason = review_reason or "missing_amount"
        order.save()
        return _serialize_purchase_result(order)

    if order.net_kopecks == 0 and not partial_refund:
        order.status = PurchaseOrder.Status.IGNORED
        order.review_reason = ""
        _post_commission_delta(order, 0, occurred_at)
        order.save()
        return _serialize_purchase_result(order)

    target = calc_commission_kopecks(order.net_kopecks)
    is_partial = partial_refund or (
        order.gross_kopecks > 0 and order.net_kopecks < order.gross_kopecks
    )
    order.status = (
        PurchaseOrder.Status.PARTIAL_REFUND
        if is_partial
        else PurchaseOrder.Status.CONFIRMED
    )
    order.review_reason = ""
    _post_commission_delta(order, target, occurred_at)
    order.save()
    return _serialize_purchase_result(order)


def _serialize_purchase_result(order):
    return {
        "id": order.pk,
        "public_code": order.public_code,
        "status": order.status,
        "school_id": order.school_id,
        "gross_kopecks": order.gross_kopecks,
        "net_kopecks": order.net_kopecks,
        "confirmed_commission_kopecks": order.confirmed_commission_kopecks,
        "review_reason": order.review_reason,
        "refunded": order.refunded,
    }


@transaction.atomic
def save_payout_account(school, user, cleaned_data):
    """Create next active version of PayoutAccount without mutating historical ones."""
    School.objects.select_for_update().get(pk=school.pk)
    previous = (
        PayoutAccount.objects.filter(school=school)
        .order_by("-version")
        .first()
    )
    next_version = (previous.version + 1) if previous else 1
    PayoutAccount.objects.filter(school=school, active=True).update(active=False)
    account = PayoutAccount.objects.create(
        school=school,
        version=next_version,
        active=True,
        entity_type=cleaned_data["entity_type"],
        legal_name=cleaned_data["legal_name"].strip(),
        inn=cleaned_data["inn"].strip(),
        kpp=cleaned_data.get("kpp", "").strip(),
        bank_name=cleaned_data["bank_name"].strip(),
        bik=cleaned_data["bik"].strip(),
        corr_account=cleaned_data.get("corr_account", "").strip(),
        settlement_account=cleaned_data["settlement_account"].strip(),
        created_by=user,
    )
    Event.objects.create(
        school=school,
        actor=user,
        action="payout_account.updated",
        subject=f"v{account.version}",
    )
    return account


@transaction.atomic
def create_payout_request(school, user, amount_kopecks, idempotency_key):
    """Atomically reserve available commission into a new PayoutRequest + PayoutNotice."""
    school = School.objects.select_for_update().get(pk=school.pk)
    key = (idempotency_key or "").strip()
    if not key or len(key) > 64:
        raise FinanceError("invalid_idempotency_key", "Некорректный ключ заявки")

    existing = PayoutRequest.objects.filter(
        school=school, idempotency_key=key
    ).first()
    if existing:
        return existing, False

    if not school.active:
        raise FinanceError(
            "school_inactive",
            "Выплаты для этой автошколы приостановлены оператором.",
            status=403,
        )

    account = PayoutAccount.objects.filter(school=school, active=True).first()
    if not account:
        raise FinanceError(
            "missing_payout_account",
            "Сначала укажите банковские реквизиты автошколы.",
        )

    amount = int(amount_kopecks or 0)
    if amount < MIN_PAYOUT_KOPECKS:
        raise FinanceError(
            "below_minimum",
            f"Минимальная сумма вывода — {format_rub_kopecks(MIN_PAYOUT_KOPECKS)}.",
        )

    balances = school_balances(school)
    if balances["available_kopecks"] < 0 or balances["available_kopecks"] < amount:
        raise FinanceError(
            "insufficient_funds",
            f"Доступно к выводу {format_rub_kopecks(balances['withdrawable_kopecks'])}.",
        )

    now = timezone.now()
    payout = PayoutRequest.objects.create(
        public_code=_unique_public_code(PayoutRequest, "PAY"),
        school=school,
        payout_account=account,
        requested_by=user,
        amount_kopecks=amount,
        status=PayoutRequest.Status.NEW,
        idempotency_key=key,
        due_at=add_business_days(now, PAYOUT_SLA_BUSINESS_DAYS),
    )
    PayoutNotice.objects.create(payout=payout)
    Event.objects.create(
        school=school,
        actor=user,
        action="payout.requested",
        subject=f"{payout.public_code} ({format_rub_kopecks(amount)})",
    )
    return payout, True


@transaction.atomic
def cancel_payout_request(school, user, payout_id):
    School.objects.select_for_update().get(pk=school.pk)
    payout = (
        PayoutRequest.objects.select_for_update()
        .filter(pk=payout_id, school=school)
        .first()
    )
    if not payout:
        raise FinanceError("not_found", "Заявка не найдена.", status=404)
    if payout.status != PayoutRequest.Status.NEW:
        raise FinanceError(
            "cannot_cancel",
            "Отменить можно только заявку в статусе «Новая».",
            status=409,
        )
    now = timezone.now()
    payout.status = PayoutRequest.Status.CANCELED
    payout.canceled_at = now
    payout.save(update_fields=["status", "canceled_at", "updated_at"])
    Event.objects.create(
        school=school,
        actor=user,
        action="payout.canceled",
        subject=payout.public_code,
    )
    return payout


def pending_payout_notices(limit=25):
    """Return unsent payout notices WITHOUT bank details or student PII for Telegram."""
    notices = (
        PayoutNotice.objects.select_related("payout__school")
        .filter(sent_at__isnull=True)
        .order_by("created_at")[:limit]
    )
    return [
        {
            "notice_id": n.pk,
            "payout_code": n.payout.public_code,
            "school_id": n.payout.school_id,
            "school_name": n.payout.school.name,
            "amount_kopecks": n.payout.amount_kopecks,
            "status": n.payout.status,
            "due_at": n.payout.due_at.isoformat(),
            "created_at": n.payout.created_at.isoformat(),
        }
        for n in notices
    ]


@transaction.atomic
def ack_payout_notices(results):
    """Mark sent notices or increment attempts + last_error."""
    now = timezone.now()
    updated = 0
    for item in results or []:
        notice_id = _int_or_none(item.get("notice_id"))
        if not notice_id:
            continue
        if item.get("ok"):
            updated += PayoutNotice.objects.filter(
                pk=notice_id, sent_at__isnull=True
            ).update(sent_at=now, attempts=F("attempts") + 1, last_error="")
        else:
            err = str(item.get("error") or "delivery_failed")[:250]
            updated += PayoutNotice.objects.filter(
                pk=notice_id, sent_at__isnull=True
            ).update(attempts=F("attempts") + 1, last_error=err)
    return {"updated": updated}


def _serialize_admin_overview():
    schools = []
    totals = {
        "confirmed_net_kopecks": 0,
        "available_kopecks": 0,
        "reserved_kopecks": 0,
        "paid_kopecks": 0,
    }
    for school in School.objects.order_by("name", "pk"):
        bal = school_balances(school)
        for key in totals:
            totals[key] += bal[key]
        has_account = PayoutAccount.objects.filter(school=school, active=True).exists()
        learners_count = (
            SchoolAttribution.objects.filter(school=school)
            .values("membership__account_id")
            .distinct()
            .count()
        )
        schools.append(
            {
                "id": school.pk,
                "name": school.name,
                "active": school.active,
                "has_active_account": has_account,
                "learners_count": learners_count,
                **bal,
            }
        )

    pending_purchases = []
    for order in (
        PurchaseOrder.objects.select_related("school")
        .filter(status=PurchaseOrder.Status.PENDING_REVIEW)
        .order_by("-updated_at", "-pk")[:100]
    ):
        pending_purchases.append(
            {
                "id": order.pk,
                "public_code": order.public_code,
                "channel": order.channel,
                "environment": order.environment,
                "external_id": order.external_id,
                "country": order.country,
                "product_id": order.product_id,
                "product_label": product_label(order.product_id),
                "charged_at": order.charged_at.isoformat(),
                "school_id": order.school_id,
                "school_name": order.school.name if order.school else "",
                "original_currency": order.original_currency,
                "original_micros": order.original_micros,
                "net_original_micros": order.net_original_micros,
                "fx_rate_micros": order.fx_rate_micros,
                "fx_date": order.fx_date,
                "gross_kopecks": order.gross_kopecks,
                "net_kopecks": order.net_kopecks,
                "review_reason": order.review_reason,
                "review_note": order.review_note,
                "refunded": order.refunded,
            }
        )

    payouts = []
    open_payouts_count = 0
    for p in (
        PayoutRequest.objects.select_related("school", "payout_account")
        .order_by("-created_at", "-pk")[:150]
    ):
        if p.status in {
            PayoutRequest.Status.NEW,
            PayoutRequest.Status.IN_PROGRESS,
            PayoutRequest.Status.ON_CHECK,
        }:
            open_payouts_count += 1
        acc = p.payout_account
        payouts.append(
            {
                "id": p.pk,
                "public_code": p.public_code,
                "school_id": p.school_id,
                "school_name": p.school.name,
                "amount_kopecks": p.amount_kopecks,
                "status": p.status,
                "due_at": p.due_at.isoformat(),
                "created_at": p.created_at.isoformat(),
                "paid_at": p.paid_at.isoformat() if p.paid_at else None,
                "bank_reference": p.bank_reference,
                "operator_name": p.operator_name,
                "operator_note": p.operator_note,
                "account": {
                    "version": acc.version,
                    "entity_type": acc.entity_type,
                    "entity_label": acc.get_entity_type_display(),
                    "legal_name": acc.legal_name,
                    "inn": acc.inn,
                    "kpp": acc.kpp,
                    "bank_name": acc.bank_name,
                    "bik": acc.bik,
                    "corr_account": acc.corr_account,
                    "settlement_account": acc.settlement_account,
                    "masked_summary": acc.masked_summary,
                },
            }
        )

    recent_entries = [
        {
            "id": e.pk,
            "public_code": e.public_code,
            "school_id": e.school_id,
            "school_name": e.school.name,
            "kind": e.kind,
            "amount_kopecks": e.amount_kopecks,
            "base_net_kopecks": e.base_net_kopecks,
            "note": e.note,
            "author": e.author,
            "occurred_at": e.occurred_at.isoformat(),
        }
        for e in CommissionEntry.objects.select_related("school")
        .order_by("-occurred_at", "-pk")[:50]
    ]

    totals["pending_purchases_count"] = len(pending_purchases)
    totals["open_payouts_count"] = open_payouts_count
    return {
        "schools": schools,
        "pending_purchases": pending_purchases,
        "payouts": payouts,
        "recent_entries": recent_entries,
        "totals": totals,
    }


@transaction.atomic
def admin_finance_action(operation, payload):
    """Operator control plane executed via SchoolPortal DO adminFinance RPC."""
    payload = payload or {}
    if operation == "overview":
        return 200, _serialize_admin_overview()

    operator = str(payload.get("operatorName") or "operator").strip()[:120] or "operator"

    if operation == "toggle_school_active":
        school_id = _int_or_none(payload.get("schoolId"))
        school = School.objects.select_for_update().filter(pk=school_id).first()
        if not school:
            return 404, {"error": "school_not_found"}
        school.active = bool(payload.get("active"))
        school.save(update_fields=["active"])
        return 200, {"school_id": school.pk, "active": school.active}

    if operation == "adjust_school":
        school_id = _int_or_none(payload.get("schoolId"))
        amount = _int_or_none(payload.get("amountKopecks"))
        reason = str(payload.get("reason") or "").strip()[:250]
        event_key = str(payload.get("idempotencyKey") or "").strip()[:220] or None
        if not school_id or amount is None or amount == 0:
            return 400, {"error": "invalid_adjustment"}
        if not reason:
            return 400, {"error": "reason_required"}
        school = School.objects.select_for_update().filter(pk=school_id).first()
        if not school:
            return 404, {"error": "school_not_found"}
        if event_key:
            existing = CommissionEntry.objects.filter(event_key=event_key).first()
            if existing:
                return 200, {"entry_id": existing.pk, "balances": school_balances(school)}
        entry = CommissionEntry.objects.create(
            school=school,
            purchase=None,
            public_code=_unique_public_code(CommissionEntry, "ADJ"),
            kind=CommissionEntry.Kind.ADJUSTMENT,
            amount_kopecks=amount,
            base_net_kopecks=0,
            note=reason,
            author=operator,
            event_key=event_key,
            occurred_at=timezone.now(),
        )
        if amount < 0:
            _enforce_non_negative_balance(school)
        return 200, {"entry_id": entry.pk, "balances": school_balances(school)}

    if operation == "resolve_purchase":
        order_id = _int_or_none(payload.get("purchaseId"))
        decision = str(payload.get("decision") or "").strip().lower()
        note = str(payload.get("note") or "").strip()[:250]
        order = PurchaseOrder.objects.select_for_update().filter(pk=order_id).first()
        if not order:
            return 404, {"error": "purchase_not_found"}
        now = timezone.now()
        if decision == "reject":
            order.status = PurchaseOrder.Status.REJECTED
            order.reviewed_by = operator
            order.reviewed_at = now
            order.review_note = note or "Отклонено оператором"
            _post_commission_delta(order, 0, now)
            order.save()
            return 200, _serialize_purchase_result(order)
        if decision != "approve":
            return 400, {"error": "invalid_decision"}
        if order.school_id is None and order.account_id:
            attr = resolve_attribution(order.account_id, order.charged_at)
            if attr:
                order.attribution = attr
                order.school = attr.school
        if order.refunded:
            order.net_kopecks = 0
            order.status = PurchaseOrder.Status.REFUNDED
            order.reviewed_by = operator
            order.reviewed_at = now
            order.review_note = note or "Закрыто после возврата"
            order.review_reason = ""
            _post_commission_delta(order, 0, now)
            order.save()
            return 200, _serialize_purchase_result(order)
        net_kop = _int_or_none(payload.get("netKopecks"))
        if net_kop is None or net_kop <= 0:
            return 400, {"error": "net_kopecks_required"}
        gross_kop = _int_or_none(payload.get("grossKopecks"))
        if gross_kop is not None and gross_kop > order.gross_kopecks:
            order.gross_kopecks = gross_kop
        elif order.gross_kopecks <= 0:
            order.gross_kopecks = net_kop
        order.net_kopecks = net_kop
        fx_rate = _int_or_none(payload.get("fxRateMicros"))
        if fx_rate and fx_rate > 0:
            order.fx_rate_micros = fx_rate
            order.fx_date = str(payload.get("fxDate") or "")[:10]
        order.reviewed_by = operator
        order.reviewed_at = now
        order.review_note = note or "Подтверждено оператором"
        order.review_reason = ""
        if order.school_id is None:
            order.status = PurchaseOrder.Status.UNATTRIBUTED
            order.save()
            return 200, _serialize_purchase_result(order)
        target = calc_commission_kopecks(net_kop)
        order.status = (
            PurchaseOrder.Status.PARTIAL_REFUND
            if net_kop < order.gross_kopecks
            else PurchaseOrder.Status.CONFIRMED
        )
        _post_commission_delta(order, target, now)
        order.save()
        return 200, _serialize_purchase_result(order)

    if operation == "recalculate_fx":
        order_id = _int_or_none(payload.get("purchaseId"))
        fx_rate = _int_or_none(payload.get("fxRateMicros"))
        fx_date = str(payload.get("fxDate") or "")[:10]
        if not order_id or not fx_rate or fx_rate <= 0:
            return 400, {"error": "invalid_fx"}
        order = PurchaseOrder.objects.select_for_update().filter(pk=order_id).first()
        if not order:
            return 404, {"error": "purchase_not_found"}
        if order.status == PurchaseOrder.Status.REJECTED:
            return 409, {"error": "purchase_rejected"}
        order.fx_rate_micros = fx_rate
        order.fx_date = fx_date
        now = timezone.now()
        if order.refunded:
            order.net_kopecks = 0
            order.status = PurchaseOrder.Status.REFUNDED
            order.review_reason = ""
            _post_commission_delta(order, 0, now)
            order.save()
            return 200, _serialize_purchase_result(order)
        gross_kop = convert_micros_to_kopecks(order.original_micros, fx_rate)
        net_micros = (
            order.net_original_micros
            if order.net_original_micros is not None
            else order.original_micros
        )
        net_kop = convert_micros_to_kopecks(net_micros, fx_rate)
        if net_kop is None:
            return 400, {"error": "missing_original_amount"}
        if gross_kop is not None and gross_kop > order.gross_kopecks:
            order.gross_kopecks = gross_kop
        order.net_kopecks = net_kop
        order.review_reason = ""
        order.reviewed_by = operator
        order.reviewed_at = now
        order.review_note = f"Пересчёт по курсу ЦБ ({fx_date or 'дата покупки'})"
        if order.school_id is None:
            order.status = PurchaseOrder.Status.UNATTRIBUTED
            order.save()
            return 200, _serialize_purchase_result(order)
        if net_kop == 0:
            order.status = PurchaseOrder.Status.IGNORED
            _post_commission_delta(order, 0, now)
        else:
            target = calc_commission_kopecks(net_kop)
            order.status = (
                PurchaseOrder.Status.PARTIAL_REFUND
                if (order.gross_kopecks > 0 and net_kop < order.gross_kopecks)
                else PurchaseOrder.Status.CONFIRMED
            )
            _post_commission_delta(order, target, now)
        order.save()
        return 200, _serialize_purchase_result(order)

    if operation in {"payout_take", "payout_check", "payout_reopen", "payout_pay", "payout_reject"}:
        payout_id = _int_or_none(payload.get("payoutId"))
        payout = (
            PayoutRequest.objects.select_for_update()
            .select_related("school")
            .filter(pk=payout_id)
            .first()
        )
        if not payout:
            return 404, {"error": "payout_not_found"}
        school = School.objects.select_for_update().get(pk=payout.school_id)
        if payout.status in {
            PayoutRequest.Status.PAID,
            PayoutRequest.Status.REJECTED,
            PayoutRequest.Status.CANCELED,
        }:
            return 409, {"error": "payout_already_final"}
        note = str(payload.get("note") or "").strip()[:250]
        balances = school_balances(school)

        if operation == "payout_take":
            if balances["available_kopecks"] < 0:
                payout.status = PayoutRequest.Status.ON_CHECK
                payout.operator_note = "Автопроверка: отрицательный баланс"
            else:
                payout.status = PayoutRequest.Status.IN_PROGRESS
            payout.operator_name = operator
            if note:
                payout.operator_note = note
            payout.save()
            return 200, {"id": payout.pk, "status": payout.status}

        if operation == "payout_check":
            payout.status = PayoutRequest.Status.ON_CHECK
            payout.operator_name = operator
            payout.operator_note = note or payout.operator_note or "На ручной проверке"
            payout.save()
            return 200, {"id": payout.pk, "status": payout.status}

        if operation == "payout_reopen":
            if balances["available_kopecks"] < 0:
                return 409, {"error": "negative_balance"}
            payout.status = PayoutRequest.Status.IN_PROGRESS
            payout.operator_name = operator
            if note:
                payout.operator_note = note
            payout.save()
            return 200, {"id": payout.pk, "status": payout.status}

        if operation == "payout_pay":
            bank_ref = str(payload.get("bankReference") or "").strip()[:120]
            if not bank_ref:
                return 400, {"error": "bank_reference_required"}
            if balances["available_kopecks"] < 0:
                payout.status = PayoutRequest.Status.ON_CHECK
                payout.operator_note = "Выплата приостановлена: отрицательный баланс"
                payout.save()
                return 409, {"error": "negative_balance"}
            payout.status = PayoutRequest.Status.PAID
            payout.bank_reference = bank_ref
            payout.operator_name = operator
            payout.operator_note = note or payout.operator_note
            payout.paid_at = _parse_dt(payload.get("paidAt"), default_now=True)
            payout.save()
            return 200, {
                "id": payout.pk,
                "status": payout.status,
                "bank_reference": payout.bank_reference,
                "paid_at": payout.paid_at.isoformat(),
            }

        if operation == "payout_reject":
            if not note:
                return 400, {"error": "reason_required"}
            payout.status = PayoutRequest.Status.REJECTED
            payout.operator_name = operator
            payout.operator_note = note
            payout.save()
            return 200, {"id": payout.pk, "status": payout.status}

    return 400, {"error": "unknown_operation"}
