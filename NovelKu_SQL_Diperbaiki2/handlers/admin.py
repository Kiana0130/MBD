from fastapi import Depends

from auth import require_role
from db import proc_all, proc_one, with_db

# Dependency RBAC: role dicek terbaru dari database lewat stored procedure
admin_only = require_role("Admin")


def daftar_novel_pending(user_id: int = Depends(admin_only)):
    rows = with_db(lambda c: proc_all(c, "CALL Daftar_Novel_Pending(%s);", (user_id,)))
    return {"status": "success", "total": len(rows), "data": rows}


def setujui_novel(novel_id: int, user_id: int = Depends(admin_only)):
    row = with_db(lambda c: proc_one(c, "CALL Setujui_Novel(%s, %s);", (user_id, novel_id)))
    return {"status": "success", "message": "Novel disetujui", "admin_id": user_id, "data": row}


def tolak_novel(novel_id: int, user_id: int = Depends(admin_only)):
    row = with_db(lambda c: proc_one(c, "CALL Tolak_Novel(%s, %s);", (user_id, novel_id)))
    return {"status": "success", "message": "Novel ditolak", "admin_id": user_id, "data": row}


def tarik_novel(novel_id: int, user_id: int = Depends(admin_only)):
    row = with_db(lambda c: proc_one(c, "CALL Tarik_Novel(%s, %s);", (user_id, novel_id)))
    return {"status": "success", "message": "Novel ditarik", "admin_id": user_id, "data": row}

def hapus_user(user_id_to_delete: int, user_id: int = Depends(admin_only)):
    row = with_db(lambda c: proc_one(c, "CALL Hapus_User(%s, %s);", (user_id, user_id_to_delete)))
    return {"status": "success", "message": "User dihapus", "admin_id": user_id, "data": row}