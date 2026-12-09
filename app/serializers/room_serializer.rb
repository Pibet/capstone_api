class RoomSerializer
  def initialize(room)
    @room = room
  end

  def as_json(*)
    {
      id: @room.id,
      code: @room.code,
      name: @room.name,
      capacity: @room.capacity,
      available: @room.available,
      description: @room.description
    }
  end
end
