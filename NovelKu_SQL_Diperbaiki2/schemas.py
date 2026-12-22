from typing import Optional
from pydantic import BaseModel


class RegisterRequest(BaseModel):
    nama: str
    email: str
    password: str
    role: str


class LoginRequest(BaseModel):
    email: str
    password: str


# Actor (pembaca/penulis/admin) diambil dari token JWT, BUKAN dari body/query.

class ReadingListPayload(BaseModel):
    judul_novel: Optional[str] = None
    novel_id: Optional[int] = None


class StatusPayload(BaseModel):
    judul_novel: Optional[str] = None
    novel_id: Optional[int] = None
    status: str


class ProgressPayload(BaseModel):
    judul_novel: Optional[str] = None
    novel_id: Optional[int] = None
    nomor_chapter: int


class ReviewPayload(BaseModel):
    rating: int
    ulasan: Optional[str] = ""


class NovelPayload(BaseModel):
    judul: str
    sinopsis: Optional[str] = ""
    genre: Optional[str] = ""
    progress_status: str


class ChapterPayload(BaseModel):
    judul: str
    isi: Optional[str] = ""
    nomor_chapter: Optional[int] = None
