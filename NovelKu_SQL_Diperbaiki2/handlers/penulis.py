from fastapi import Depends, HTTPException

from auth import require_role
from db import proc_all, proc_one, with_db
from schemas import ChapterPayload, NovelPayload

# Dependency RBAC: role dicek terbaru dari database lewat stored procedure
penulis_only = require_role("Penulis")


def novel_saya(user_id: int = Depends(penulis_only)):
    rows = with_db(lambda c: proc_all(c, "CALL Novel_Saya(%s);", (user_id,)))
    return {"status": "success", "penulis_id": user_id, "total": len(rows), "data": rows}


def upload_novel(payload: NovelPayload, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(
        c, "CALL Upload_Novel(%s, %s, %s, %s, %s);",
        (user_id, payload.judul, payload.sinopsis, payload.genre, payload.progress_status)
    ))
    return {
        "status": "success",
        "message": row.get("Pesan") if row else "Novel berhasil diupload",
        "data": {"penulis_id": user_id, "novel_id": row.get("Novel_ID") if row else None}
    }


def edit_novel(novel_id: int, payload: NovelPayload, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(
        c, "CALL Edit_Novel(%s, %s, %s, %s, %s, %s);",
        (user_id, novel_id, payload.judul, payload.sinopsis, payload.genre, payload.progress_status)
    ))
    return {"status": "success", "penulis_id": user_id, "data": row}


def hapus_novel(novel_id: int, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(c, "CALL Hapus_Novel(%s, %s);", (user_id, novel_id)))
    return {"status": "success", "penulis_id": user_id, "data": row}


def chapter_saya(novel_id: int, user_id: int = Depends(penulis_only)):
    rows = with_db(lambda c: proc_all(c, "CALL Chapter_Saya(%s, %s);", (user_id, novel_id)))
    return {"status": "success", "penulis_id": user_id, "novel_id": novel_id, "total": len(rows), "data": rows}


def upload_chapter(novel_id: int, payload: ChapterPayload, user_id: int = Depends(penulis_only)):
    if payload.nomor_chapter is None:
        raise HTTPException(status_code=400, detail="nomor_chapter wajib diisi")
    row = with_db(lambda c: proc_one(
        c, "CALL Upload_Chapter(%s, %s, %s, %s, %s);",
        (user_id, novel_id, payload.nomor_chapter, payload.judul, payload.isi)
    ))
    return {
        "status": "success",
        "message": row.get("Pesan") if row else "Chapter berhasil diupload",
        "data": {
            "penulis_id": user_id,
            "novel_id": novel_id,
            "chapter_id": row.get("Chapter_ID") if row else None,
            "total_chapter": row.get("Total_Chapter") if row else None
        }
    }


def edit_chapter(chapter_id: int, payload: ChapterPayload, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(
        c, "CALL Edit_Chapter(%s, %s, %s, %s);",
        (user_id, chapter_id, payload.judul, payload.isi)
    ))
    return {"status": "success", "penulis_id": user_id, "data": row}


def hapus_chapter(chapter_id: int, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(c, "CALL Hapus_Chapter(%s, %s);", (user_id, chapter_id)))
    return {"status": "success", "penulis_id": user_id, "data": row}


def novel_sampah(user_id: int = Depends(penulis_only)):
    rows = with_db(lambda c: proc_all(c, "CALL Daftar_Novel_Sampah(%s);", (user_id,)))
    return {"status": "success", "penulis_id": user_id, "total": len(rows), "data": rows}


def restore_novel(novel_id: int, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(c, "CALL Restore_Novel(%s, %s);", (user_id, novel_id)))
    return {
        "status": "success",
        "message": row.get("Pesan") if row else "Novel berhasil dipulihkan",
        "data": row,
    }


def chapter_sampah(novel_id: int, user_id: int = Depends(penulis_only)):
    rows = with_db(lambda c: proc_all(
        c, "CALL Daftar_Chapter_Sampah(%s, %s);", (user_id, novel_id)
    ))
    return {"status": "success", "penulis_id": user_id, "novel_id": novel_id, "total": len(rows), "data": rows}


def restore_chapter(chapter_id: int, user_id: int = Depends(penulis_only)):
    row = with_db(lambda c: proc_one(c, "CALL Restore_Chapter(%s, %s);", (user_id, chapter_id)))
    return {
        "status": "success",
        "message": row.get("Pesan") if row else "Chapter berhasil dipulihkan",
        "data": row,
    }
