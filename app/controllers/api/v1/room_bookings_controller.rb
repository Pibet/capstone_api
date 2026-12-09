module Api
  module V1
    # VERSI SEBELUM REFACTOR (baseline TP9) — sengaja dibiarkan "fat controller"
    # untuk diaudit: aturan bisnis, query, generator kode, dan format JSON
    # semuanya bercampur di dalam action.
    class RoomBookingsController < ApplicationController
      def create
        room = Room.find_by(id: params[:room_id])
        if room.nil?
          return render json: { message: "Room not found" }, status: :not_found
        end

        unless room.available
          return render json: { error: "Ruangan tidak tersedia" }, status: :unprocessable_entity
        end

        start_time = Time.zone.parse(params[:room_booking][:start_time].to_s)
        end_time = Time.zone.parse(params[:room_booking][:end_time].to_s)

        bentrok = RoomBooking.where(room_id: room.id, status: "approved")
                             .where("start_time < ? AND end_time > ?", end_time, start_time)
                             .exists?
        if bentrok
          return render json: { error: "Jadwal bentrok" }, status: :bad_request
        end

        booking = RoomBooking.new(room_booking_params)
        booking.room = room
        booking.status = "pending"
        booking.booking_code = "BK-#{Time.current.year}-#{format('%03d', RoomBooking.count + 1)}"

        if booking.save
          render json: {
            id: booking.id,
            booking_code: booking.booking_code,
            room: room.name,
            user: booking.user.name,
            email: booking.user.email,
            start_time: booking.start_time,
            end_time: booking.end_time,
            purpose: booking.purpose,
            status: booking.status
          }, status: :created
        else
          render json: { errors: booking.errors.full_messages }, status: :unprocessable_entity
        end
      end

      private

      def room_booking_params
        params.require(:room_booking).permit(:user_id, :start_time, :end_time, :purpose)
      end
    end
  end
end
