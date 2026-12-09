module Api
  module V1
    class RoomsController < ApplicationController
      before_action :set_room, only: %i[show destroy]

      def index
        rooms = Room.order(:id)
        render json: { data: rooms.map { |room| RoomSerializer.new(room).as_json } }, status: :ok
      end

      def show
        render json: { data: RoomSerializer.new(@room).as_json }, status: :ok
      end

      def create
        room = Room.create!(room_params)
        render json: { data: RoomSerializer.new(room).as_json }, status: :created
      end

      def destroy
        @room.destroy!
        head :no_content
      end

      private

      def set_room
        @room = Room.find(params[:id])
      end

      def room_params
        params.require(:room).permit(:code, :name, :capacity, :available, :description)
      end
    end
  end
end
