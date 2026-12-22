from typing import Optional

from fastapi import HTTPException, Query

from db import proc_all, proc_one, with_db


def daftar_novel(q: Optional[str] = Query(None, description="Kata kunci judul/genre")):
    def run(cursor):
        if q:
            return proc_all(cursor, "CALL Cari_Novel(%s);", (q,))
        return proc_all(cursor, "CALL Daftar_Novel();")
    rows = with_db(run)
    return {"status": "success", "total": len(rows), "data": rows}


def novel_by_title(judul: str):
    def run(cursor):
        row = proc_one(cursor, "CALL Get_Novel_ID_By_Judul(%s);", (judul,))
        novel_id = row["Novel_ID"] if row else None
        if not novel_id:
            raise HTTPException(
                status_code=404,
                detail=f"Novel '{judul}' tidak ditemukan di katalog aktif"
            )
        return novel_id, proc_one(cursor, "CALL Detail_Novel(%s);", (novel_id,))
    novel_id, data = with_db(run)
    return {"status": "success", "novel_id": novel_id, "data": data}


def detail_novel(novel_id: int):
    row = with_db(lambda c: proc_one(c, "CALL Detail_Novel(%s);", (novel_id,)))
    if not row:
        raise HTTPException(status_code=404, detail="Novel tidak ditemukan di katalog aktif")
    return {"status": "success", "data": row}


def daftar_chapter(novel_id: int):
    rows = with_db(lambda c: proc_all(c, "CALL Daftar_Chapter(%s);", (novel_id,)))
    return {"status": "success", "novel_id": novel_id, "total": len(rows), "data": rows}


def baca_chapter(novel_id: int, nomor_chapter: int):
    row = with_db(lambda c: proc_one(
        c, "CALL Baca_Chapter(%s, %s);", (novel_id, nomor_chapter)
    ))
    if not row:
        raise HTTPException(status_code=404, detail="Chapter tidak ditemukan")
    return {"status": "success", "data": row}


def lihat_ulasan(novel_id: int):
    rows = with_db(lambda c: proc_all(c, "CALL Lihat_Ulasan_Novel(%s);", (novel_id,)))
    return {"status": "success", "novel_id": novel_id, "total": len(rows), "data": rows}
