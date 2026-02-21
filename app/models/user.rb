class User < ApplicationRecord
  has_many :reservations, dependent: :destroy
  has_many :rooms, through: :reservations

  validates :name, presence: true, length: { maximum: 100 }
  validates :department, presence: true, length: { maximum: 100 }
  validates :max_capacity_allowed, presence: true, \
    numericality: { greater_than: 0 }
  validates :email, presence: true, uniqueness: true, \
    format: { with: URI::MailTo::EMAIL_REGEXP, \
    message: "must be a valid email address" }

  def active_reservations_count
    reservations.active_and_future.count
  end

  def can_book_room?(room)
    is_admin? || room.capacity <= max_capacity_allowed
  end

  def at_reservation_limit?
    !is_admin? && active_reservations_count >= \
      Reservation::MAX_ACTIVE_RESERVATIONS
  end
end

