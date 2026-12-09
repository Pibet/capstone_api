require "test_helper"

# Aturan domain diuji langsung tanpa HTTP request.
class RoomBookings::CreateTest < ActiveSupport::TestCase
  def attrs(overrides = {})
    {
      user_id: users(:student).id,
      start_time: Time.zone.parse("2026-12-20 09:00"),
      end_time: Time.zone.parse("2026-12-20 11:00"),
      purpose: "Uji service"
    }.merge(overrides)
  end

  test "membuat booking pending dengan kode otomatis" do
    booking = RoomBookings::Create.call(room: rooms(:lab), attributes: attrs)

    assert booking.persisted?
    assert_equal "pending", booking.status
    assert booking.booking_code.start_with?("BK-")
  end

  test "jadwal yang hanya bersentuhan (berakhir tepat saat booking lain mulai) tidak dianggap bentrok" do
    booking = RoomBookings::Create.call(
      room: rooms(:aula),
      attributes: attrs(start_time: Time.zone.parse("2026-12-15 11:00"), end_time: Time.zone.parse("2026-12-15 12:00"))
    )

    assert booking.persisted?
  end

  test "melempar ConflictError jika beririsan dengan booking approved" do
    assert_raises(ConflictError) do
      RoomBookings::Create.call(
        room: rooms(:aula),
        attributes: attrs(start_time: Time.zone.parse("2026-12-15 10:00"), end_time: Time.zone.parse("2026-12-15 12:00"))
      )
    end
  end

  test "melempar ConflictError jika ruangan tidak tersedia" do
    assert_raises(ConflictError) { RoomBookings::Create.call(room: rooms(:closed), attributes: attrs) }
  end

  test "melempar RecordInvalid jika data tidak valid" do
    assert_raises(ActiveRecord::RecordInvalid) do
      RoomBookings::Create.call(room: rooms(:lab), attributes: attrs(purpose: ""))
    end
  end
end
