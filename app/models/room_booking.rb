class RoomBooking < ApplicationRecord
  STATUSES = %w[pending approved rejected].freeze

  belongs_to :user
  belongs_to :room

  validates :booking_code, presence: true, uniqueness: true
  validates :start_time, :end_time, :purpose, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validate :end_time_must_be_after_start_time

  # Aturan data: definisi "jadwal beririsan" dan "booking aktif" hidup di model,
  # sehingga dipakai ulang oleh service create maupun approve.
  scope :approved, -> { where(status: "approved") }
  scope :pending, -> { where(status: "pending") }
  scope :overlapping, ->(start_time, end_time) { where("start_time < ? AND end_time > ?", end_time, start_time) }

  # Kode acak (bukan COUNT + 1) supaya tidak bentrok saat request bersamaan;
  # keunikan tetap dijaga index unik idx_room_bookings_unique_code.
  def self.generate_code(now = Time.current)
    "BK-#{now.year}-#{SecureRandom.hex(3).upcase}"
  end

  def approve_booking!(simulate_failure: false)
    ActiveRecord::Base.transaction do
      update!(status: "approved")

      room.room_bookings
          .pending
          .where.not(id: id)
          .overlapping(start_time, end_time)
          .update_all(status: "rejected", updated_at: Time.current)

      raise ActiveRecord::Rollback, "Simulasi gagal di tengah transaksi" if simulate_failure

      room.update!(available: false)
    end
  end

  private

  def end_time_must_be_after_start_time
    return if start_time.blank? || end_time.blank?

    if end_time <= start_time
      errors.add(:end_time, "harus lebih akhir dari waktu mulai")
    end
  end
end
