from datetime import datetime, timezone

from fastapi import Depends, HTTPException

from auth import TOKEN_TTL_SECONDS, create_access_token, get_current_token, get_current_user_id
from db import proc_one, with_db
from schemas import LoginRequest, RegisterRequest


def register(payload: RegisterRequest):
    row = with_db(lambda c: proc_one(
        c, "CALL Register(%s, %s, %s, %s);",
        (payload.nama, payload.email, payload.password, payload.role)
    ))
    return {"status": "success", "data": row}


def login(payload: LoginRequest):
    row = with_db(lambda c: proc_one(
        c, "CALL Login(%s, %s);", (payload.email, payload.password)
    ))
    token = create_access_token(row["User_ID"])
    return {
        "status": "success",
        "message": "Login berhasil",
        "access_token": token,
        "token_type": "Bearer",
        "expires_in": TOKEN_TTL_SECONDS,
        "user": row,
    }


def profil_user(user_id: int = Depends(get_current_user_id)):
    row = with_db(lambda c: proc_one(
        c, "CALL Get_User_Profil_By_ID(%s);", (user_id,)
    ))
    if not row:
        raise HTTPException(status_code=404, detail="Pengguna tidak ditemukan")
    return {"status": "success", "data": row}


def logout(claims: dict = Depends(get_current_token)):
    """Cabut token yang sedang dipakai: JTI dicatat ke tabel revoked_token lewat CALL Logout."""
    user_id = int(str(claims["sub"]))
    jti = str(claims["jti"])
    expired_at = datetime.fromtimestamp(int(claims["exp"]), tz=timezone.utc).strftime(
        "%Y-%m-%d %H:%M:%S"
    )
    row = with_db(lambda c: proc_one(
        c, "CALL Logout(%s, %s, %s);", (jti, user_id, expired_at)
    ))
    return {
        "status": "success",
        "message": row.get("Pesan") if row else "Logout berhasil",
        "data": {
            "user_id": row.get("User_ID") if row else user_id,
            "nama": row.get("Nama") if row else None,
            "token_dicabut": True,
        },
    }
