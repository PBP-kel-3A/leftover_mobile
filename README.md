# LeftOver Mobile App

**Ubah bahan makanan sisa menjadi hidangan berikutnya.**

LeftOver adalah aplikasi mobile rekomendasi resep yang membantu mahasiswa, anak kos, dan keluarga memanfaatkan bahan makanan yang tersisa sebelum kedaluwarsa atau terbuang. Aplikasi ini terintegrasi langsung dengan platform web LeftOver.


[**Website LeftOver**](https://raffa-zia-leftover.pws.cs.ui.ac.id) ·[**Desain Figma**](https://www.figma.com/design/MVE4zOAzM8PyQj1AfHIKZM/LeftOver?node-id=1-2&t=YFxZ7RLrrGsnCGk6-1) · [**Tautan APK**](#) *(Menyusul setelah Checkpoint 1)*

---

## Daftar Anggota Kelompok dan Pembagian Modul

| Nama | NPM | Modul (Fitur Utama) |
|---|---|---|
| Raffa Zia Arya Putra | 2506619285 | Katalog Resep (*Recipe Catalog*) & Landing Page |
| Zulfa Rahmi Nasution | 2506598324 | Pelacak Persediaan (*Pantry Tracker*) & Landing Page |
| Karyn Isabelle Dexter | 2506656860 | Daftar Belanja Pintar (*Smart Shopping List*) |
| Elisia Catherine | 2506533570 | Ulasan dan Penilaian (*Reviews and Ratings*) & Autentikasi |
| Alya Tsabita Imani | 2506620192 | Resep Favorit (*Favorite Recipes*) & Landing Page |

## Peran Pengguna (Aktor)

1. **Tamu (*Guest / Anonymous User*)**
   Tamu dapat menjelajahi resep publik, mencari dan memfilter katalog resep, serta melihat detail resep tanpa perlu login.
2. **Pengguna Terdaftar (*Registered User*)**
   Pengguna terdaftar memperoleh akses sebagai tamu serta dapat menggunakan fitur yang memerlukan autentikasi, termasuk pengelolaan persediaan bahan makanan (Pantry Tracker), daftar belanja, resep favorit, serta memberikan ulasan & rating.

## Alur Pengintegrasian Data (Situs Web & Aplikasi Mobile)

Aplikasi mobile LeftOver (Flutter) tidak menyimpan data secara lokal maupun mandiri, melainkan terhubung langsung dengan basis data situs web (Django) dari Proyek Tengah Semester. Alur pengintegrasian datanya adalah sebagai berikut:

1. **Backend (Web Service):** Proyek web Django telah dilengkapi dengan modul API menggunakan **Django REST Framework (DRF)**. Setiap modul memiliki *endpoint* (URL API) tersendiri yang mengembalikan dan menerima data dalam format JSON.
2. **Frontend (Mobile):** Aplikasi Flutter menggunakan pemanggilan asinkron (misalnya menggunakan *package* `http` atau `dio`) untuk menembak *endpoint* REST API Django tersebut.
3. **Alur Data:** 
   - Ketika pengguna melihat katalog resep atau daftar pantry di aplikasi, Flutter akan melakukan `GET request` ke API Django, menerima data JSON, mem-parsing-nya, dan menampilkannya melalui *Widget*.
   - Ketika pengguna menambahkan bahan makanan, memberikan rating, atau melakukan autentikasi, Flutter akan mengirimkan `POST/PUT/DELETE request` beserta *payload* JSON ke API Django. Django kemudian memvalidasi, memproses, dan menyimpan perubahan tersebut ke dalam *database* PostgreSQL di PWS.

## Daftar Modul dan Fungsionalitas Utama

1. **Katalog Resep (*Recipe Catalog*):** Menjelajahi resep, mencari, memfilter berdasarkan bahan, dan menambahkan resep yang terhubung ke TheMealDB API.
2. **Pelacak Persediaan (*Pantry Tracker*):** Mengelola persediaan bahan makanan di dapur/kulkas, mencatat tanggal kedaluwarsa, dan memberikan notifikasi/saran masakan.
3. **Daftar Belanja Pintar (*Smart Shopping List*):** Mencatat bahan makanan yang perlu dibeli dan sinkronisasi otomatis ke *Pantry Tracker* setelah dibeli.
4. **Ulasan dan Penilaian (*Reviews and Ratings*):** Pengguna terautentikasi dapat memberikan rating (1-5 bintang), menulis pengalaman memasak, dan mengunggah foto dokumentasi.
5. **Resep Favorit (*Favorite Recipes*):** Menyimpan resep pilihan ke dalam daftar personal agar mudah diakses kembali beserta catatan khusus.
6. **Autentikasi & Landing Page:** Sistem login/registrasi pengguna serta tampilan utama (beranda) yang memperkenalkan fitur aplikasi.

## Daftar Endpoint API (Django REST Framework)
**Base URL (PWS):** `https://raffa-zia-leftover.pws.cs.ui.ac.id`  
**Repositori Web Django:** `https://github.com/PBP-kel-3A/LeftOver`

| Modul | Endpoint | Method | Keterangan |
|---|---|---|---|
| Auth | `/api/auth/login/` | POST | Login pengguna |
| Auth | `/api/auth/register/` | POST | Registrasi akun baru |
| Auth | `/api/auth/logout/` | POST | Logout pengguna |
| Reviews | `/api/reviews/` | GET, POST | Lihat daftar & tambah ulasan |
| Reviews | `/api/reviews/<id>/` | GET, PUT, PATCH, DELETE | Detail, edit, & hapus ulasan |
| Recipes | `/api/recipes/` | GET, POST | Lihat daftar & tambah resep |
| Recipes | `/api/recipes/<id>/` | GET, PUT, PATCH, DELETE | Detail, edit, & hapus resep |
| Favorites | `/api/favorites/` | GET, POST | Lihat daftar resep favorit milik pengguna & tambahkan resep ke favorit |
| Favorites | `/api/favorites/<id>/` | GET, PATCH, DELETE | Lihat detail favorit, perbarui `personal_note`, & hapus favorit. `<id>` adalah ID favorit |
| Shopping List | `/api/shopping/` | GET, POST | Lihat daftar belanja milik user (filter `?status=pending` / `?status=purchased`) & tambah barang. Nama yang sudah ada (tidak peka huruf besar/kecil, mis. `tahu`/`Tahu`/`TAHU`) menambah jumlah barang lama, bukan membuat barang baru |
| Shopping List | `/api/shopping/summary/` | GET | Jumlah barang total, belum dibeli, dan sudah dibeli |
| Shopping List | `/api/shopping/<id>/` | GET, DELETE | Detail & hapus barang |
| Shopping List | `/api/shopping/<id>/toggle/` | POST | Centang / batal centang "Sudah Dibeli" |
| Shopping List | `/api/shopping/<id>/delete/` | POST | Hapus barang (dipakai Flutter) |
| Shopping List | `/api/shopping/transfer/` | POST | Pindahkan semua barang yang sudah dibeli ke Pantry Tracker |
| Pantry Tracker | `/api/pantry/` | GET, POST | Lihat daftar bahan milik user (`?search=`, `?category=`, `?sort=`) & tambah bahan |
| Pantry Tracker | `/api/pantry/<id>/` | GET, PUT, PATCH, DELETE | Detail, edit, & hapus bahan |
| Pantry Tracker | `/api/pantry/summary/` | GET | Jumlah bahan total & yang kedaluwarsa dalam 48 jam |
| Pantry Tracker | `/api/pantry/find-recipes/` | GET | Ubah bahan pantry (`?items=1,2,3`, kosong = semua yang belum kedaluwarsa) jadi kata kunci untuk katalog resep |
| Pantry Tracker | `/api/pantry/ingredient-names/` | GET | Daftar nama bahan untuk saran saat mengetik (dari TheMealDB, cache 24 jam) |

---

---

## Dokumentasi Tampilan Aplikasi

Bagian ini menampilkan dokumentasi visual antarmuka LeftOver Mobile beserta gambaran singkat alur penggunaan setiap fitur. Seluruh screenshot disimpan pada direktori `Docs/img/`.

### 1. Recipe Catalog

#### Search and Filter Recipes

Pengguna dapat mencari resep berdasarkan nama atau kategori, serta memfilter resep berdasarkan kategori dan bahan makanan (*ingredients*) yang dimiliki. Pada bagian *Filter by Your Leftovers*, pengguna dapat memilih bahan yang tersedia atau menambahkan nama bahan secara manual.

![Recipe Catalog - Search and Filter](Docs/img/Search-Filter-RecipeCatalog.jpeg)

#### Recipe Details and Recipe Management

Halaman detail menampilkan informasi resep, termasuk gambar, kategori, asal resep, daftar bahan beserta takarannya, dan informasi resep lainnya. Akun dengan hak akses *staff* atau *superuser* dapat mengedit dan menghapus resep melalui halaman ini.

![Recipe Catalog - Recipe Details](Docs/img/Add-Delete-RecipeCatalog.jpeg)

### 2. Reviews and Ratings

#### Write a Review

Pengguna yang sudah login dapat memberikan ulasan pada halaman detail resep. Pengguna dapat memberikan rating bintang, menuliskan pengalaman memasak, serta menambahkan foto dokumentasi. Ulasan yang telah dibuat juga dapat diedit.

![Reviews and Ratings - Write a Review](Docs/img/Write-Review.jpeg)

### 3. Smart Shopping List

#### Add and Manage Shopping Items

Pengguna dapat menambahkan bahan makanan yang perlu dibeli beserta kuantitasnya. Daftar belanja dapat ditampilkan berdasarkan status barang, yaitu seluruh barang, belum dibeli, dan sudah dibeli. Bahan yang sudah dibeli dapat dipindahkan ke Pantry Tracker agar tidak perlu dimasukkan kembali secara manual.

![Smart Shopping List - Add and Manage Items](Docs/img/Add-ShoppingList-Shopping.jpeg)

### 4. Pantry Tracker

#### Pantry Overview

Halaman Pantry Overview menampilkan ringkasan jumlah seluruh bahan (*Total Ingredients*) dan bahan yang akan kedaluwarsa dalam 48 jam ke depan (*Expiring Soon*). Pengguna juga dapat melihat daftar bahan beserta jumlah, kategori, lokasi penyimpanan, dan perkiraan waktu hingga kedaluwarsa.

![Pantry Tracker - Overview](Docs/img/Overview-Pantry.jpeg)

#### Add Ingredient

Pengguna dapat menambahkan bahan makanan ke Pantry dengan mengisi nama bahan, kategori, kuantitas, satuan, lokasi penyimpanan, dan perkiraan tanggal kedaluwarsa.

![Pantry Tracker - Add Ingredient](Docs/img/AddIngredient-Pantry.jpeg)

### 5. Favorite Recipes

#### Add Recipe to Favorites

Pengguna dapat menekan tombol berbentuk hati (*love button*) pada kartu resep untuk menambahkan resep ke daftar favorit.

![Favorite Recipes - Add to Favorites](Docs/img/AddFavorite-Favorite.jpeg)

#### Favorite Recipes Page

Resep yang telah ditambahkan akan muncul pada halaman *My Favorite Recipes*. Pengguna dapat melihat kembali resep yang tersimpan dan mencari resep tertentu melalui kolom pencarian.

![Favorite Recipes - Favorite Page](Docs/img/Page-Favorite.jpeg)

#### Personal Notes

Pengguna dapat menambahkan dan mengedit *personal notes* pada setiap resep favorit. Catatan ini dapat digunakan untuk menyimpan pengingat atau penyesuaian pribadi saat memasak resep tersebut.

![Favorite Recipes - Personal Notes](Docs/img/Personal-Notes-Favorite.jpeg)

---

## Detail Fitur: *Recipe Catalog*

**Penanggung jawab:** Raffa Zia Arya Putra - 2506619285

Katalog Resep adalah halaman utama aplikasi LeftOver. Di halaman ini pengguna dapat menjelajahi kumpulan resep yang berasal dari TheMealDB maupun resep yang ditambahkan sendiri, mencari resep berdasarkan nama atau kategori, dan memfilter resep berdasarkan bahan sisa yang dimiliki. Katalog dapat diakses oleh semua pengguna, termasuk tamu yang belum login.

Data resep beserta bahan-bahannya disimpan di database Django dan diambil melalui REST API. Aplikasi Flutter menampilkan data tersebut dalam bentuk kartu resep, halaman detail, dan form untuk menambah atau mengubah resep.

### Fitur

- **Daftar Resep:** Resep ditampilkan dalam bentuk kartu berisi foto, rata-rata rating dan jumlah ulasan, nama, kategori, serta jumlah bahan. Daftar dapat dimuat ulang dengan menarik layar ke bawah (*pull to refresh*), dan tersedia tombol *Back to top* untuk kembali ke atas.
- **Pencarian:** Pengguna dapat mencari resep berdasarkan nama, kategori, atau asal daerah (*area*) resep.
- **Filter Kategori:** Melalui tombol filter, pengguna dapat memilih kategori resep tertentu, lalu menerapkan atau mengatur ulang (*Reset all*) filter tersebut.
- **Filter Berdasarkan Bahan Sisa:** Pada bagian *Filter by Your Leftovers*, pengguna dapat memilih bahan cepat (*Egg, Chicken, Onion, Potato*) atau mengetik nama bahan sendiri. Hanya resep yang mengandung **semua** bahan yang dipilih yang akan ditampilkan.
- **Detail Resep:** Menampilkan foto, kategori, asal daerah, negara, daftar bahan beserta takarannya, langkah memasak, dan tautan YouTube (jika ada). Di bagian bawah halaman detail terdapat bagian *Reviews & Ratings*.
- **Favorit dari Katalog:** Pengguna yang sudah login dapat menambah atau menghapus resep dari favorit melalui ikon hati di kartu resep maupun tombol *Add to Favorites* di halaman detail. Pengguna yang belum login akan mendapat pesan untuk login terlebih dahulu.
- **Tambah Resep:** Pengguna yang sudah login dapat menambahkan resep baru melalui tombol *Add Recipe*. Form dilengkapi validasi, dan bahan dapat ditambah atau dihapus satu per satu (nama bahan dan takaran wajib diisi). Nama bahan yang sama tidak boleh dimasukkan dua kali.
- **Edit dan Hapus Resep:** Tombol *Edit Recipe* dan *Delete Recipe* hanya muncul untuk akun *staff* atau *superuser*. Sebelum resep dihapus, aplikasi menampilkan konfirmasi terlebih dahulu.

### Data Resep (`Recipe`)

| Field | Tipe | Keterangan |
|---|---|---|
| `name` | teks (maks. 200) | Nama resep, wajib diisi |
| `alternate_name` | teks, opsional | Nama lain resep |
| `category` | teks, opsional | Kategori resep, mis. `Dessert`, `Side` |
| `area` | teks, opsional | Asal daerah / masakan, mis. `Indonesian` |
| `country` | teks, opsional | Negara asal resep |
| `instructions` | teks, opsional | Langkah-langkah memasak |
| `image_url` | URL, opsional | Foto resep |
| `youtube_url` | URL, opsional | Video cara memasak |
| `tags` | teks, opsional | Tag resep, dipisahkan koma |
| `ingredients` | daftar | Daftar bahan, masing-masing berisi `name` dan `measure` |

Field yang hanya dibaca (diisi server): `id`, `mealdb_id`, `created_by`, `date_modified`.

### Contoh Pemakaian API

Melihat dan mencari resep tidak memerlukan login. Menambah resep memerlukan token login, sedangkan mengubah dan menghapus resep hanya dapat dilakukan oleh akun *staff* atau *superuser*.

**Cari resep dengan bahan tertentu**

```http
GET /api/recipes/?search=chicken&category=Side&ingredients=Egg,Onion
```

**Tambah resep**

```http
POST /api/recipes/
Authorization: Token <token-dari-/api/auth/login/>
Content-Type: application/json

{
  "name": "Nasi Goreng Telur",
  "category": "Main Course",
  "area": "Indonesian",
  "instructions": "Tumis bawang, masukkan telur, lalu nasi...",
  "ingredients": [
    { "name": "Rice", "measure": "2 cups" },
    { "name": "Egg", "measure": "2" }
  ]
}
```

**Kode status yang dipakai:** `200`/`201` berhasil, `400` data tidak valid, `401` belum login, `403` bukan *staff*/*superuser* saat mengubah atau menghapus resep, `404` resep tidak ditemukan.

### Struktur Kode

**Flutter (repositori ini)**

| File | Isi |
|---|---|
| `lib/screens/recipe/katalog_resep_page.dart` | Halaman katalog: pencarian, filter kategori & bahan, kartu resep |
| `lib/screens/recipe/recipe_detail_page.dart` | Halaman detail resep, tombol favorit, edit & hapus resep |
| `lib/screens/recipe/create_recipe_page.dart` | Form tambah/edit resep beserta daftar bahan |
| `lib/services/recipe/recipe_service.dart` | Pemanggilan API resep |
| `lib/models/recipe.dart` | Model `Recipe` dan `RecipeIngredient` |

**Django ([PBP-kel-3A/LeftOver](https://github.com/PBP-kel-3A/LeftOver))**

| File | Isi |
|---|---|
| `recipes/models.py` | Model `Recipe`, `Ingredient`, dan `RecipeIngredient` |
| `recipes/api_views.py`, `recipes/api_urls.py` | Endpoint REST API untuk Flutter |
| `recipes/serializers.py` | Validasi & format JSON resep beserta bahannya |
| `recipes/services.py`, `recipes/management/` | Pengambilan data resep dari TheMealDB |
| `recipes/tests.py` | Test halaman web dan API |

### Menjalankan Test

```bash
# Django (di folder LeftOver)
python manage.py test recipes
```

---

## Detail Fitur: *Pantry Tracker*

**Penanggung jawab:** Zulfa Rahmi Nasution - 2506598324

Pantry Tracker membantu pengguna mengelola stok bahan makanan yang tersimpan di kulkas, freezer, maupun rak dapur. Pengguna bisa mencatat bahan makanan beserta jumlah, tempat penyimpanan, dan tanggal kedaluwarsanya. Dari data tersebut, aplikasi juga membantu menemukan resep yang bisa dibuat menggunakan bahan yang tersedia, sehingga bahan makanan dapat dimanfaatkan sebelum terbuang.

Seluruh data Pantry Tracker disimpan dalam database Django dan diakses melalui REST API. Sementara itu, aplikasi Flutter berperan sebagai antarmuka bagi pengguna untuk melihat, menambahkan, dan mengelola bahan makanan.

### Fitur

- **Login:** Pantry hanya dapat diakses oleh pengguna yang sudah login. Pengguna yang belum login akan melihat tombol **Login** untuk masuk ke akun. Setelah berhasil login, daftar bahan makanan akan langsung ditampilkan.
- **Kartu Ringkasan:** Menampilkan dua informasi utama, yaitu *Total Ingredients* untuk menunjukkan jumlah seluruh bahan yang tersimpan dan *Expiring Soon* untuk menghitung bahan yang akan kedaluwarsa dalam 48 jam ke depan.
- **Daftar Bahan:** Menampilkan informasi setiap bahan, mulai dari nama, jumlah dan satuan, lokasi penyimpanan, hingga tanggal kedaluwarsa. Setiap bahan juga memiliki indikator status dengan warna:
  - Hijau: *Safe*
  - Pink: *Use Soon* (kedaluwarsa dalam 3 hari atau kurang)
  - Hitam: *Urgent / Expired*
- **Pencarian, Filter, dan Pengurutan:** Memudahkan pengguna menemukan bahan tertentu berdasarkan nama, memfilter bahan berdasarkan kategori (*Vegetables, Protein, Fruits, Spices & Seasonings,* dan *Carbohydrates*), serta mengurutkan daftar berdasarkan *Nearest Expiry*, *Furthest Expiry*, *Name (A-Z)*, atau *Recently Added*.
- **Tambah dan Edit Bahan:** Pengguna dapat menambahkan bahan baru atau memperbarui informasi bahan yang sudah tersimpan melalui *bottom sheet* yang dilengkapi validasi. Saat mengetik nama bahan, pengguna juga akan mendapatkan saran nama bahan dari daftar TheMealDB, sehingga lebih mudah memilih nama yang sesuai.
- **Hapus Bahan:** Pengguna dapat menghapus bahan melalui menu ⋮ pada setiap item. Sebelum dihapus, aplikasi akan menampilkan konfirmasi untuk mencegah penghapusan yang tidak disengaja.
- **Cari Resep dari Pantry:** Pengguna dapat memilih bahan tertentu menggunakan *checkbox* atau langsung menggunakan seluruh bahan yang belum kedaluwarsa. Bahan tersebut kemudian digunakan sebagai kata kunci untuk mencari resep yang sesuai dari katalog. Jika ada bahan yang tidak dikenali oleh katalog, bahan tersebut akan ditampilkan sebagai bahan yang dilewati (*skipped*).
- **Integrasi dengan Smart Shopping List:** Bahan makanan yang sudah dibeli melalui modul *Smart Shopping List* dapat langsung dipindahkan ke Pantry, sehingga pengguna tidak perlu memasukkan ulang bahan yang sama secara manual.

### Data Bahan (`PantryItem`)

| Field | Tipe | Keterangan |
|---|---|---|
| `name` | teks (maks. 100) | Nama bahan, wajib diisi |
| `category` | pilihan | `vegetables`, `protein`, `fruits`, `spices`, `carbs`, `other` (default `other`) |
| `quantity` | desimal | Jumlah bahan |
| `unit` | pilihan | `pcs`, `g`, `kg`, `ml`, `l`, `clove`, `stalk`, `bunch`, `slice`, `pack` |
| `storage` | pilihan | `chiller` (kulkas), `freezer`, `pantry` (suhu ruang / rak) |
| `expiry_date` | tanggal | Tanggal kedaluwarsa (`YYYY-MM-DD`) |
| `recipe_name` | teks, opsional | Nama bahan versi katalog resep, dipakai saat mencari resep |

Field yang hanya dibaca (dihitung server): `quantity_display`, `unit_display`, `days_left`, `status`, `status_tone`, `status_label`, `is_expired`, `created_at`, `updated_at`.

### Contoh Pemakaian API

Semua endpoint Pantry memerlukan token login di header:

```http
Authorization: Token <token-dari-/api/auth/login/>
```

**Tambah bahan**

```http
POST /api/pantry/
Content-Type: application/json

{
  "name": "Eggs",
  "category": "protein",
  "quantity": 6,
  "unit": "pcs",
  "storage": "chiller",
  "expiry_date": "2026-12-20"
}
```

**Cari resep dari bahan tertentu**

```http
GET /api/pantry/find-recipes/?items=3,5
```

```json
{ "keywords": ["eggs", "spinach"], "skipped": ["Sambal Matah"], "catalog_empty": false }
```

**Kode status yang dipakai:** `200`/`201` berhasil, `400` data tidak valid (pesan error per field), `401` belum login, `404` bahan tidak ditemukan atau milik user lain.

### Struktur Kode

**Flutter (repositori ini)**

| File | Isi |
|---|---|
| `lib/screens/pantry_tracker_page.dart` | Halaman utama Pantry: ringkasan, toolbar cari/filter/urut, tabel bahan |
| `lib/screens/pantry/pantry_form_sheet.dart` | Form tambah/edit bahan beserta saran nama bahan |
| `lib/screens/pantry/pantry_recipe_results_page.dart` | Hasil *Find recipes from pantry* |
| `lib/services/pantry/pantry_service.dart` | Pemanggilan API Pantry dan penanganan error |
| `lib/models/pantry_item.dart` | Model `PantryItem`, `PantrySummary`, `PantryRecipeKeywords` |
| `test/pantry_test.dart` | Unit & widget test Pantry |

**Django ([PBP-kel-3A/LeftOver](https://github.com/PBP-kel-3A/LeftOver))**

| File | Isi |
|---|---|
| `pantry/models.py` | Model `PantryItem` dan `IngredientAlias` |
| `pantry/api_views.py`, `pantry/api_urls.py` | Endpoint REST API untuk Flutter |
| `pantry/serializers.py` | Validasi & format JSON bahan |
| `pantry/services.py` | Pencocokan nama bahan ke katalog resep & daftar nama dari TheMealDB |
| `pantry/tests.py`, `pantry/test_api.py` | Test halaman web dan API |

### Menjalankan Test

```bash
# Flutter
flutter test test/pantry_test.dart

# Django (di folder LeftOver)
python manage.py test pantry
```

---

## AI Disclosure
<details><summary><h3>ZULFA RAHMI NASUTION - 2506598324</h3></summary>

Selama mengembangkan modul Pantry Tracker pada aplikasi mobile, saya menggunakan AI tools berupa Claude (Anthropic) melalui Claude Code untuk membantu proses pengembangan. AI ini digunakan untuk mengubah halaman Pantry dari Django ke Flutter, menghubungkan aplikasi dengan REST API menggunakan autentikasi token, membuat splash screen dan ikon aplikasi, serta membantu menulis dan menjalankan test.

1. Keterbatasan AI

Dalam proses pengembangan, ada beberapa hal yang menunjukkan bahwa AI masih memiliki keterbatasan dan tidak selalu memberikan hasil yang tepat.

- AI tidak selalu mengetahui kondisi terbaru repositori kelompok. Sebagai contoh, AI sempat menyatakan bahwa splash screen belum tersedia di branch `main`, padahal perubahan tersebut sudah di-merge. Setelah diperiksa, ternyata branch `main` di lokal saya belum di-pull.
- AI pernah membuat commit di branch yang kurang tepat, sehingga perubahan Pantry justru masuk ke branch `feat/splash-screen`. Akibatnya, riwayat commit perlu diperiksa dan dirapikan kembali.
- Kode yang dihasilkan AI terkadang belum memperhitungkan kondisi tertentu (*edge cases*). Salah satu contohnya adalah fitur saran nama bahan yang sempat tidak menampilkan hasil ketika teks yang diketik sama persis dengan salah satu saran, seperti "egg".
- AI juga tidak selalu bisa langsung menemukan sumber masalah pada konfigurasi. Misalnya, aplikasi Flutter Web sempat gagal terhubung ke server karena pengaturan CORS Django hanya mengizinkan port 3000.
- Pada pengujian Django, beberapa test sempat gagal karena cache daftar bahan dari TheMealDB terbawa dari satu test ke test lainnya. Masalah ini tidak berasal dari kode Pantry, tetapi baru diketahui setelah seluruh test dijalankan secara bersamaan.

2. Perbaikan yang Dilakukan Secara Manual

Untuk memastikan hasil pengembangan tetap sesuai dengan kebutuhan proyek, saya melakukan beberapa pemeriksaan dan penyesuaian secara langsung.

- Memeriksa hasil implementasi UI melalui Chrome dan Android Emulator, kemudian meminta AI melakukan revisi jika tampilannya belum sesuai. Beberapa bagian yang disesuaikan antara lain lengkungan border tabel bahan, susunan kartu ringkasan agar tampil vertikal di layar HP, tombol Clear, dan bentuk tombol Add Ingredient.
- Menentukan sendiri beberapa keputusan desain agar tampilan Pantry Tracker tetap konsisten dengan modul lainnya. Contohnya, menyamakan tampilan halaman sebelum login dengan modul Favorites dan menggunakan bahasa Inggris sebagai bahasa utama aplikasi.
- Memeriksa kembali setiap commit yang dibuat oleh AI. Jika ada commit yang tidak sesuai, saya membatalkannya dan melakukan commit serta push sendiri secara bertahap agar perubahan lebih mudah dipantau.
- Menyelesaikan *merge conflict* melalui GitHub dengan menggabungkan perubahan dari anggota kelompok lain dan perubahan yang saya buat, bukan sekadar memilih salah satu versi.
- Menjalankan kembali seluruh test Flutter dan Django setelah melakukan perbaikan untuk memastikan perubahan yang dilakukan tidak menyebabkan masalah pada fitur lainnya.

3. Kesimpulan

Dari proses pengembangan ini, saya merasa Claude cukup membantu mempercepat pekerjaan, terutama dalam penulisan kode, debugging, dan pengujian. Namun, hasil yang diberikan AI tidak selalu bisa langsung digunakan karena masih ada kemungkinan kesalahan, baik dari sisi implementasi maupun pemahaman terhadap kondisi proyek.

Karena itu, AI saya gunakan sebagai alat bantu selama proses pengembangan, bukan sebagai pengganti peran developer. Setiap hasil yang diberikan tetap perlu diperiksa, diuji secara langsung, dan disesuaikan dengan kebutuhan Pantry Tracker serta struktur proyek LeftOver sebelum akhirnya digabungkan ke repositori.

Link Chat: https://docs.google.com/document/d/192XawJwxvNmgVdNN0vHBI7s8IS2gdPEtadKU2G1rGzI/edit?usp=sharing
</details>

<details><summary><h3>RAFFA ZIA ARYA PUTRA - 2506619285</h3></summary>

Selama mengembangkan modul Recipe Catalog pada aplikasi mobile LeftOver, saya menggunakan AI tools berupa **ChatGPT (OpenAI)** sebagai alat bantu dalam proses pengembangan. AI digunakan untuk membantu memahami implementasi Flutter dan Dart, menelusuri error yang muncul selama pengembangan, memberikan arahan terkait integrasi data resep dengan API, serta membantu mengevaluasi dan menyesuaikan perilaku antarmuka berdasarkan kebutuhan UI/UX.

1. Keterbatasan AI

Dalam proses pengembangan, terdapat beberapa keterbatasan AI yang perlu diperhatikan.

- AI tidak selalu mengetahui kondisi terbaru repositori dan perubahan kode yang telah dilakukan oleh anggota kelompok. Karena itu, saran yang diberikan berdasarkan potongan kode atau konteks sebelumnya belum tentu sepenuhnya sesuai dengan versi file terbaru.
- Saran implementasi AI terkadang perlu disesuaikan kembali dengan struktur proyek, dependensi, dan pola kode yang sudah digunakan dalam aplikasi LeftOver.
- AI dapat memberikan solusi yang secara konsep terlihat sesuai, tetapi belum tentu langsung berjalan dengan benar pada semua kondisi. Perubahan pada halaman katalog, navigasi, maupun integrasi API tetap perlu diperiksa melalui proses running dan testing aplikasi.
- AI tidak dapat memastikan bahwa hasil tampilan sudah sama dengan rancangan UI/UX hanya berdasarkan deskripsi. Kesesuaian tampilan dan interaksi tetap perlu dinilai dengan membandingkan hasil implementasi terhadap desain serta kebutuhan tim.

2. Perbaikan yang Dilakukan Secara Manual

Untuk memastikan hasil pengembangan tetap sesuai dengan kebutuhan proyek, saya melakukan pemeriksaan dan penyesuaian secara langsung.

- Memeriksa kembali saran kode yang diberikan AI sebelum menerapkannya, terutama agar perubahan tetap sesuai dengan struktur folder, model, service, dan halaman yang digunakan pada proyek Flutter.
- Menjalankan aplikasi dan memeriksa hasil implementasi secara langsung melalui browser atau emulator untuk memastikan halaman katalog, pencarian, filter, dan navigasi berjalan sesuai harapan.
- Menyesuaikan kembali implementasi antarmuka berdasarkan masukan dan keputusan UI/UX tim, sehingga perilaku komponen seperti kartu resep, kolom pencarian, filter, dan scrolling tetap mengikuti rancangan yang disepakati.
- Memeriksa integrasi API dan penanganan berbagai kondisi tampilan, seperti data berhasil dimuat, proses loading, data kosong, maupun ketika terjadi error.
- Memeriksa perubahan file dan hasil Git sebelum melakukan commit atau push agar perubahan pada modul Recipe Catalog tidak mengganggu pekerjaan anggota kelompok lainnya.

3. Kesimpulan

Dari proses pengembangan ini, saya merasa ChatGPT membantu mempercepat proses memahami kode, menelusuri error, dan mencari alternatif solusi selama pengembangan Recipe Catalog. Namun, saran yang diberikan AI tidak selalu dapat langsung diterapkan karena AI belum tentu memahami kondisi repositori dan kebutuhan UI/UX terbaru secara menyeluruh.

Oleh karena itu, AI digunakan sebagai alat bantu selama proses pengembangan, bukan sebagai pengganti peran developer. Setiap saran dan perubahan tetap perlu ditinjau, disesuaikan, serta diuji secara langsung agar hasil akhir sesuai dengan kebutuhan modul Recipe Catalog dan tidak mengganggu integrasi aplikasi LeftOver secara keseluruhan.

Link Chat : https://chatgpt.com/share/6b196081-2b40-83ec-8f21-fa5a29ac55e6

</details>

<details><summary><h3>KARYN ISABELLE DEXTER - 2506656860</h3></summary>
Pada pengerjaan fitur Smart Shopping List, aku bertanggung jawab menentukan fitur apa saja yang perlu diimplementasikan serta kebutuhan yang harus dipenuhi agar fitur dapat berjalan sesuai dengan tujuan yang diinginkan. Aku berusaha mengerjakan implementasi kodenya sendiri berdasarkan kebutuhan yang telah ditentukan.

Karena masih cukup baru dalam mengenal Flutter, aku banyak menggunakan AI untuk bertanya mengenai konsep-konsep dasar Flutter, cara kerja komponen tertentu, serta bagaimana konsep tersebut dapat diterapkan dalam pengembangan fitur. Ketika menemukan bagian yang belum aku pahami atau mengalami kesulitan dalam menentukan cara implementasinya, aku menggunakan AI untuk mendapatkan penjelasan dan arahan, kemudian mencoba menerapkannya dalam kode yang aku kerjakan.

Selain itu, AI juga digunakan untuk membantu membuat unit test pada fitur Smart Shopping List. Penggunaan AI selama proses pengembangan terutama ditujukan untuk membantu memahami konsep Flutter, mencari solusi ketika mengalami kendala, dan mendukung proses pengujian fitur. Meskipun demikian, aku tetap terlibat dalam menentukan kebutuhan fitur dan mengerjakan implementasinya secara mandiri dengan bantuan AI ketika diperlukan.
