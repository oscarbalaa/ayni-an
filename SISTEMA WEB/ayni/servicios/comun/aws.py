"""Acceso a AWS desde Google Cloud, sin claves guardadas."""

import os
import urllib.request


def identidad_google() -> str:
    """Token de la cuenta de servicio de Cloud Run; AWS lo cambia por credenciales de una hora."""
    url = "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/identity?audience=ayni-aws"
    with urllib.request.urlopen(urllib.request.Request(url, headers={"Metadata-Flavor": "Google"}), timeout=5) as r:
        return r.read().decode()


def sesion():
    """Con AWS_ROL_GOOGLE el servicio corre en Google Cloud y entra a AWS sin claves guardadas."""
    import boto3
    from botocore.credentials import AssumeRoleWithWebIdentityCredentialFetcher, DeferredRefreshableCredentials
    from botocore.session import get_session

    rol, base = os.environ.get("AWS_ROL_GOOGLE"), get_session()
    if rol:
        pedir = AssumeRoleWithWebIdentityCredentialFetcher(base.create_client, lambda: identidad_google(), rol)
        base._credentials = DeferredRefreshableCredentials(pedir.fetch_credentials, "assume-role-with-web-identity")
    return boto3.Session(botocore_session=base)
