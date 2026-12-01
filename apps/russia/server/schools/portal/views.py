import secrets
import uuid
from datetime import timedelta
from hashlib import sha256
from smtplib import SMTPException
from urllib.parse import urlencode

import qrcode
from allauth.account.models import EmailAddress
from allauth.core.ratelimit import consume_or_429
from allauth.socialaccount.models import SocialAccount
from django.conf import settings
from django.contrib import messages
from django.contrib.auth import logout
from django.contrib.auth.decorators import login_required
from django.core import signing
from django.core.exceptions import PermissionDenied
from django.core.mail import send_mail
from django.db import transaction
from django.db.models import Count, Q
from django.http import FileResponse, Http404, HttpResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.urls import reverse
from django.utils import timezone
from django.utils.http import url_has_allowed_host_and_scheme
from django.views.decorators.http import require_GET, require_http_methods, require_POST
from qrcode.image.svg import SvgPathImage

from .access import (
    active_roles,
    groups_for,
    has_fresh_reauth,
    has_totp,
    school_view,
    stamp_reauth,
)
from .finance import (
    CHANNEL_LABELS,
    COMMISSION_PCT,
    MIN_PAYOUT_KOPECKS,
    PAYOUT_SLA_BUSINESS_DAYS,
    FinanceError,
    cancel_payout_request,
    create_payout_request,
    format_rub_kopecks,
    product_label,
    save_payout_account,
    school_balances,
)
from .forms import (
    TERMS_VERSION,
    GroupForm,
    InviteForm,
    PayoutAccountForm,
    ReauthPasswordForm,
    RenameSchoolForm,
    SchoolForm,
    TermsForm,
    WithdrawForm,
)
from .membership import SIGNER_SALT, group_by_invite
from .models import (
    new_group_code,
    new_idempotency_key,
    CommissionEntry,
    Employee,
    Event,
    Group,
    Learner,
    PayoutAccount,
    PayoutRequest,
    PurchaseOrder,
    School,
    StaffInvite,
)
from .notices import notify
from .pdd_login import PROVIDERS as PDD_PROVIDERS


def page(request, template, **context):
    employee = getattr(request, "employee", None)
    return render(
        request,
        "portal/" + template + ".html",
        {
            "employee": employee,
            "roles": active_roles(request.user) if employee else [],
            **context,
        },
    )


def form_page(request, form, title, action, section="", back="home", **extra):
    return page(
        request,
        "form",
        title=title,
        form=form,
        action=action,
        section=section,
        back=back,
        **extra,
    )


def log(employee, action, subject=""):
    Event.objects.create(
        school=employee.school, actor=employee.user, action=action, subject=str(subject)
    )


def ordered_groups(employee):
    return (
        groups_for(employee)
        .annotate(size=Count("learners", filter=Q(learners__ended_at__isnull=True)))
        .order_by("-created_at", "name")
    )


def group_link(request, group):
    if group.invite_nonce:
        token = signing.Signer(salt=SIGNER_SALT).sign(str(group.invite_nonce))
        return request.build_absolute_uri(reverse("join", args=[token]))
    return ""


@school_view
@require_GET
def home(request):
    if request.session.get("pending_staff"):
        return redirect("accept")
    staff = request.employee
    if not staff.manager:
        return redirect("groups")
    qs = ordered_groups(staff)
    return page(
        request,
        "home",
        title="Обзор",
        section="home",
        groups=qs[:4],
        group_count=qs.count(),
        learner_count=Learner.objects.filter(
            group__in=qs, ended_at__isnull=True
        ).count(),
        instructor_count=staff.school.staff.filter(
            active=True, role=Employee.Role.INSTRUCTOR
        ).count(),
    )


