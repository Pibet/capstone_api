module Api
  module V1
    # Controller hanya mengoordinasikan HTTP concern:
    # baca parameter -> panggil use case -> pilih status -> serializer.
    # Kegagalan (404/422/409/400) ditangani ApiErrorHandling.
    class RoomBookingsController < ApplicationController
      # POST /api/v1/rooms/:room_id/room_bookings
      def create
        room = Room.find(params[:room_id])
        booking = RoomBookings::Create.call(room: room, attributes: room_booking_params)

        render json: { data: RoomBookingSerializer.new(booking).as_json }, status: :created
      end

      private

      # Strong parameters tetap di controller (HTTP concern).
      # user_id masih dikirim klien karena autentikasi belum dibuat;
      # nanti diganti current_user saat TP autentikasi.
      def room_booking_params
        params.require(:room_booking).permit(:user_id, :start_time, :end_time, :purpose)
      end
    end
  end
end
