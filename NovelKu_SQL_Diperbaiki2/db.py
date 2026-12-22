import os
from typing import Optional

import pymysql
from dotenv import load_dotenv
from fastapi import HTTPException, status

# Muat variabel environment dari file .env
load_dotenv()

# Konfigurasi database MySQL (kredensial WAJIB dari .env, bukan root default)
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "127.0.0.1"),
    "port": int(os.getenv("DB_PORT", "3306")),
    "user": os.getenv("DB_USER"),
    "password": os.getenv("DB_PASSWORD"),
    "database": os.getenv("DB_NAME", "novelku"),
    "cursorclass": pymysql.cursors.DictCursor,
    "autocommit": False,
}


def get_db_connection():
    if not DB_CONFIG["user"] or DB_CONFIG["password"] is None:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="DB_USER dan DB_PASSWORD wajib diset di file .env",
        )
    try:
        return pymysql.connect(**DB_CONFIG)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Gagal koneksi ke database: {str(e)}",
        )


def proc_one(cursor, sql: str, params=None):
    if params is None:
        cursor.execute(sql)
    else:
        cursor.execute(sql, params)
    return cursor.fetchone()


def proc_all(cursor, sql: str, params=None):
    if params is None:
        cursor.execute(sql)
    else:
        cursor.execute(sql, params)
    return cursor.fetchall()


def with_db(fn):
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            result = fn(cursor)
            conn.commit()
            return result
    except pymysql.MySQLError as err:
        conn.rollback()
        err_msg = err.args[1] if len(err.args) > 1 else str(err)
        # SIGNAL otorisasi dari procedure -> 403 Forbidden; kesalahan data lain -> 400
        if (err_msg.startswith("Aktor harus berperan")
                or err_msg.startswith("Hanya Admin")
                or "bukan milik Anda" in err_msg):
            code = status.HTTP_403_FORBIDDEN
        else:
            code = status.HTTP_400_BAD_REQUEST
        raise HTTPException(status_code=code, detail=err_msg)
    finally:
        conn.close()


def resolve_user_id(cursor, email: str):
    row = proc_one(cursor, "CALL Get_User_ID_By_Email(%s);", (email,))
    return row["User_ID"] if row else None


def resolve_novel_id(cursor, novel_id: Optional[int], judul: Optional[str]):
    if novel_id:
        return novel_id
    if judul:
        row = proc_one(cursor, "CALL Get_Novel_ID_By_Judul(%s);", (judul,))
        return row["Novel_ID"] if row else None
    return None
