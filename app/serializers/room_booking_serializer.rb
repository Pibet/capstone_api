# Satu-satunya tempat yang menentukan bentuk JSON RoomBooking.
# Hanya membentuk representasi — tidak menjalankan proses bisnis,
# dan tidak mengekspos data pribadi seperti email pengguna.
class RoomBookingSerializer
  def initialize(booking)
    @booking = booking
  end

  def as_json(*)
    {
      id: @booking.id,
      booking_code: @booking.booking_code,
      status: @booking.status,
      purpose: @booking.purpose,
      start_time: @booking.start_time&.iso8601,
      end_time: @booking.end_time&.iso8601,
      user_id: @booking.user_id,
      room: {
        id: @booking.room.id,
        code: @booking.room.code,
        name: @booking.room.name
      },
      created_at: @booking.created_at&.iso8601
    }
  end
end
