import secrets
import uuid

from django.conf import settings
from django.db import models
from django.utils import timezone


class School(models.Model):
    name = models.CharField(max_length=100)
    active = models.BooleanField(default=True)


class Employee(models.Model):
    class Role(models.TextChoices):
        MANAGER = "manager", "Управляющий"
        INSTRUCTOR = "instructor", "Инструктор"

    school = models.ForeignKey(School, on_delete=models.PROTECT, related_name="staff")
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name="school_roles"
    )
    name = models.CharField(max_length=100)
    role = models.CharField(max_length=12, choices=Role.choices)
    active = models.BooleanField(default=True)
    accepted_at = models.DateTimeField(auto_now_add=True)
    terms_version = models.CharField(max_length=32)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["school", "user"], name="one_school_employee"
            )
        ]

    @property
    def manager(self):
        return self.role == self.Role.MANAGER

    def __str__(self):
        return self.name


def new_group_code():
    return "".join(
        secrets.choice("23456789ABCDEFGHJKLMNPQRSTUVWXYZ") for _ in range(10)
    )


class Group(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    instructor = models.ForeignKey(
        Employee, on_delete=models.PROTECT, related_name="groups"
    )
    name = models.CharField(max_length=90)
    created_at = models.DateTimeField(auto_now_add=True)
    archived = models.BooleanField(default=False)
    invite_code = models.CharField(
        max_length=10, null=True, unique=True, default=new_group_code
    )
    # Changing this nonce invalidates the signed public link without storing its bearer token.
    invite_nonce = models.UUIDField(
        default=uuid.uuid4, null=True, editable=False, unique=True
    )


class Learner(models.Model):
    """Membership history. Legacy demo rows have no PDD account."""

    group = models.ForeignKey(Group, on_delete=models.PROTECT, related_name="learners")
    name = models.CharField(max_length=100)
    joined_at = models.DateTimeField(default=timezone.now)
    account_id = models.CharField(max_length=190, null=True)
    ended_at = models.DateTimeField(null=True)
    join_method = models.CharField(max_length=8, default="")
    consent_version = models.CharField(max_length=32, default="")

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["account_id"],
                condition=models.Q(ended_at__isnull=True, account_id__isnull=False),
                name="one_current_learner_group",
            )
        ]


class SchoolAttribution(models.Model):
    membership = models.OneToOneField(Learner, on_delete=models.PROTECT)
    school = models.ForeignKey(School, on_delete=models.PROTECT)
    started_at = models.DateTimeField()
    ended_at = models.DateTimeField(null=True)
    rules_version = models.CharField(max_length=32)


class StaffInvite(models.Model):
    school = models.ForeignKey(School, on_delete=models.CASCADE, related_name="invites")
    email = models.EmailField()
    sender = models.ForeignKey(Employee, on_delete=models.PROTECT)
    digest = models.CharField(max_length=64, unique=True)
    expires_at = models.DateTimeField()

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["school", "email"], name="one_addressed_invite"
            )
        ]


class Event(models.Model):
    school = models.ForeignKey(School, on_delete=models.PROTECT)
    actor = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.PROTECT)
    action = models.CharField(max_length=40)
    subject = models.CharField(max_length=100, blank=True)
    at = models.DateTimeField(auto_now_add=True)


class AccessNotice(models.Model):
    email = models.EmailField()
    subject = models.CharField(max_length=120)
    body = models.TextField()


def new_finance_code(prefix):
    alphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
    return f"{prefix}-" + "".join(secrets.choice(alphabet) for _ in range(8))


def new_idempotency_key():
    return uuid.uuid4().hex


class PayoutAccount(models.Model):
    """Versioned bank details for school commission payouts."""

    class EntityType(models.TextChoices):
        OOO = "ooo", "ООО"
        IP = "ip", "ИП"
        SELF_EMPLOYED = "self_employed", "Самозанятый"

    school = models.ForeignKey(
        School, on_delete=models.PROTECT, related_name="payout_accounts"
    )
    version = models.PositiveIntegerField(default=1)
    active = models.BooleanField(default=True)
    entity_type = models.CharField(
        max_length=16, choices=EntityType.choices, default=EntityType.OOO
    )
    legal_name = models.CharField(max_length=160)
    inn = models.CharField(max_length=12)
    kpp = models.CharField(max_length=9, blank=True)
    bank_name = models.CharField(max_length=140)
    bik = models.CharField(max_length=9)
    corr_account = models.CharField(max_length=20, blank=True)
    settlement_account = models.CharField(max_length=20)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="created_payout_accounts",
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["school", "version"],
                name="unique_school_payout_account_version",
            ),
            models.UniqueConstraint(
                fields=["school"],
                condition=models.Q(active=True),
                name="one_active_payout_account",
            ),
        ]

    @property
    def masked_summary(self):
        tail = self.settlement_account[-4:] if self.settlement_account else "????"
        return f"{self.bank_name} ·••{tail}"