@login_required
@require_http_methods(["GET", "POST"])
def start(request):
    if request.session.get("pending_staff"):
        return redirect("accept")
    if active_roles(request.user).exists():
        return redirect("home")
    form = SchoolForm(
        request.POST if request.method == "POST" else None,
        initial={"name": request.user.get_full_name()[:100]},
    )
    if request.method == "POST" and form.is_valid():
        with transaction.atomic():
            if not active_roles(request.user).exists():
                school = School.objects.create(name=form.cleaned_data["school"])
                employee = Employee.objects.create(
                    school=school,
                    user=request.user,
                    name=form.cleaned_data["name"],
                    role=Employee.Role.MANAGER,
                    terms_version=TERMS_VERSION,
                )
                request.session["school_id"] = school.pk
                log(employee, "school_created")
        return redirect("home")
    return page(request, "start", form=form, title="Ваша автошкола")


@login_required
@require_POST
def switch(request):
    school_id = request.POST.get("school", "")
    if not school_id.isdecimal() or len(school_id) > 18:
        raise Http404
    role = get_object_or_404(active_roles(request.user), school_id=int(school_id))
    request.session["school_id"] = role.school_id
    return redirect("home")


@school_view
@require_GET
def group_list(request):
    employee = request.employee
    return page(
        request,
        "groups",
        title="Группы" if employee.manager else "Мои группы",
        section="groups",
        groups=ordered_groups(employee),
    )


@school_view
@require_http_methods(["GET", "POST"])
def group_edit(request, pk=None):
    employee = request.employee
    group = get_object_or_404(groups_for(employee), pk=pk) if pk else None
    if group and not employee.manager:
        raise PermissionDenied
    initial = {
        "instructor": group.instructor_id if group else employee.pk,
        "name": group.name if group else "",
    }
    form = GroupForm(
        request.POST if request.method == "POST" else None,
        initial=initial,
        employee=employee,
    )
    if request.method == "POST" and form.is_valid():
        instructor = form.cleaned_data.get("instructor", employee)
        if group:
            group.name, group.instructor = form.cleaned_data["name"], instructor
            group.save(update_fields=["name", "instructor"])
        else:
            group = Group.objects.create(
                instructor=instructor, name=form.cleaned_data["name"]
            )
        log(employee, "group_updated" if pk else "group_created", group.pk)
        return redirect("group", pk=group.pk)
    return form_page(
        request,
        form,
        "Изменить группу" if pk else "Новая группа",
        "Сохранить" if pk else "Создать группу",
        "groups",
        "groups",
    )


@school_view
@require_GET
def group_detail(request, pk):
    group = get_object_or_404(groups_for(request.employee), pk=pk)
    return page(
        request,
        "group",
        title=group.name,
        section="groups",
        group=group,
        link=group_link(request, group),
        learners=group.learners.filter(ended_at__isnull=True).order_by("name"),
    )


@school_view
@require_POST
def group_invite_toggle(request, pk):
    group = get_object_or_404(groups_for(request.employee), pk=pk)
    enable = request.POST.get("action") == "enable"
    if enable and group.invite_nonce is None:
        group.invite_nonce = uuid.uuid4()
        group.invite_code = new_group_code()
    elif not enable:
        group.invite_nonce = None
        group.invite_code = None
    group.save(update_fields=["invite_nonce", "invite_code"])
    log(
        request.employee,
        "group_link_enabled" if enable else "group_link_revoked",
        group.pk,
    )
    return redirect("group", pk=pk)


@school_view(manager=True)
@require_POST
def archive(request, pk):
    group = get_object_or_404(groups_for(request.employee), pk=pk)
    group.archived = True
    group.invite_nonce = None
    group.invite_code = None
    group.save(update_fields=["archived", "invite_nonce", "invite_code"])
    log(request.employee, "group_archived", group.pk)
    return redirect("groups")


@school_view
@require_GET
def qr(request, pk):
    group = get_object_or_404(
        groups_for(request.employee), pk=pk, invite_nonce__isnull=False
    )
    code = qrcode.make(group_link(request, group), image_factory=SvgPathImage)
    return HttpResponse(code.to_string(), content_type="image/svg+xml")


