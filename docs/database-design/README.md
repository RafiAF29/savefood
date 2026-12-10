# Database Design

Skema database MySQL untuk aplikasi **SaveFood** (dikelola melalui Laravel migrations).

## Entity Relationship Diagram

```mermaid
erDiagram
    users ||--o| merchant_profiles : "has profile"
    users ||--o{ food_listings : "publishes (merchant_id)"
    food_categories ||--o{ food_listings : "categorizes"
    users ||--o{ orders : "places (customer_id)"
    users ||--o{ orders : "receives (merchant_id)"
    orders ||--|{ order_items : "contains"
    food_listings ||--o{ order_items : "referenced in"
```

## Tables

### 1. `users`
Menyimpan seluruh akun pengguna dengan role-based access control.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID unik user |
| `name` | VARCHAR(255) | NOT NULL | Nama lengkap |
| `email` | VARCHAR(255) | UNIQUE, NOT NULL | Email login |
| `email_verified_at` | TIMESTAMP | NULLABLE | Waktu verifikasi email |
| `password` | VARCHAR(255) | NOT NULL | Password ter-hash |
| `role` | ENUM(`customer`, `merchant`, `admin`) | DEFAULT `customer` | Role akses pengguna |
| `phone` | VARCHAR(20) | NULLABLE | Nomor telepon |
| `remember_token` | VARCHAR(100) | NULLABLE | Token remember me |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 2. `merchant_profiles`
Profil bisnis tambahan untuk user dengan role `merchant`.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID profil merchant |
| `user_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Pemilik akun merchant |
| `business_name` | VARCHAR(255) | NOT NULL | Nama toko/restoran |
| `business_description` | TEXT | NULLABLE | Deskripsi usaha |
| `address` | TEXT | NULLABLE | Alamat pengambilan (pickup) |
| `phone` | VARCHAR(255) | NULLABLE | Kontak bisnis |
| `is_verified` | BOOLEAN | DEFAULT `false` | Status verifikasi oleh admin |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 3. `food_categories`
Kategori makanan surplus.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID kategori |
| `name` | VARCHAR(255) | NOT NULL | Nama kategori (`Bakery`, `Rice & Meals`, `Drinks`, `Snacks`, `Fruits`, `Desserts`) |
| `icon` | VARCHAR(255) | NULLABLE | Identifier ikon Material UI |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 4. `food_listings`
Daftar makanan surplus yang dijual merchant dengan harga diskon dan batas waktu ambil.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID listing makanan |
| `merchant_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Merchant pemilik listing |
| `category_id` | BIGINT UNSIGNED | FK -> `food_categories.id` (CASCADE) | Kategori makanan |
| `name` | VARCHAR(255) | NOT NULL | Nama makanan/paket |
| `description` | TEXT | NULLABLE | Deskripsi produk |
| `original_price` | DECIMAL(10, 2) | NOT NULL | Harga normal |
| `discounted_price` | DECIMAL(10, 2) | NOT NULL | Harga diskon (`<= original_price`) |
| `stock` | INTEGER | DEFAULT `0` | Sisa stok tersedia |
| `image` | VARCHAR(255) | NULLABLE | Path gambar di storage publik |
| `allergen_info` | TEXT | NULLABLE | Informasi alergen |
| `pickup_deadline` | DATETIME | NOT NULL | Batas waktu pickup |
| `is_active` | BOOLEAN | DEFAULT `true` | Status visibilitas listing |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 5. `orders`
Transaksi pickup antara customer dan satu merchant.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID order |
| `order_number` | VARCHAR(255) | UNIQUE, NOT NULL | Nomor order (`SF-YYYYMMDD-XXXXXX`) |
| `customer_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Pembeli |
| `merchant_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Penjual |
| `status` | ENUM(`pending`, `accepted`, `ready`, `picked_up`, `rejected`, `cancelled`) | DEFAULT `pending` | Status pemesanan |
| `total_amount` | DECIMAL(12, 2) | NOT NULL | Total nominal transaksi |
| `payment_method` | ENUM(`qris`, `cod`) | DEFAULT `cod` | Metode pembayaran |
| `payment_status` | ENUM(`unpaid`, `waiting_verification`, `paid`, `pay_at_pickup`) | DEFAULT `pay_at_pickup` | Status pembayaran |
| `payment_proof` | VARCHAR(255) | NULLABLE | Path gambar bukti bayar QRIS |
| `payment_submitted_at` | TIMESTAMP | NULLABLE | Waktu upload bukti bayar |
| `notes` | TEXT | NULLABLE | Catatan pembeli |
| `rejection_reason` | TEXT | NULLABLE | Alasan penolakan merchant |
| `pickup_time` | TIMESTAMP | NULLABLE | Waktu konfirmasi pickup selesai |
| `pickup_code` | VARCHAR(255) | UNIQUE, NULLABLE | Kode unik barcode verifikasi pickup saat order di-ACC |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

