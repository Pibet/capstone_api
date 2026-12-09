# TP7 — ERD dan Migration Domain Capstone

## 1. Entity Relationship Diagram (ERD)

![ERD Peminjaman Ruang Kampus](./erd-tp7.png)


## 2. Primary Key, Foreign Key, dan Kardinalitas Relasi

| Entitas | Primary Key (PK) | Foreign Key (FK) | Kardinalitas & Penjelasan Relasi |
| :--- | :--- | :--- | :--- |
| **`users`** | `id` (`bigint`) | — | **1 : N terhadap `room_bookings`**. Satu pengguna dapat mengajukan banyak peminjaman ruangan (`has_many :room_bookings`), sedangkan satu data peminjaman hanya dimiliki oleh satu pengguna (`belongs_to :user`). |
| **`rooms`** | `id` (`bigint`) | — | **1 : N terhadap `room_bookings`**. Satu ruangan dapat digunakan dalam banyak jadwal peminjaman (`has_many :room_bookings`), sedangkan satu data peminjaman hanya merujuk pada satu ruangan (`belongs_to :room`). |
| **`room_bookings`** | `id` (`bigint`) | `user_id` → `users(id)`<br>`room_id` → `rooms(id)` | **Entitas penghubung (associative entity)** untuk relasi **M : N (*Many-to-Many*)** antara `users` dan `rooms` (`has_many :through`), sekaligus menyimpan atribut transaksi (`booking_code`, `start_time`, `end_time`, `purpose`, `status`). |

### Pemilihan Association Active Record
- **`User`**: `has_many :room_bookings, dependent: :destroy` dan `has_many :rooms, through: :room_bookings` — jika akun pengguna dihapus, riwayat peminjamannya ikut dibersihkan agar tidak meninggalkan *orphan record*.
- **`Room`**: `has_many :room_bookings, dependent: :restrict_with_error` dan `has_many :users, through: :room_bookings` — ruangan tidak boleh dihapus jika masih memiliki riwayat/jadwal peminjaman demi menjaga jejak audit.
- **`RoomBooking`**: `belongs_to :user` dan `belongs_to :room` — memvalidasi keberadaan parent secara otomatis sebelum penyimpanan.

## 3. Keputusan Constraint & Index Database

1. **`NOT NULL` Constraint (`null: false`):** Diterapkan pada kolom wajib (`users.name`, `users.email`, `rooms.code`, `rooms.name`, `rooms.capacity`, `room_bookings.user_id`, `room_bookings.room_id`, `room_bookings.booking_code`, `room_bookings.start_time`, `room_bookings.end_time`, `room_bookings.purpose`) untuk menjamin integritas data minimal di level PostgreSQL meskipun request melewati validasi aplikasi.
2. **`FOREIGN KEY` Constraint (`foreign_key: true`):** Diterapkan pada `room_bookings.user_id` dan `room_bookings.room_id` untuk mencegah *orphan record* (peminjaman yang merujuk ke pengguna atau ruangan yang tidak terdaftar di database).
3. **`UNIQUE` Constraint (`unique: true`):**
   - `users.email`: Mencegah satu alamat email mendaftarkan akun ganda saat terjadi *concurrent request*.
   - `rooms.code` & `room_bookings.booking_code`: Menjamin kode ruangan (misalnya `LAB-03`) dan kode bukti reservasi bersifat unik secara atomik di tingkat database.
4. **`CHECK` Constraint:** Memastikan `rooms.capacity > 0` dan `room_bookings.end_time > start_time` agar tidak ada data ruangan berkapasitas nol/negatif maupun jadwal peminjaman yang waktu selesainya mendahului waktu mulai.
5. **Composite `INDEX` (`[:room_id, :status, :start_time]`):** Dipilih karena pola query utama fitur peminjaman adalah memfilter jadwal aktif (`status = 'approved'`) pada ruangan tertentu (`room_id`) lalu mengecek irisan waktu (`start_time`). Index komposit ini mempercepat pengecekan bentrok jadwal tanpa melakukan *full table scan*.

## 4. Operasi yang Memerlukan Database Transaction

Operasi **persetujuan peminjaman ruangan (*approve booking*)** memerlukan *database transaction* (`ActiveRecord::Base.transaction`) karena melibatkan dua penulisan data yang wajib bersifat *all-or-nothing*. Saat admin menyetujui satu pengajuan pada tabel `room_bookings`, sistem harus: (1) mengubah `status` pengajuan tersebut menjadi `'approved'`, dan (2) mengubah `status` pengajuan lain yang masih `'pending'` pada ruangan dan rentang waktu yang beririsan menjadi `'rejected'`. Tanpa *transaction*, kegagalan server di tengah proses dapat menyebabkan dua jadwal bentrok sama-sama berstatus `'approved'` (*double booking*), atau pengajuan lain terlanjur ditolak padahal pengajuan utama batal disetujui. Dengan *transaction*, kedua perubahan disimpan permanen (`COMMIT`) hanya jika seluruhnya berhasil, atau dibatalkan total (`ROLLBACK`) bila terjadi galat.