@require_GET
def join(request, token):
    group = group_by_invite(token)
    if group is None:
        return render(request, "portal/expired.html", {"group_invitation": True}, status=410)
    return page(request, "join", title=group.name, group=group, token=token)


@school_view
@require_GET
def learners(request):
    rows = (
        Learner.objects.filter(
            group__in=groups_for(request.employee), ended_at__isnull=True
        )
        .select_related("group")
        .order_by("name")
    )
    return page(request, "learners", title="Ученики", section="learners", learners=rows)


@school_view
@require_GET
def invitations(request):
    return page(
        request,
        "invitations",
        title="Приглашения",
        section="invitations",
        groups=ordered_groups(request.employee),
    )


@school_view(manager=True)
@require_GET
def team(request):
    school = request.employee.school
    return page(
        request,
        "team",
        title="Инструкторы",
        section="team",
        instructors=school.staff.filter(
            role=Employee.Role.INSTRUCTOR, active=True
        ).order_by("name"),
        invites=school.invites.filter(expires_at__gt=timezone.now()).order_by("email"),
    )


def digest(token):
    return sha256(token.encode()).hexdigest()


def mail(subject, body, recipient):
    send_mail(subject, body, settings.DEFAULT_FROM_EMAIL, [recipient])


@school_view(manager=True)
@require_http_methods(["GET", "POST"])
def invite(request):
    staff = request.employee
    form = InviteForm(request.POST if request.method == "POST" else None)
    if request.method == "POST" and form.is_valid():
        limited = consume_or_429(request, action="staff_invite", user=request.user)
        if limited:
            return limited
        email = form.cleaned_data["email"].lower()
        if staff.school.staff.filter(active=True, user__email__iexact=email).exists():
            form.add_error("email", "Этот сотрудник уже в школе.")
        else:
            token = secrets.token_urlsafe(32)
            try:
                with transaction.atomic():
                    StaffInvite.objects.update_or_create(
                        school=staff.school,
                        email=email,
                        defaults={
                            "sender": staff,
                            "digest": digest(token),
                            "expires_at": timezone.now() + timedelta(days=3),
                        },
                    )
                    url = request.build_absolute_uri(
                        reverse("staff_link", args=[token])
                    )
                    mail(
                        "Приглашение в автошколу",
                        f"{staff.name} приглашает вас в «{staff.school.name}» как инструктора.\n\n{url}\n\nСсылка действует три дня.",
                        email,
                    )
            except (SMTPException, OSError):
                form.add_error(None, "Не удалось отправить письмо. Попробуйте ещё раз.")
                return form_page(
                    request,
                    form,
                    "Пригласить инструктора",
                    "Отправить приглашение",
                    "team",
                    "team",
                )
            log(staff, "staff_invited")
            messages.success(request, "Приглашение отправлено")
            return redirect("team")
    return form_page(
        request, form, "Пригласить инструктора", "Отправить приглашение", "team", "team"
    )


@school_view(manager=True)
@require_POST
def cancel_invite(request, pk):
    invite = get_object_or_404(request.employee.school.invites, pk=pk)
    invite.delete()
    log(request.employee, "staff_invite_revoked", pk)
    return redirect("team")


@school_view(manager=True)
@require_POST
def disable_staff(request, pk):
    employee = request.employee
    person = get_object_or_404(
        employee.school.staff, pk=pk, role=Employee.Role.INSTRUCTOR, active=True
    )
    person.active = False
    person.save(update_fields=["active"])
    person.groups.update(instructor=employee)
    log(employee, "staff_disabled", person.pk)
    notify(
        employee.user.email,
        "Доступ инструктора отключён",
        f"Доступ {person.name} к кабинету «{employee.school.name}» закрыт.",
    )
    notify(
        person.user.email,
        "Доступ к кабинету закрыт",
        f"Ваш доступ к кабинету «{employee.school.name}» закрыт.",
    )
    return redirect("team")


