from fastapi import FastAPI

from handlers import admin, akun, katalog, pembaca, penulis

app = FastAPI(
    title="NovelKu API (MBD)",
    description="REST API NovelKu: semua akses database melalui Stored Procedure (CALL), tanpa query langsung ke tabel",
    version="3.0.0"
)


@app.get("/", tags=["Root"])
def root():
    return {
        "status": "online",
        "message": "NovelKu REST API siap digunakan",
        "docs_url": "/docs"
    }


# ====================== AKUN ======================
app.add_api_route("/api/register", akun.register, methods=["POST"], status_code=201, tags=["Akun"])
app.add_api_route("/api/login", akun.login, methods=["POST"], tags=["Akun"])
app.add_api_route("/api/logout", akun.logout, methods=["POST"], tags=["Akun"])
app.add_api_route("/api/users/profile", akun.profil_user, methods=["GET"], tags=["Akun"])

# ====================== KATALOG (PUBLIK) ======================
app.add_api_route("/api/novels", katalog.daftar_novel, methods=["GET"], tags=["Katalog"])
app.add_api_route("/api/novels/by-title/{judul}", katalog.novel_by_title, methods=["GET"], tags=["Katalog"])
app.add_api_route("/api/novels/{novel_id}", katalog.detail_novel, methods=["GET"], tags=["Katalog"])
app.add_api_route("/api/novels/{novel_id}/chapters", katalog.daftar_chapter, methods=["GET"], tags=["Katalog"])
app.add_api_route("/api/novels/{novel_id}/chapters/{nomor_chapter}", katalog.baca_chapter, methods=["GET"], tags=["Katalog"])
app.add_api_route("/api/novels/{novel_id}/reviews", katalog.lihat_ulasan, methods=["GET"], tags=["Katalog"])

# ====================== PEMBACA (BUTUH TOKEN) ======================
app.add_api_route("/api/reading-list", pembaca.tambah_reading_list, methods=["POST"], status_code=201, tags=["Pembaca"])
app.add_api_route("/api/reading-list", pembaca.lihat_reading_list, methods=["GET"], tags=["Pembaca"])
app.add_api_route("/api/reading-list/status", pembaca.ubah_status_bacaan, methods=["PUT"], tags=["Pembaca"])
app.add_api_route("/api/reading-list/progress", pembaca.update_progres_bacaan, methods=["PUT"], tags=["Pembaca"])
app.add_api_route("/api/reading-list", pembaca.hapus_reading_list, methods=["DELETE"], tags=["Pembaca"])
app.add_api_route("/api/novels/{novel_id}/reviews", pembaca.beri_rating_ulasan, methods=["POST"], status_code=201, tags=["Pembaca"])
app.add_api_route("/api/novels/{novel_id}/reviews", pembaca.edit_rating_ulasan, methods=["PUT"], tags=["Pembaca"])

# ====================== PENULIS (BUTUH TOKEN) ======================
app.add_api_route("/api/writer/novels", penulis.novel_saya, methods=["GET"], tags=["Penulis"])
app.add_api_route("/api/writer/novels", penulis.upload_novel, methods=["POST"], status_code=201, tags=["Penulis"])
app.add_api_route("/api/writer/novels/trash", penulis.novel_sampah, methods=["GET"], tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}", penulis.edit_novel, methods=["PUT"], tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}", penulis.hapus_novel, methods=["DELETE"], tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}/restore", penulis.restore_novel, methods=["PATCH"], tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}/chapters", penulis.chapter_saya, methods=["GET"], tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}/chapters", penulis.upload_chapter, methods=["POST"], status_code=201, tags=["Penulis"])
app.add_api_route("/api/writer/novels/{novel_id}/chapters/trash", penulis.chapter_sampah, methods=["GET"], tags=["Penulis"])
app.add_api_route("/api/writer/chapters/{chapter_id}", penulis.edit_chapter, methods=["PUT"], tags=["Penulis"])
app.add_api_route("/api/writer/chapters/{chapter_id}", penulis.hapus_chapter, methods=["DELETE"], tags=["Penulis"])
app.add_api_route("/api/writer/chapters/{chapter_id}/restore", penulis.restore_chapter, methods=["PATCH"], tags=["Penulis"])

# ====================== ADMIN (BUTUH TOKEN) ======================
app.add_api_route("/api/admin/novels/pending", admin.daftar_novel_pending, methods=["GET"], tags=["Admin"])
app.add_api_route("/api/admin/novels/{novel_id}/setujui", admin.setujui_novel, methods=["POST"], tags=["Admin"])
app.add_api_route("/api/admin/novels/{novel_id}/tolak", admin.tolak_novel, methods=["POST"], tags=["Admin"])
app.add_api_route("/api/admin/novels/{novel_id}/tarik", admin.tarik_novel, methods=["POST"], tags=["Admin"])
app.add_api_route("/api/admin/users/{user_id_to_delete}/hapus", admin.hapus_user, methods=["DELETE"], tags=["Admin"])
