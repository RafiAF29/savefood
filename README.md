# SaveFood

**Save Food, Save Future.**

SaveFood adalah aplikasi mobile **Food Rescue Marketplace** berbasis Flutter & Dart yang menghubungkan pelaku usaha kuliner (restoran, bakery, kafe, UMKM) dengan pelanggan untuk menjual makanan berlebih (*surplus food*) dengan harga diskon sebelum melewati batas waktu konsumsi.

Model transaksi aplikasi ini adalah **Pickup Only** — pelanggan memesan lewat aplikasi lalu mengambil langsung pesanan ke lokasi merchant.

---

## Key Features

### Customer
- Registrasi & autentikasi Sanctum dengan auto-login
- Halaman beranda berisi kategori makanan & penawaran unggulan (*featured deals*)
- Katalog makanan dengan pencarian nama, filter kategori, persentase diskon, dan hitung mundur batas waktu pickup
- Detail makanan (informasi alergen, alamat pickup, stok real-time) & checkout
- Pelacakan status order (`Pending -> Accepted -> Ready for Pickup -> Picked Up`) dan pembatalan order saat masih `Pending`

### Merchant
- Dashboard ringkasan listing (Active, Total, Expired, Out of Stock)
- Manajemen menu surplus (Tambah, Edit, Upload Foto, Toggle Aktif/Nonaktif, Hapus)
- Manajemen pesanan masuk (`Accept`, `Reject` dengan alasan, `Mark as Ready`, `Confirm Pickup`)
- Pengaturan profil bisnis & badge verifikasi

### Admin
- Dashboard statistik platform (total pengguna, merchant terverifikasi/pending, listing aktif, total transaksi & volume penjualan)
- Verifikasi & pencabutan verifikasi akun merchant
- Moderasi listing makanan (pencarian, sembunyikan/tampilkan, hapus)
- Manajemen user lintas role

---

## Technology Stack

| Layer | Technology | Repository |
|-------|-----------|------------|
| Mobile App | Flutter & Dart (Material 3, Plus Jakarta Sans) | [RafiAF29/savefood](https://github.com/RafiAF29/savefood) |
| REST API | Laravel 13 + Sanctum (PHP 8.3) | [RafiAF29/restAPI-savefood](https://github.com/RafiAF29/restAPI-savefood) |
| Database | MySQL 8.x (via Laragon) | - |

---

## Project Structure

```text
savefood/
├── lib/
│   ├── core/
│   │   ├── constants/        (app_colors.dart, app_strings.dart, api_constants.dart)
│   │   ├── network/          (api_client.dart, token_storage.dart)
│   │   └── theme/            (app_theme.dart, app_typography.dart)
│   ├── shared/
│   │   ├── models/           (user_model.dart, food_model.dart, order_model.dart)
│   │   └── widgets/          (sf_button.dart, sf_text_field.dart, food_card.dart)
│   ├── features/
│   │   ├── splash/           (splash_screen.dart)
│   │   ├── onboarding/       (onboarding_screen.dart)
│   │   ├── authentication/   (auth_service.dart, login_screen.dart, register_screen.dart)
│   │   ├── customer/         (customer_main_screen.dart, customer_home_screen.dart)
│   │   ├── food/             (food_service.dart, food_catalog_screen.dart, food_detail_screen.dart)
│   │   ├── order/            (order_service.dart, checkout_screen.dart, order_history_screen.dart, order_detail_screen.dart)
│   │   ├── merchant/         (merchant_main_screen.dart, merchant_dashboard_screen.dart, merchant_food_form_screen.dart, merchant_profile_screen.dart)
│   │   └── admin/            (admin_main_screen.dart, admin_dashboard_screen.dart, admin_merchants_screen.dart, admin_foods_screen.dart, admin_users_screen.dart)
│   └── main.dart
├── test/
│   ├── models_test.dart
│   └── widget_test.dart
├── docs/
│   ├── api-documentation/    (README.md)
│   └── database-design/      (README.md)
└── pubspec.yaml
```

---

## Getting Started

### 1. Backend Setup (Laravel REST API)
Pastikan repository backend (`restAPI-savefood`) sudah berjalan bersama MySQL (mis. melalui Laragon):

```bash
cd "c:\laragon\www\restAPI savefood"
composer install
cp .env.example .env
php artisan key:generate
# Sesuaikan DB_DATABASE=savefood pada .env
php artisan migrate --seed
php artisan storage:link
php artisan serve
```

### 2. Mobile App Setup (Flutter)
Konfigurasikan URL API pada [api_constants.dart](lib/core/constants/api_constants.dart) (default `http://10.0.2.2:8000/api` untuk Android Emulator):

```bash
flutter pub get
flutter run
```

### 3. Demo Accounts (dari `DatabaseSeeder`)

| Role | Email | Password |
|------|-------|----------|
| Admin | `admin@savefood.com` | `password123` |
| Merchant 1 | `merchant@savefood.com` | `password123` |
| Merchant 2 | `merchant2@savefood.com` | `password123` |
| Customer | `customer@savefood.com` | `password123` |

---

## Documentation

- [API Documentation](docs/api-documentation/README.md)
- [Database Design](docs/database-design/README.md)

---

## Testing

Jalankan analisis statis dan seluruh unit/widget test Flutter:

```bash
flutter analyze
flutter test
```

Jalankan feature test suite backend Laravel (menggunakan SQLite `:memory:`):

```bash
php artisan test
```

---

## Author

- **RafiAF29**

## License

This project is created for educational purposes.
