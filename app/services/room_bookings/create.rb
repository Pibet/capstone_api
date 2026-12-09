module RoomBookings
  # Use case "ajukan peminjaman ruangan".
  # Berisi aturan bisnis lintas model (Room + RoomBooking) dan bisa diuji
  # tanpa HTTP request. Tidak tahu apa pun soal params, status HTTP, atau JSON.
  class Create
    def self.call(...)
      new(...).call
    end

    def initialize(room:, attributes:)
      @room = room
      @attributes = attributes
    end

    def call
      booking = @room.room_bookings.new(@attributes)
      booking.booking_code = RoomBooking.generate_code

      booking.validate!            # -> ActiveRecord::RecordInvalid (422)
      ensure_room_available!       # -> ConflictError (409)
      ensure_no_schedule_conflict!(booking)

      booking.save!
      booking
    end

    private

    def ensure_room_available!
      return if @room.available?

      raise ConflictError.new("Ruangan sedang tidak tersedia untuk dipinjam")
    end

    def ensure_no_schedule_conflict!(booking)
      conflict = @room.room_bookings.approved.overlapping(booking.start_time, booking.end_time).first
      return if conflict.nil?

      raise ConflictError.new(
        "Jadwal bentrok dengan peminjaman yang sudah disetujui",
        details: {
          start_time: [ "beririsan dengan jadwal yang sudah disetujui" ],
          conflicting_booking_code: conflict.booking_code
        }
      )
    end
  end
end
