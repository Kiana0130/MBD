import os
import time
import uuid

import jwt
from dotenv import load_dotenv
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from db import proc_one, with_db

load_dotenv()

JWT_SECRET = os.getenv("JWT_SECRET") or ""
if len(JWT_SECRET) < 32:
    raise RuntimeError("JWT_SECRET wajib diatur di file .env dan minimal 32 byte")

ALGORITHM = "HS256"
TOKEN_TTL_SECONDS = 3600

# auto_error=False supaya respons 401 bisa ditulis sendiri (konsisten "Token Bearer diperlukan")
bearer_scheme = HTTPBearer(auto_error=False)


def create_access_token(user_id: int) -> str:
    now = int(time.time())
    claims = {
        "sub": str(user_id),
        "jti": uuid.uuid4().hex,
        "iat": now,
        "exp": now + TOKEN_TTL_SECONDS,
    }
    return jwt.encode(claims, JWT_SECRET, algorithm=ALGORITHM)


def _unauthorized(detail: str) -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail=detail,
        headers={"WWW-Authenticate": "Bearer"},
    )

def get_current_token(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
) -> dict:
    """Dependency FastAPI: decode token Bearer lalu pastikan belum di-logout.

    Pengecekan blacklist dilakukan lewat procedure `Is_Token_Revoked` (CALL),
    tanpa query langsung ke tabel dari Python.
    """
    if credentials is None:
        raise _unauthorized("Token Bearer diperlukan")
    try:
        claims = jwt.decode(credentials.credentials, JWT_SECRET, algorithms=[ALGORITHM])
    except jwt.ExpiredSignatureError:
        raise _unauthorized("Token tidak valid atau sudah kedaluwarsa")
    except jwt.InvalidTokenError:
        raise _unauthorized("Token tidak valid atau sudah kedaluwarsa")

    sub = claims.get("sub")
    try:
        user_id = int(str(sub)) if sub is not None else 0
    except (TypeError, ValueError):
        user_id = 0
    if user_id <= 0:
        raise _unauthorized("Identitas pengguna pada token tidak valid")

    jti = claims.get("jti")
    if not jti:
        raise _unauthorized("Identitas pengguna pada token tidak valid")

    revoked = with_db(lambda c: proc_one(c, "CALL Is_Token_Revoked(%s);", (str(jti),)))
    if revoked:
        raise _unauthorized("Token sudah logout, silakan login kembali")

    return claims


def get_current_user_id(claims: dict = Depends(get_current_token)) -> int:
    """Dependency FastAPI: ambil user_id dari token Bearer. 401 jika tidak ada / tidak valid."""
    return int(str(claims["sub"]))


def require_role(allowed_role: str):
    """Factory dependency RBAC: pastikan user ber-role `allowed_role`.

    - Token tidak ada / tidak valid / sudah logout -> 401 (dari get_current_user_id).
    - Role diambil TERBARU dari database lewat procedure `Get_User_Profil_By_ID`
      (bukan dari claim JWT, karena token hanya menyimpan identitas).
    - Role tidak sesuai -> 403 Forbidden.
    Return: user_id (int), supaya handler tetap bisa memakainya seperti biasa.
    """

    def checker(user_id: int = Depends(get_current_user_id)) -> int:
        row = with_db(lambda c: proc_one(
            c, "CALL Get_User_Profil_By_ID(%s);", (user_id,)
        ))
        if not row:
            raise _unauthorized("Pengguna pada token tidak ditemukan")
        if row.get("role") != allowed_role:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Akses ditolak: endpoint ini hanya untuk role {allowed_role}",
            )
        return user_id

    return checker
