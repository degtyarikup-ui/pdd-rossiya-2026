import secrets

from datetime import timedelta

from allauth.account.models import EmailAddress
from django.conf import settings
from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand, CommandError
from django.db import transaction
from django.utils import timezone

from portal.finance import create_payout_request, record_school_purchase, save_payout_account
from portal.forms import TERMS_VERSION
from portal.models import Employee, Group, Learner, PayoutAccount, School, SchoolAttribution
from portal.membership import RULES_VERSION


class Command(BaseCommand):
    help = "Создать две вымышленные школы в локальном кабинете"

    @transaction.atomic
    def handle(self, *args, **options):
        if not settings.LOCAL:
            raise CommandError("Команда доступна только в локальном режиме.")
        access = settings.STATE / "demo-access.txt"
        if access.exists():
            self.stdout.write(f"Тестовые аккаунты уже созданы. Доступы: {access}")
            return
        lines = []
        for school_name, slug in [
            ("Автошкола «Старт»", "start"),
            ("Автошкола «Вектор»", "vector"),
        ]:
            school = School.objects.create(name=school_name)
            members = []
            for prefix, name, role in [
                ("director", "Анна Соколова", Employee.Role.MANAGER),
                ("instructor", "Михаил Орлов", Employee.Role.INSTRUCTOR),
                ("teacher", "Ирина Белова", Employee.Role.INSTRUCTOR),
            ]:
                address = f"{prefix}@{slug}.example.test"
                pw = secrets.token_urlsafe(18)
                user = get_user_model().objects.create_user(
                    username=address, email=address, password=pw
                )
                EmailAddress.objects.create(
                    user=user, email=address, primary=True, verified=True
                )
                member = Employee.objects.create(
                    school=school,
                    user=user,
                    name=name,
                    role=role,
                    terms_version=TERMS_VERSION,
                )
                members.append(member)
                lines.append(f"{school.name} · {role.label}\n{address}\n{pw}\n")
            for group_name, instructor, names in [
                ("Выходной день · Б-10", members[2], ["Глеб Лисов", "Лидия Мишина"]),
                ("Утренняя · Б-11", members[0], []),
                (
                    "Вечерняя · Б-12",
                    members[1],
                    ["Алиса Рябова", "Борис Лукин", "Дина Степанова"],
                ),
            ]:
                group = Group.objects.create(name=group_name, instructor=instructor)
                for idx, name in enumerate(names):
                    acct = f"demo-{slug}-{group.pk.hex[:6]}-{idx}"
                    joined_at = timezone.now() - timedelta(days=30)
                    learner = Learner.objects.create(
                        group=group,
                        name=name,
                        account_id=acct,
                        joined_at=joined_at,
                    )
                    SchoolAttribution.objects.create(
                        membership=learner,
                        school=school,
                        started_at=joined_at,
                        rules_version=RULES_VERSION,
                    )
            if slug == "start":
                first_acct = Learner.objects.filter(
                    group__instructor__school=school, account_id__isnull=False
                ).order_by("pk").first().account_id
                now = timezone.now()
                record_school_purchase(
                    {
                        "channel": "web",
                        "environment": "production",
                        "externalId": "demo-platega-1",
                        "accountId": first_acct,
                        "productId": "premium_year",
                        "chargedAt": (now - timedelta(days=5)).isoformat(),
                        "paid": True,
                        "grossKopecks": 37_000,
                        "netKopecks": 37_000,
                    }
                )
                record_school_purchase(
                    {
                        "channel": "web",
                        "environment": "production",
                        "externalId": "demo-platega-1",
                        "accountId": first_acct,
                        "productId": "premium_year",
                        "chargedAt": (now - timedelta(days=5)).isoformat(),
                        "occurredAt": (now - timedelta(days=4)).isoformat(),
                        "paid": True,
                        "partialRefund": True,
                        "grossKopecks": 37_000,
                        "netKopecks": 27_000,
                    }
                )
                record_school_purchase(
                    {
                        "channel": "appstore",
                        "environment": "production",
                        "externalId": "demo-apple-2",
                        "accountId": first_acct,
                        "productId": "premium_lifetime",
                        "chargedAt": (now - timedelta(days=2)).isoformat(),
                        "paid": True,
                        "originalCurrency": "RUB",
                        "originalMicros": 399_000_000,
                        "netOriginalMicros": 399_000_000,
                        "grossKopecks": 399_000,
                        "netKopecks": 399_000,
                    }
                )
                record_school_purchase(
                    {
                        "channel": "googleplay",
                        "environment": "production",
                        "externalId": "GPA.DEMO-FX-PENDING",
                        "accountId": first_acct,
                        "productId": "premium_monthly",
                        "chargedAt": (now - timedelta(hours=3)).isoformat(),
                        "paid": True,
                        "originalCurrency": "USD",
                        "originalMicros": 4_990_000,
                        "netOriginalMicros": 4_990_000,
                    }
                )
                save_payout_account(
                    school,
                    members[0].user,
                    {
                        "entity_type": PayoutAccount.EntityType.OOO,
                        "legal_name": "ООО «Автошкола Старт»",
                        "inn": "7701234567",
                        "kpp": "770101001",
                        "bank_name": "ПАО Сбербанк",
                        "bik": "044525225",
                        "corr_account": "30101810400000000225",
                        "settlement_account": "40702810900000001234",
                    },
                )
                create_payout_request(school, members[0].user, 100_000, "demo-payout-1")
        with access.open("x") as f:
            access.chmod(0o600)
            f.write("\n".join(lines))
        self.stdout.write(f"Школы созданы. Тестовые логины и пароли: {access}")
