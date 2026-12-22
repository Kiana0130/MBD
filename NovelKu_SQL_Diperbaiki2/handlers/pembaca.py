from typing import Optional

from fastapi import Depends, HTTPException, Query

from auth import require_role
from db import proc_all, proc_one, resolve_novel_id, with_db
from schemas import ProgressPayload, ReadingListPayload, ReviewPayload, StatusPayload

# Dependency RBAC: role dicek terbaru dari database lewat stored procedure
pembaca_only = require_role("Pembaca")


def tambah_reading_list(
    payload: Optional[ReadingListPayload] = None,
    judul_novel: Optional[str] = Query(None, description="Judul novel"),
    novel_id: Optional[int] = Query(None, description="ID novel"),
    user_id: int = Depends(pembaca_only),
):
    req_judul = payload.judul_novel if payload and payload.judul_novel else judul_novel
    req_novel_id = payload.novel_id if payload and payload.novel_id else novel_id
    if not req_judul and not req_novel_id:
        raise HTTPException(status_code=400, detail="Wajib menyertakan 'judul_novel' atau 'novel_id'")

    def run(cursor):
        final_novel_id = (cursor, req_novel_id, req_judul)
        if not final_novel_id:
            raise HTTPException(status_code=404, detail="Novel tidak ditemukan atau belum disetujui")
        result = proc_one(
            cursor, "CALL Tambah_Reading_List(%s, %s);", (user_id, final_novel_id)
        )
        return final_novel_id, result

    final_novel_id, result = with_db(run)
    return {
        "status": "success",
        "message": result.get("Pesan", "Novel ditambahkan ke reading list") if result else "Sukses",
        "data": {
            "pembaca_id": user_id,
            "novel_id": final_novel_id,
            "total_chapter": result.get("Total_Chapter") if result else None,
            "rating": float(result.get("Rata_Rata_Rating", 0)) if result else 0
        }
    }


def lihat_reading_list(user_id: int = Depends(pembaca_only)):
    rows = with_db(lambda c: proc_all(c, "CALL Lihat_Reading_List(%s);", (user_id,)))
    return {
        "status": "success",
        "pembaca_id": user_id,
        "total_bacaan": len(rows),
        "data": rows
    }



def ubah_status_bacaan(
    payload: StatusPayload,
    user_id: int = Depends(pembaca_only),
):
    def run(cursor):
        novel_id = resolve_novel_id(cursor, payload.novel_id, payload.judul_novel)
        if not novel_id:
            raise HTTPException(status_code=400, detail="Wajib menyertakan 'novel_id' atau 'judul_novel' yang valid")
        return proc_one(
            cursor, "CALL Ubah_Status_Bacaan(%s, %s, %s);",
            (user_id, novel_id, payload.status)
        )
    return {"status": "success", "data": with_db(run)}


def update_progres_bacaan(
    payload: ProgressPayload,
    user_id: int = Depends(pembaca_only),
):
    def run(cursor):
        novel_id = resolve_novel_id(cursor, payload.novel_id, payload.judul_novel)
        if not novel_id:
            raise HTTPException(status_code=400, detail="Wajib menyertakan 'novel_id' atau 'judul_novel' yang valid")
        return proc_one(
            cursor, "CALL Update_Progres_Bacaan(%s, %s, %s);",
            (user_id, novel_id, payload.nomor_chapter)
        )
    return {"status": "success", "data": with_db(run)}


def hapus_reading_list(
    novel_id: Optional[int] = Query(None, description="ID novel"),
    judul_novel: Optional[str] = Query(None, description="Judul novel"),
    user_id: int = Depends(pembaca_only),
):
    if not novel_id and not judul_novel:
        raise HTTPException(status_code=400, detail="Wajib menyertakan 'novel_id' atau 'judul_novel'")

    def run(cursor):
        nid = resolve_novel_id(cursor, novel_id, judul_novel)
        if not nid:
            raise HTTPException(status_code=404, detail="Novel tidak ditemukan")
        return proc_one(cursor, "CALL Hapus_Reading_List(%s, %s);", (user_id, nid))
    return {"status": "success", "data": with_db(run)}


def beri_rating_ulasan(
    novel_id: int,
    payload: ReviewPayload,
    user_id: int = Depends(pembaca_only),
):
    row = with_db(lambda c: proc_one(
        c, "CALL Beri_Rating_Ulasan(%s, %s, %s, %s);",
        (user_id, novel_id, payload.rating, payload.ulasan)
    ))
    return {
        "status": "success",
        "message": "Rating dan ulasan berhasil disimpan",
        "data": {
            "pembaca_id": user_id,
            "novel_id": novel_id,
            "rata_rata_rating": float(row.get("Rata_Rata_Rating", 0)) if row else 0,
            "total_ulasan": row.get("Total_Ulasan") if row else None
        }
    }


def edit_rating_ulasan(
    novel_id: int,
    payload: ReviewPayload,
    user_id: int = Depends(pembaca_only),
):
    row = with_db(lambda c: proc_one(
        c, "CALL Ubah_Rating_Ulasan(%s, %s, %s, %s);",
        (user_id, novel_id, payload.rating, payload.ulasan)
    ))
    return {
        "status": "success",
        "message": "Rating dan ulasan berhasil diperbarui",
        "data": {
            "pembaca_id": user_id,
            "novel_id": novel_id,
            "rata_rata_rating": float(row.get("Rata_Rata_Rating", 0)) if row else 0,
            "total_ulasan": row.get("Total_Ulasan") if row else None
        }
    }
