# API Documentation

Dokumentasi lengkap REST API **SaveFood** (Laravel 13 + Sanctum).

- **Base URL (Android Emulator):** `http://10.0.2.2:8000/api`
- **Base URL (Localhost / Laragon):** `http://localhost/restAPI%20savefood/public/api`
- **Authentication:** Bearer Token (`Authorization: Bearer <token>`)
- **Required Header:** `Accept: application/json`

---

## 1. Authentication

| Method | Endpoint | Auth | Role | Description |
|--------|----------|------|------|-------------|
| `POST` | `/api/register` | Public | - | Registrasi `customer` atau `merchant` |
| `POST` | `/api/login` | Public | - | Login dan dapatkan Sanctum token |
| `POST` | `/api/logout` | Bearer | Any | Hapus access token aktif |
| `GET` | `/api/user` | Bearer | Any | Ambil profil user yang sedang login |
| `PUT` | `/api/user/profile` | Bearer | Any | Perbarui nama dan nomor telepon user |

### `POST /api/register`
```json
{
  "name": "Rafi Bakery",
  "email": "merchant@example.com",
  "password": "password123",
  "password_confirmation": "password123",
  "phone": "08123456789",
  "role": "merchant",
  "business_name": "Rafi Bakery & Cafe",
  "business_description": "Fresh bakery every morning",
  "address": "Jl. Merdeka No. 10, Jakarta"
}
```
> Untuk `role: "customer"`, field `business_name`, `business_description`, dan `address` tidak diperlukan.

---

## 2. Public Food Catalog

| Method | Endpoint | Query Params | Description |
|--------|----------|--------------|-------------|
| `GET` | `/api/categories` | - | Daftar kategori beserta jumlah listing tersedia |
| `GET` | `/api/foods` | `search`, `category_id`, `page` | Daftar makanan aktif (`is_active = true`, `stock > 0`, belum expired) |
| `GET` | `/api/foods/featured` | - | Maksimal 10 makanan dengan persentase diskon terbesar |
| `GET` | `/api/foods/{id}` | - | Detail lengkap makanan termasuk `discount_percentage` dan `is_expired` |
| `GET` | `/api/merchants/{id}` | - | Profil publik merchant, rating rata-rata, daftar makanan aktif, dan ulasan |
| `GET` | `/api/merchants/{id}/reviews` | - | Daftar ulasan untuk merchant tertentu |

---

## 3. Customer (`role:customer`)

Semua endpoint membutuhkan `Authorization: Bearer <token>` dengan role `customer`.

| Method | Endpoint | Description |
|--------|----------|-------------|
| `POST` | `/api/customer/orders` | Membuat order baru dengan `payment_method` (`qris` / `cod`) |
| `GET` | `/api/customer/orders` | Daftar order milik customer (filter opsional `?status=`) |
| `GET` | `/api/customer/orders/{id}` | Detail satu order milik customer (termasuk `pickup_code` setelah ACC) |
| `POST` | `/api/customer/orders/{id}/payment-proof` | Upload foto bukti pembayaran QRIS (multipart `payment_proof`) |
| `PATCH` | `/api/customer/orders/{id}/cancel` | Membatalkan order berstatus `pending` & mengembalikan stok |
| `GET` | `/api/customer/favorites` | Daftar makanan & merchant favorit |
| `POST` | `/api/customer/favorites/foods/{foodId}` | Toggle favorit makanan |
| `POST` | `/api/customer/favorites/merchants/{merchantId}` | Toggle favorit merchant |
| `POST` | `/api/customer/merchants/{id}/reviews` | Kirim ulasan & rating (1–5) untuk merchant |
| `POST` | `/api/customer/merchants/{id}/reports` | Laporkan merchant (`reason`, `description`) ke Admin |

### `POST /api/customer/orders`
```json
{
  "items": [
    {
      "food_listing_id": 1,
      "quantity": 2
    }
  ],
  "payment_method": "qris",
  "notes": "Ambil jam 4 sore"
}
```

---

## 4. Merchant Management (`role:merchant`)

Semua endpoint membutuhkan `Authorization: Bearer <token>` dengan role `merchant`.

