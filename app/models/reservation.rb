class Reservation < ApplicationRecord
  belongs_to :room
  belongs_to :user

  enum recurring: { daily: 'daily', weekly: 'weekly' }

  validates :room, presence: true
  validates :user, presence: true
  validates :title, length: { maximum: 100 }
  validates :starts_at, presence: true
  validates :ends_at, presence: true
  validates :recurring_until, presence: true
  validates :cancelled_at, presence: true

  validate :ends_after_starts
  validate :no_overlapping_active_reservations
  validate :maximum_duration
  validate :within_business_hours
  validate :active_reservation_limit
  validate :advance_cancellation
  validate :validate_recurring

  private

  def ends_after_starts
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, "must be after starts_at") if starts_at >= ends_at
  end

  def no_overlapping_active_reservations
    return unless starts_at && ends_at && room_id

    overlapping = Reservation.where(room_id: room_id)
      .where(cancelled_at: nil)
      .where.not(id: id)
      .where("starts_at < ? AND ? < ends_at", ends_at, starts_at)

    errors.add(:base, "Reservation overlaps with an existing active reservation") if overlapping.exists?
  end

  def maximum_duration
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, "Reservation cannot be longer than 4 hours") if (ends_at - starts_at) > 4.hours
  end

  def within_business_hours
    return if starts_at.blank? || ends_at.blank?

    errors.add(:base, "Reservation must be within the same day") \
      and return if starts_at.to_date != ends_at.to_date

    errors.add(:base, "Reservations can only be made Monday to Friday") \
      and return unless starts_at.wday.between?(1, 5)

    business_start = starts_at.beginning_of_day + 9.hours
    business_end = starts_at.beginning_of_day + 18.hours

    errors.add(:base, "Reservations must be between 9:00 and 18:00") \
      unless starts_at >= business_start && ends_at <= business_end
  end

  def active_reservation_limit
    return if user&.is_admin?
    return if user.blank?

    active_count = user.reservations.where(cancelled_at: nil) \
      .where("starts_at > ?", Time.current).count

    if active_count >= 3
      errors.add(:base, "You cannot have more than 3 active reservations")
    end
  end

  def advance_cancellation
    return unless cancelled_at_changed? && cancelled_at.present?
    return if user&.is_admin?
    return if starts_at.blank?

    time_until_start = starts_at - cancelled_at

    if time_until_start < 60.minutes
      errors.add(:cancelled_at, "Reservation must be cancelled at least 60 " \
        "minutes before start time")
    end
  end

  def validate_recurring
    errors.add(:recurring_until, "must be after start date") \
      if recurring_until < ends_.to_date
  end
end