def valid_staff_invite(key):
    return (
        StaffInvite.objects.select_related("school", "sender")
        .filter(
            digest=key,
            expires_at__gt=timezone.now(),
            school__active=True,
            sender__active=True,
            sender__role=Employee.Role.MANAGER,
        )
        .first()
    )


@require_GET
def staff_link(request, token):
    key = digest(token)
    if not valid_staff_invite(key):
        return render(request, "portal/expired.html", status=410)
    request.session["pending_staff"] = key
    return redirect("accept")


@require_http_methods(["GET", "POST"])
@transaction.atomic
def accept(request):
    entry = valid_staff_invite(request.session.get("pending_staff", ""))
    if not entry:
        request.session.pop("pending_staff", None)
        return render(request, "portal/expired.html", status=410)
    if not request.user.is_authenticated:
        return page(request, "invite_login", title="Приглашение", entry=entry)
    if not EmailAddress.objects.filter(
        user=request.user, email__iexact=entry.email, verified=True
    ).exists():
        return render(request, "portal/wrong_email.html", status=403)
    form = TermsForm(request.POST if request.method == "POST" else None)
    if request.method == "POST" and form.is_valid():
        with transaction.atomic():
            if not StaffInvite.objects.filter(
                pk=entry.pk, digest=entry.digest, expires_at__gt=timezone.now()
            ).delete()[0]:
                return render(request, "portal/expired.html", status=410)
            member, created = Employee.objects.get_or_create(
                school=entry.school,
                user=request.user,
                defaults={
                    "name": form.cleaned_data["name"],
                    "role": Employee.Role.INSTRUCTOR,
                    "terms_version": TERMS_VERSION,
                },
            )
            if not created and not member.active:
                member.name, member.active, member.terms_version = (
                    form.cleaned_data["name"],
                    True,
                    TERMS_VERSION,
                )
                member.save(update_fields=["name", "active", "terms_version"])
            log(member, "staff_joined", member.pk)
            notify(
                entry.sender.user.email,
                "Инструктор принял приглашение",
                f"{member.name} присоединился к «{entry.school.name}».",
            )
            request.session["school_id"] = entry.school_id
            request.session.pop("pending_staff", None)
        return redirect("home")
    return form_page(
        request,
        form,
        f"Вступить в «{entry.school.name}»",
        "Принять приглашение",
        terms=True,
    )


@require_POST
def leave_invitation(request):
    key = request.session.pop("pending_staff", None)
    if request.POST.get("change_account") and key and valid_staff_invite(key):
        logout(request)
        request.session["pending_staff"] = key
        return redirect("accept")
    return redirect("home")


REVIEW_REASON_LABELS = {
    "fx_unavailable": "Ожидает курса ЦБ РФ",
    "missing_amount": "Уточнение суммы у провайдера",
    "mismatch": "Несовпадение суммы платежа",
    "requires_refund": "Требует проверки возврата",
    "manual_check": "Ручная сверка",
}


def _safe_finance_next(request, candidate=None):
    target = candidate if candidate is not None else (request.POST.get("next") or request.GET.get("next") or "")
    if target and url_has_allowed_host_and_scheme(
        target, allowed_hosts={request.get_host()}, require_https=request.is_secure()
    ):
        return target
    return reverse("finance")


def _reauth_redirect(request, next_url):
    messages.warning(request, "Подтвердите вход для операции с реквизитами или выводом средств.")
    return redirect(f"{reverse('finance_reauth')}?{urlencode({'next': next_url})}")


