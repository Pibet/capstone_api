require "test_helper"

# Request test POST /api/v1/rooms/:room_id/room_bookings
# Memastikan status HTTP dan bentuk error contract konsisten.
class RoomBookingsCreateTest < ActionDispatch::IntegrationTest
  def valid_payload(overrides = {})
    {
      room_booking: {
        user_id: users(:student).id,
        start_time: "2026-12-20T09:00:00Z",
        end_time: "2026-12-20T11:00:00Z",
        purpose: "Asistensi capstone"
      }.merge(overrides)
    }
  end

  def json
    JSON.parse(response.body)
  end

  def assert_error_contract(code)
    assert_equal %w[code details message], json["error"].keys.sort
    assert_equal code, json.dig("error", "code")
  end

  test "201 - membuat booking pending dengan payload terserialisasi" do
    assert_difference -> { RoomBooking.count }, 1 do
      post api_v1_room_room_bookings_path(rooms(:lab)), params: valid_payload, as: :json
    end

    assert_response :created
    data = json["data"]
    assert_equal "pending", data["status"]
    assert_match(/\ABK-\d{4}-[0-9A-F]{6}\z/, data["booking_code"])
    assert_equal rooms(:lab).code, data.dig("room", "code")
    assert_not data.key?("email"), "serializer tidak boleh mengekspos email"
  end

  test "422 - validation_failed ketika waktu selesai sebelum waktu mulai" do
    assert_no_difference -> { RoomBooking.count } do
      post api_v1_room_room_bookings_path(rooms(:lab)),
           params: valid_payload(start_time: "2026-12-20T11:00:00Z", end_time: "2026-12-20T09:00:00Z"),
           as: :json
    end

    assert_response :unprocessable_entity
    assert_error_contract "validation_failed"
    assert json.dig("error", "details").key?("end_time")
  end

  test "404 - not_found ketika ruangan tidak ada" do
    post api_v1_room_room_bookings_path(room_id: 999_999), params: valid_payload, as: :json

    assert_response :not_found
    assert_error_contract "not_found"
  end

  test "409 - conflict ketika jadwal beririsan dengan booking approved" do
    assert_no_difference -> { RoomBooking.count } do
      post api_v1_room_room_bookings_path(rooms(:aula)),
           params: valid_payload(start_time: "2026-12-15T10:00:00Z", end_time: "2026-12-15T12:00:00Z"),
           as: :json
    end

    assert_response :conflict
    assert_error_contract "conflict"
    assert_equal "BK-2026-FIX001", json.dig("error", "details", "conflicting_booking_code")
  end

  test "400 - bad_request ketika root key room_booking tidak dikirim" do
    post api_v1_room_room_bookings_path(rooms(:lab)), params: { foo: "bar" }, as: :json

    assert_response :bad_request
    assert_error_contract "bad_request"
  end
end