class PurchaseOrder(models.Model):
    """Deduplicated payment/refund state ingested from install-notifier."""

    class Channel(models.TextChoices):
        WEB = "web", "СБП / Platega"
        APPSTORE = "appstore", "App Store"
        GOOGLEPLAY = "googleplay", "Google Play"

    class Environment(models.TextChoices):
        PRODUCTION = "production", "Production"
        SANDBOX = "sandbox", "Sandbox"

    class Status(models.TextChoices):
        CONFIRMED = "confirmed", "Подтверждена"
        PARTIAL_REFUND = "partial_refund", "Частичный возврат"
        REFUNDED = "refunded", "Возврат"
        PENDING_REVIEW = "pending_review", "На проверке"
        REJECTED = "rejected", "Отклонена"
        UNATTRIBUTED = "unattributed", "Без автошколы"
        IGNORED = "ignored", "Без начисления"

    channel = models.CharField(max_length=16, choices=Channel.choices)
    environment = models.CharField(
        max_length=16, choices=Environment.choices, default=Environment.PRODUCTION
    )
    external_id = models.CharField(max_length=190)
    public_code = models.CharField(max_length=24, unique=True)
    account_id = models.CharField(max_length=190, db_index=True)
    product_id = models.CharField(max_length=120, blank=True)
    country = models.CharField(max_length=8, blank=True)
    charged_at = models.DateTimeField(db_index=True)
    attribution = models.ForeignKey(
        SchoolAttribution,
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="purchases",
    )
    school = models.ForeignKey(
        School,
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="purchases",
    )
    gross_kopecks = models.BigIntegerField(default=0)
    net_kopecks = models.BigIntegerField(default=0)
    confirmed_commission_kopecks = models.BigIntegerField(default=0)
    original_currency = models.CharField(max_length=8, default="RUB")
    original_micros = models.BigIntegerField(null=True, blank=True)
    net_original_micros = models.BigIntegerField(null=True, blank=True)
    fx_rate_micros = models.BigIntegerField(null=True, blank=True)
    fx_date = models.CharField(max_length=10, blank=True)
    status = models.CharField(
        max_length=20, choices=Status.choices, default=Status.IGNORED
    )
    refunded = models.BooleanField(default=False)
    is_test = models.BooleanField(default=False)
    review_reason = models.CharField(max_length=120, blank=True)
    reviewed_by = models.CharField(max_length=120, blank=True)
    reviewed_at = models.DateTimeField(null=True, blank=True)
    review_note = models.CharField(max_length=250, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["channel", "environment", "external_id"],
                name="unique_school_purchase_tx",
            )
        ]
        indexes = [
            models.Index(fields=["school", "status", "charged_at"]),
            models.Index(fields=["status", "updated_at"]),
        ]


class CommissionEntry(models.Model):
    """Immutable signed commission ledger entry in RUB kopecks."""

    class Kind(models.TextChoices):
        PURCHASE = "purchase", "Начисление 30%"
        REFUND = "refund", "Сторно возврата"
        ADJUSTMENT = "adjustment", "Корректировка"

    school = models.ForeignKey(
        School, on_delete=models.PROTECT, related_name="commission_entries"
    )
    purchase = models.ForeignKey(
        PurchaseOrder,
        null=True,
        blank=True,
        on_delete=models.PROTECT,
        related_name="entries",
    )
    public_code = models.CharField(max_length=24, db_index=True)
    kind = models.CharField(max_length=16, choices=Kind.choices)
    amount_kopecks = models.BigIntegerField()
    base_net_kopecks = models.BigIntegerField(default=0)
    note = models.CharField(max_length=250, blank=True)
    author = models.CharField(max_length=120, blank=True)
    event_key = models.CharField(max_length=220, null=True, blank=True, unique=True)
    occurred_at = models.DateTimeField(default=timezone.now, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        indexes = [
            models.Index(fields=["school", "occurred_at"]),
        ]


class PayoutRequest(models.Model):
    """School payout request reserved atomically against confirmed commission balance."""

    class Status(models.TextChoices):
        NEW = "new", "Новая"
        IN_PROGRESS = "in_progress", "В работе"
        ON_CHECK = "on_check", "На проверке"
        PAID = "paid", "Выплачена"
        REJECTED = "rejected", "Отклонена"
        CANCELED = "canceled", "Отменена"

    public_code = models.CharField(max_length=24, unique=True)
    school = models.ForeignKey(
        School, on_delete=models.PROTECT, related_name="payout_requests"
    )
    payout_account = models.ForeignKey(
        PayoutAccount, on_delete=models.PROTECT, related_name="payout_requests"
    )
    requested_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.PROTECT,
        related_name="payout_requests",
    )
    amount_kopecks = models.BigIntegerField()
    status = models.CharField(
        max_length=16, choices=Status.choices, default=Status.NEW, db_index=True
    )
    idempotency_key = models.CharField(max_length=64, default=new_idempotency_key)
    due_at = models.DateTimeField()
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)
    canceled_at = models.DateTimeField(null=True, blank=True)
    operator_name = models.CharField(max_length=120, blank=True)
    operator_note = models.CharField(max_length=250, blank=True)
    bank_reference = models.CharField(max_length=120, blank=True)
    paid_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=["school", "idempotency_key"],
                name="unique_school_payout_idempotency",
            )
        ]
        indexes = [
            models.Index(fields=["school", "status", "created_at"]),
        ]


class PayoutNotice(models.Model):
    """Outbox queue for delivering payout alerts to Telegram without blocking."""

    payout = models.OneToOneField(
        PayoutRequest, on_delete=models.CASCADE, related_name="notice"
    )
    created_at = models.DateTimeField(auto_now_add=True)
    sent_at = models.DateTimeField(null=True, blank=True)
    attempts = models.PositiveIntegerField(default=0)
    last_error = models.CharField(max_length=250, blank=True)