### Profile & Dashboard
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/api/merchant/dashboard` | Statistik listing (`active_listings`, `total_listings`, `expired_listings`, `out_of_stock`) & profil |
| `GET` | `/api/merchant/profile` | Ambil profil merchant |
| `PUT` | `/api/merchant/profile` | Perbarui data user & profil bisnis |

### Food Listings CRUD
| Method | Endpoint | Content-Type | Description |
|--------|----------|--------------|-------------|
| `GET` | `/api/merchant/foods` | JSON | Daftar listing milik merchant (filter opsional `?status=active\|expired\|out_of_stock\|inactive`) |
| `POST` | `/api/merchant/foods` | Multipart/JSON | Tambah listing makanan baru (`image` max 2MB jpeg/png/jpg) |
| `GET` | `/api/merchant/foods/{id}` | JSON | Detail listing milik merchant |
| `POST` | `/api/merchant/foods/{id}` | Multipart/JSON | Update listing makanan (pakai `POST` agar mendukung upload gambar multipart) |
| `PATCH` | `/api/merchant/foods/{id}/toggle` | JSON | Toggle aktif/nonaktif listing |
| `DELETE` | `/api/merchant/foods/{id}` | JSON | Hapus listing dan gambar terkait |

### Merchant Orders & Reviews
| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/api/merchant/orders` | Daftar order masuk (filter opsional `?status=`) |
| `GET` | `/api/merchant/orders/{id}` | Detail satu order masuk |
| `PATCH` | `/api/merchant/orders/{id}/status` | Update status: `accepted`, `ready`, `picked_up`, atau `rejected` |
| `GET` | `/api/merchant/reviews` | Daftar ulasan & rata-rata rating dari customer |

#### Valid Order Status Transitions
- `pending` -> `accepted` atau `rejected` (`rejection_reason` wajib jika `rejected`; stok dikembalikan)
- `accepted` -> `ready`
- `ready` -> `picked_up` (`pickup_time` diisi otomatis)

---

## 5. Admin Console (`role:admin`)

Semua endpoint membutuhkan `Authorization: Bearer <token>` dengan role `admin`.

| Method | Endpoint | Query / Body | Description |
|--------|----------|--------------|-------------|
| `GET` | `/api/admin/dashboard` | - | Statistik keseluruhan platform (users, merchants, listings, orders, revenue) |
| `GET` | `/api/admin/users` | `?role=&search=` | Daftar seluruh user (paginated) |
| `DELETE` | `/api/admin/users/{id}` | - | Hapus user non-admin (tidak bisa hapus diri sendiri/admin lain) |
| `GET` | `/api/admin/merchants` | `?verified=0\|1` | Daftar merchant beserta profil dan jumlah listing |
| `PATCH` | `/api/admin/merchants/{id}/verify` | `{"is_verified": true}` (opsional, toggle jika kosong) | Verifikasi atau cabut verifikasi merchant |
| `GET` | `/api/admin/foods` | `?search=&is_active=0\|1` | Daftar seluruh listing makanan lintas merchant |
| `PATCH` | `/api/admin/foods/{id}/toggle` | - | Moderasi: sembunyikan/aktifkan listing |
| `DELETE` | `/api/admin/foods/{id}` | - | Moderasi: hapus permanen listing |
| `GET` | `/api/admin/orders` | `?status=` | Pantau seluruh order platform |
| `GET` | `/api/admin/reports` | `?status=` | Daftar laporan merchant beserta identitas customer pelapor & merchant terlapor |
| `PATCH` | `/api/admin/reports/{id}` | `{"status":"resolved","admin_notes":"..."}` | Perbarui keputusan review admin atas laporan merchant |

---

## Standard Error Codes

| Status | Meaning |
|--------|---------|
| `401` | Unauthenticated (token tidak ada atau tidak valid) |
| `403` | Forbidden (role user tidak berhak mengakses endpoint tersebut) |
| `404` | Not Found (resource tidak ditemukan atau bukan milik user tersebut) |
| `422` | Validation Error / Business Rule Violation (stok kurang, kadaluarsa, transisi status invalid) |
