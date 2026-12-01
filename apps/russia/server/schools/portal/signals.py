import time

from allauth.mfa.models import Authenticator
from allauth.mfa.signals import authenticator_added
from django.contrib.auth.signals import user_logged_in
from django.dispatch import receiver


@receiver(authenticator_added)
def record_enrollment(sender, request, user, authenticator, **kwargs):
    if authenticator.type == Authenticator.Type.TOTP:
        request.session["totp_enrolled_user"] = user.pk
        request.session["school_reauth_at"] = time.time()


@receiver(user_logged_in)
def stamp_login_freshness(sender, request, user, **kwargs):
    if request is not None:
        request.session["school_reauth_at"] = time.time()