def _render_finance_page(request, withdraw_form=None):
    school = request.employee.school
    balances = school_balances(school)
    account = PayoutAccount.objects.filter(school=school, active=True).first()
    if withdraw_form is None:
        withdraw_form = WithdrawForm(initial={"idempotency_key": new_idempotency_key()})

    payout_rows = [
        {
            "id": p.pk,
            "public_code": p.public_code,
            "created_at": p.created_at,
            "due_at": p.due_at,
            "amount_kopecks": p.amount_kopecks,
            "amount_fmt": format_rub_kopecks(p.amount_kopecks),
            "status": p.status,
            "status_label": p.get_status_display(),
            "can_cancel": p.status == PayoutRequest.Status.NEW,
            "account_masked": p.payout_account.masked_summary,
            "bank_reference": p.bank_reference,
            "paid_at": p.paid_at,
            "operator_note": p.operator_note,
        }
        for p in PayoutRequest.objects.select_related("payout_account")
        .filter(school=school)
        .order_by("-created_at", "-pk")[:30]
    ]

    pending_rows = []
    for o in (
        PurchaseOrder.objects.filter(
            school=school, status=PurchaseOrder.Status.PENDING_REVIEW
        )
        .order_by("-charged_at", "-pk")[:25]
    ):
        if o.net_kopecks or o.gross_kopecks:
            amount_hint = format_rub_kopecks(o.net_kopecks or o.gross_kopecks)
        elif o.original_micros is not None:
            units = (o.net_original_micros if o.net_original_micros is not None else o.original_micros) / 1_000_000
            amount_hint = f"{units:.2f} {o.original_currency}"
        else:
            amount_hint = "Сумма уточняется"
        pending_rows.append(
            {
                "public_code": o.public_code,
                "charged_at": o.charged_at,
                "channel_label": CHANNEL_LABELS.get(o.channel, o.channel),
                "product_label": product_label(o.product_id),
                "amount_hint": amount_hint,
                "reason_label": REVIEW_REASON_LABELS.get(
                    o.review_reason, "На проверке оператора"
                ),
            }
        )

    entry_rows = [
        {
            "public_code": e.public_code,
            "occurred_at": e.occurred_at,
            "kind": e.kind,
            "kind_label": e.get_kind_display(),
            "note": e.note,
            "base_net_fmt": format_rub_kopecks(e.base_net_kopecks)
            if e.base_net_kopecks
            else "",
            "amount_kopecks": e.amount_kopecks,
            "amount_fmt": format_rub_kopecks(e.amount_kopecks, signed=True),
        }
        for e in CommissionEntry.objects.filter(school=school).order_by(
            "-occurred_at", "-pk"
        )[:80]
    ]

    can_withdraw = (
        school.active
        and account is not None
        and balances["available_kopecks"] >= MIN_PAYOUT_KOPECKS
    )
    return page(
        request,
        "finance",
        title="Финансы",
        section="finance",
        balances=balances,
        available_fmt=format_rub_kopecks(balances["available_kopecks"]),
        withdrawable_fmt=format_rub_kopecks(balances["withdrawable_kopecks"]),
        reserved_fmt=format_rub_kopecks(balances["reserved_kopecks"]),
        paid_fmt=format_rub_kopecks(balances["paid_kopecks"]),
        confirmed_net_fmt=format_rub_kopecks(balances["confirmed_net_kopecks"]),
        pending_review_fmt=format_rub_kopecks(balances["pending_review_kopecks"]),
        min_payout_kopecks=MIN_PAYOUT_KOPECKS,
        min_payout_fmt=format_rub_kopecks(MIN_PAYOUT_KOPECKS),
        commission_pct=COMMISSION_PCT,
        sla_days=PAYOUT_SLA_BUSINESS_DAYS,
        account=account,
        withdraw_form=withdraw_form,
        can_withdraw=can_withdraw,
        has_negative_balance=balances["available_kopecks"] < 0,
        needs_reauth=not has_fresh_reauth(request),
        payouts=payout_rows,
        pending_purchases=pending_rows,
        entries=entry_rows,
    )


@school_view(manager=True)
@require_GET
def finance(request):
    return _render_finance_page(request)


