# TP9 — Alur Backend, Separation of Concerns, dan Error Contract

Endpoint yang diaudit: **`POST /api/v1/rooms/:room_id/room_bookings`** (mengajukan peminjaman ruangan).

## 1. Alur request → response (setelah refactor)

```mermaid
sequenceDiagram
    participant C as Klien (Next.js / Postman)
    participant R as Route (config/routes.rb)
    participant Ctl as RoomBookingsController#create
    participant S as RoomBookings::Create (service)
    participant M as RoomBooking / Room (model)
    participant Ser as RoomBookingSerializer
    participant E as ApiErrorHandling

    C->>R: POST /api/v1/rooms/:room_id/room_bookings
    R->>Ctl: rooms/:room_id → room_bookings#create
    Ctl->>M: Room.find(room_id)
    M-->>E: RecordNotFound → 404 not_found
    Ctl->>S: call(room, room_booking_params)
    S->>M: validate! (validasi data)
    M-->>E: RecordInvalid → 422 validation_failed
    S->>M: room.available? + approved.overlapping(...)
    S-->>E: ConflictError → 409 conflict
    S->>M: save!
    S-->>Ctl: booking
    Ctl->>Ser: as_json
    Ctl-->>C: 201 { data: {...} }
    E-->>C: { error: { code, message, details } }
```

| Komponen | Input | Output | Tanggung jawab |
|---|---|---|---|
| Route | HTTP verb + path | controller#action + `room_id` | Memilih handler |
| Controller | `params` | status HTTP + JSON | Strong params, mencari Room, memanggil use case, memilih status |
| Service `RoomBookings::Create` | `room`, atribut | `RoomBooking` tersimpan / exception | Aturan bisnis: ruangan harus tersedia, tidak boleh bentrok dengan booking approved, membuat kode booking |
| Model `RoomBooking` | atribut | valid/invalid, scope query | Validasi data, relasi, scope `approved` / `overlapping`, `generate_code` |
| Serializer | `RoomBooking` | Hash JSON | Bentuk respons (tanpa email) |
| Error handler | exception | `{ error: { code, message, details } }` | Memetakan kegagalan ke status HTTP |

## 2. Audit sebelum refactor (commit `e8da53c`)

| # | Kode di controller (sebelum) | Jenis concern | Seharusnya di | Masalah |
|---|---|---|---|---|
| 1 | Query `where(status: "approved").where("start_time < ? AND end_time > ?")` | Domain rule | Service + scope model | Aturan bentrok tidak bisa diuji tanpa HTTP; query diduplikasi dengan `approve_booking!` |
| 2 | `"BK-#{year}-#{RoomBooking.count + 1}"` | Data rule | Model (`generate_code`) | `COUNT + 1` bisa duplikat saat request bersamaan |
| 3 | Cek `room.available` | Domain rule | Service | Proses bisnis berada di layer HTTP |
| 4 | Hash JSON ditulis manual + `email` | Presentation | Serializer | Bentuk tidak konsisten, data pribadi bocor |
| 5 | `{message}`, `{error}`, `{errors}`; bentrok = 400 | Error handling | `ApiErrorHandling` | Tiga format error berbeda, status salah makna |

## 3. Error contract

```json
{ "error": { "code": "validation_failed", "message": "Data tidak valid", "details": { "end_time": ["harus lebih akhir dari waktu mulai"] } } }
```

| Kasus | Status | `error.code` |
|---|---|---|
| Sukses create | 201 | — (`data`) |
| Parameter root tidak dikirim | 400 | `bad_request` |
| Validasi gagal | 422 | `validation_failed` |
| Ruangan tidak ada | 404 | `not_found` |
| Jadwal bentrok / ruangan tidak tersedia | 409 | `conflict` |

## 4. Pengujian

- `test/integration/room_bookings_create_test.rb` — request test 201/422/404/409/400.
- `test/services/room_bookings/create_test.rb` — aturan domain tanpa HTTP.

Jalankan: `bin/rails test`
