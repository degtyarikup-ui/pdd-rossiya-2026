import re

from allauth.mfa.models import Authenticator
from django import forms
from django.core.exceptions import ValidationError

from .finance import MIN_PAYOUT_KOPECKS, format_rub_kopecks, parse_rub_to_kopecks
from .models import Employee, PayoutAccount

TERMS_VERSION = "pilot-2026-11-24"
DIGITS_ONLY = re.compile(r"\s+")


class TermsForm(forms.Form):
    name = forms.CharField(
        label="Ваше имя",
        max_length=100,
        widget=forms.TextInput(attrs={"autocomplete": "name"}),
    )
    terms = forms.BooleanField(label="Принимаю условия тестового кабинета")


class SchoolForm(TermsForm):
    school = forms.CharField(
        label="Название автошколы",
        max_length=100,
        widget=forms.TextInput(
            attrs={"autocomplete": "organization", "placeholder": "Например, Зелёный свет"}
        ),
    )
    field_order = ["school", "name", "terms"]


class GroupForm(forms.Form):
    name = forms.CharField(
        label="Название группы",
        max_length=90,
        widget=forms.TextInput(attrs={"placeholder": "Например, Вечерняя Б-12"}),
    )
    instructor = forms.ModelChoiceField(
        label="Преподаватель", queryset=Employee.objects.none(), empty_label=None
    )

    def __init__(self, *args, employee, **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["instructor"].queryset = employee.school.staff.filter(
            active=True
        ).order_by("name")
        if not employee.manager:
            del self.fields["instructor"]


class InviteForm(forms.Form):
    email = forms.EmailField(
        label="Почта инструктора",
        max_length=254,
        widget=forms.EmailInput(attrs={"autocomplete": "email"}),
    )


class RenameSchoolForm(forms.Form):
    school = forms.CharField(label="Название школы", max_length=100)


def _clean_digits(value, expected_lengths, label):
    cleaned = DIGITS_ONLY.sub("", value or "")
    if not cleaned.isdigit() or len(cleaned) not in expected_lengths:
        lengths = " или ".join(str(x) for x in expected_lengths)
        raise ValidationError(f"{label}: укажите {lengths} цифр.")
    return cleaned


class PayoutAccountForm(forms.Form):
    entity_type = forms.ChoiceField(
        label="Форма организации",
        choices=PayoutAccount.EntityType.choices,
    )
    legal_name = forms.CharField(
        label="Юридическое название или ФИО",
        max_length=160,
        widget=forms.TextInput(attrs={"placeholder": "ООО «Автошкола Старт»"}),
    )
    inn = forms.CharField(
        label="ИНН",
        max_length=16,
        widget=forms.TextInput(
            attrs={"inputmode": "numeric", "placeholder": "7701234567"}
        ),
    )
    kpp = forms.CharField(
        label="КПП (для ООО)",
        max_length=12,
        required=False,
        widget=forms.TextInput(
            attrs={"inputmode": "numeric", "placeholder": "770101001"}
        ),
    )
    bank_name = forms.CharField(
        label="Название банка",
        max_length=140,
        widget=forms.TextInput(attrs={"placeholder": "ПАО Сбербанк"}),
    )
    bik = forms.CharField(
        label="БИК",
        max_length=12,
        widget=forms.TextInput(
            attrs={"inputmode": "numeric", "placeholder": "044525225"}
        ),
    )
    corr_account = forms.CharField(
        label="Корреспондентский счёт",
        max_length=24,
        required=False,
        widget=forms.TextInput(
            attrs={
                "inputmode": "numeric",
                "placeholder": "30101810400000000225",
            }
        ),
    )
    settlement_account = forms.CharField(
        label="Расчётный счёт",
        max_length=24,
        widget=forms.TextInput(
            attrs={
                "inputmode": "numeric",
                "placeholder": "40702810900000000001",
            }
        ),
    )

    def clean(self):
        cleaned = super().clean()
        entity = cleaned.get("entity_type")
        inn_raw = cleaned.get("inn")
        if inn_raw is not None:
            expected_inn = (10,) if entity == PayoutAccount.EntityType.OOO else (12,)
            try:
                cleaned["inn"] = _clean_digits(inn_raw, expected_inn, "ИНН")
            except ValidationError as exc:
                self.add_error("inn", exc)
        kpp_raw = DIGITS_ONLY.sub("", cleaned.get("kpp") or "")
        if entity == PayoutAccount.EntityType.OOO:
            if not kpp_raw:
                self.add_error("kpp", "Для ООО необходимо указать КПП (9 цифр).")
            else:
                try:
                    cleaned["kpp"] = _clean_digits(kpp_raw, (9,), "КПП")
                except ValidationError as exc:
                    self.add_error("kpp", exc)
        else:
            if kpp_raw:
                try:
                    cleaned["kpp"] = _clean_digits(kpp_raw, (9,), "КПП")
                except ValidationError as exc:
                    self.add_error("kpp", exc)
            else:
                cleaned["kpp"] = ""
        if cleaned.get("bik") is not None:
            try:
                cleaned["bik"] = _clean_digits(cleaned["bik"], (9,), "БИК")
            except ValidationError as exc:
                self.add_error("bik", exc)
        corr_raw = DIGITS_ONLY.sub("", cleaned.get("corr_account") or "")
        if corr_raw:
            try:
                cleaned["corr_account"] = _clean_digits(
                    corr_raw, (20,), "Корреспондентский счёт"
                )
            except ValidationError as exc:
                self.add_error("corr_account", exc)
        else:
            cleaned["corr_account"] = ""
        if cleaned.get("settlement_account") is not None:
            try:
                cleaned["settlement_account"] = _clean_digits(
                    cleaned["settlement_account"], (20,), "Расчётный счёт"
                )
            except ValidationError as exc:
                self.add_error("settlement_account", exc)
        return cleaned


class WithdrawForm(forms.Form):
    amount = forms.CharField(
        label="Сумма вывода, ₽",
        max_length=20,
        widget=forms.TextInput(
            attrs={"inputmode": "decimal", "placeholder": "1000"}
        ),
    )
    idempotency_key = forms.CharField(
        max_length=64,
        widget=forms.HiddenInput(),
    )

    def clean_amount(self):
        raw = self.cleaned_data.get("amount")
        try:
            kopecks = parse_rub_to_kopecks(raw)
        except ValueError as exc:
            raise ValidationError("Укажите сумму в рублях, например 1000 или 1500,50.") from exc
        if kopecks < MIN_PAYOUT_KOPECKS:
            raise ValidationError(
                f"Минимальная сумма вывода — {format_rub_kopecks(MIN_PAYOUT_KOPECKS)}."
            )
        return kopecks


class ReauthPasswordForm(forms.Form):
    password = forms.CharField(
        label="Текущий пароль",
        widget=forms.PasswordInput(attrs={"autocomplete": "current-password"}),
    )
    otp_code = forms.CharField(
        label="Код из приложения (2FA)",
        max_length=12,
        required=False,
        widget=forms.TextInput(
            attrs={"inputmode": "numeric", "autocomplete": "one-time-code"}
        ),
    )

    def __init__(self, *args, user, require_totp=False, **kwargs):
        super().__init__(*args, **kwargs)
        self.user = user
        self.require_totp = require_totp
        if not require_totp:
            del self.fields["otp_code"]

    def clean(self):
        cleaned = super().clean()
        password = cleaned.get("password") or ""
        if not self.user.check_password(password):
            self.add_error("password", "Неверный пароль.")
            return cleaned
        if self.require_totp:
            code = (cleaned.get("otp_code") or "").strip()
            auth = Authenticator.objects.filter(
                user=self.user, type=Authenticator.Type.TOTP
            ).first()
            if not auth or not auth.wrap().validate_code(code):
                self.add_error("otp_code", "Неверный код подтверждения.")
        return cleaned