@school_view(manager=True)
@require_http_methods(["GET", "POST"])
def finance_reauth(request):
    next_url = _safe_finance_next(request)
    has_password = request.user.has_usable_password()
    require_totp = has_totp(request.user)
    has_pdd = SocialAccount.objects.filter(
        user=request.user, provider__in=PDD_PROVIDERS
    ).exists()
    form = (
        ReauthPasswordForm(
            request.POST if request.method == "POST" else None,
            user=request.user,
            require_totp=require_totp,
        )
        if has_password
        else None
    )
    if request.method == "POST" and form is not None:
        if form.is_valid():
            stamp_reauth(request)
            messages.success(request, "Подтверждение пройдено")
            return redirect(next_url)
    return page(
        request,
        "finance_reauth",
        title="Подтверждение доступа",
        section="finance",
        next_url=next_url,
        form=form,
        has_password=has_password,
        require_totp=require_totp,
        has_pdd=has_pdd,
    )


@school_view(manager=True)
@require_http_methods(["GET", "POST"])
def finance_account(request):
    if not has_fresh_reauth(request):
        return _reauth_redirect(request, reverse("finance_account"))
    school = request.employee.school
    current = PayoutAccount.objects.filter(school=school, active=True).first()
    initial = (
        {
            "entity_type": current.entity_type,
            "legal_name": current.legal_name,
            "inn": current.inn,
            "kpp": current.kpp,
            "bank_name": current.bank_name,
            "bik": current.bik,
            "corr_account": current.corr_account,
            "settlement_account": current.settlement_account,
        }
        if current
        else None
    )
    form = PayoutAccountForm(
        request.POST if request.method == "POST" else None,
        initial=initial,
    )
    if request.method == "POST" and form.is_valid():
        account = save_payout_account(school, request.user, form.cleaned_data)
        messages.success(
            request, f"Реквизиты сохранены (версия {account.version})"
        )
        return redirect("finance")
    return page(
        request,
        "finance_account",
        title="Реквизиты автошколы",
        section="finance",
        form=form,
        current_account=current,
    )


@school_view(manager=True)
@require_POST
def finance_withdraw(request):
    if not has_fresh_reauth(request):
        return _reauth_redirect(request, reverse("finance"))
    form = WithdrawForm(request.POST)
    if not form.is_valid():
        return _render_finance_page(request, withdraw_form=form)
    try:
        payout, created = create_payout_request(
            request.employee.school,
            request.user,
            form.cleaned_data["amount"],
            form.cleaned_data["idempotency_key"],
        )
    except FinanceError as exc:
        form.add_error("amount", exc.message)
        return _render_finance_page(request, withdraw_form=form)
    messages.success(
        request,
        f"Заявка {payout.public_code} на {format_rub_kopecks(payout.amount_kopecks)} создана.",
    )
    response = redirect("finance")
    if created:
        response["X-School-Payout-Ping"] = "1"
    return response


@school_view(manager=True)
@require_POST
def finance_cancel_payout(request, payout_id):
    try:
        payout = cancel_payout_request(
            request.employee.school, request.user, payout_id
        )
    except FinanceError as exc:
        messages.error(request, exc.message)
        return redirect("finance")
    messages.success(request, f"Заявка {payout.public_code} отменена.")
    return redirect("finance")


@school_view
@require_http_methods(["GET", "POST"])
def preferences(request):
    employee = request.employee
    form = RenameSchoolForm(
        request.POST if request.method == "POST" else None,
        initial={"school": employee.school.name},
    )
    if request.method == "POST":
        if not employee.manager:
            raise PermissionDenied
        if form.is_valid():
            employee.school.name = form.cleaned_data["school"]
            employee.school.save(update_fields=["name"])
            log(employee, "school_renamed")
            messages.success(request, "Название сохранено")
            return redirect("settings")
    return page(request, "settings", title="Настройки", section="settings", form=form)


@require_GET
def car(request):
    return FileResponse(
        (settings.PRODUCT / "assets/images/onboarding_car.png").open("rb"),
        content_type="image/png",
    )