Indexes: `(customer_id, status)`, `(merchant_id, status)`.

### 6. `order_items`
Detail item per order (snapshot nama dan harga saat transaksi).

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID item |
| `order_id` | BIGINT UNSIGNED | FK -> `orders.id` (CASCADE) | Order induk |
| `food_listing_id` | BIGINT UNSIGNED | FK -> `food_listings.id` (CASCADE) | Referensi listing makanan |
| `food_name` | VARCHAR(255) | NOT NULL | Snapshot nama makanan |
| `quantity` | INTEGER | NOT NULL | Jumlah unit |
| `unit_price` | DECIMAL(12, 2) | NOT NULL | Snapshot harga satuan |
| `subtotal` | DECIMAL(12, 2) | NOT NULL | `quantity * unit_price` |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 7. `favorites`
Menyimpan makanan dan merchant favorit milik customer.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID favorit |
| `user_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | ID customer |
| `food_listing_id` | BIGINT UNSIGNED | NULLABLE, FK -> `food_listings.id` (CASCADE) | Makanan favorit |
| `merchant_id` | BIGINT UNSIGNED | NULLABLE, FK -> `users.id` (CASCADE) | Merchant favorit |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 8. `merchant_reviews`
Ulasan dan rating bintang (1–5) dari customer untuk merchant.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID ulasan |
| `customer_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Customer pengulas |
| `merchant_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Merchant yang diulas |
| `order_id` | BIGINT UNSIGNED | NULLABLE, FK -> `orders.id` (SET NULL) | Order terkait (opsional) |
| `rating` | TINYINT UNSIGNED | NOT NULL | Rating 1–5 |
| `comment` | TEXT | NULLABLE | Komentar ulasan |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 9. `merchant_reports`
Laporan masalah terhadap merchant dari customer untuk ditinjau Admin.

| Column | Type | Attributes | Description |
|--------|------|------------|-------------|
| `id` | BIGINT UNSIGNED | PK, AUTO_INCREMENT | ID laporan |
| `customer_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Customer pelapor |
| `merchant_id` | BIGINT UNSIGNED | FK -> `users.id` (CASCADE) | Merchant terlapor |
| `reason` | VARCHAR(255) | NOT NULL | Alasan laporan |
| `description` | TEXT | NOT NULL | Detail kronologi laporan |
| `status` | ENUM(`pending`, `reviewed`, `resolved`, `dismissed`) | DEFAULT `pending` | Status investigasi admin |
| `admin_notes` | TEXT | NULLABLE | Catatan keputusan admin |
| `reviewed_by` | BIGINT UNSIGNED | NULLABLE, FK -> `users.id` (SET NULL) | Admin peninjau |
| `reviewed_at` | TIMESTAMP | NULLABLE | Waktu peninjauan |
| `created_at` / `updated_at` | TIMESTAMP | NULLABLE | Timestamp |

### 10. `personal_access_tokens`
Tabel token autentikasi **Laravel Sanctum** untuk session API mobile app.

## Business Rules & Data Integrity

- **Pickup Only**: Tidak ada pengiriman/kurir; `pickup_time` dicatat saat status menjadi `picked_up`.
- **Single-Merchant Order**: Seluruh `order_items` dalam satu `order` harus berasal dari `merchant_id` yang sama.
- **Stock Locking**: Pembuatan order menggunakan `DB::transaction()` dan `lockForUpdate()` pada `food_listings` untuk mencegah stok minus/overselling.
- **Stock Restoration**: Ketika order berstatus `pending` dibatalkan oleh customer (`cancelled`) atau ditolak oleh merchant (`rejected`), stok dikembalikan secara atomik ke `food_listings.stock`.
