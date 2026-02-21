class Reservation < ApplicationRecord
  belongs_to :room
  belongs_to :user

  enum :recurring, { daily: 'daily', weekly: 'weekly' }

  MAX_DURATION_HOURS = 4
  BUSINESS_START_HOUR = 9
  BUSINESS_END_HOUR = 18
  MAX_ACTIVE_RESERVATIONS = 3
  CANCELLATION_ADVANCE_MINUTES = 60

  validates :room, presence: true
  validates :user, presence: true
  validates :title, length: { maximum: 100 }
  validates :starts_at, presence: true
  validates :ends_at, presence: true

  validate :ends_after_starts
  validate :no_overlapping_active_reservations
  validate :maximum_duration
  validate :within_business_hours
  validate :active_reservation_limit
  validate :advance_cancellation
  validate :validate_recurring

  scope :active, -> { where(cancelled_at: nil) }
  scope :future, -> { where("starts_at > ?", Time.current) }
  scope :by_room, ->(room_id) { where(room_id: room_id) }
  scope :active_and_future, -> { active.future }

  private

  def ends_after_starts
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, "must be after starts_at") if starts_at >= ends_at
  end

  def no_overlapping_active_reservations
    return unless starts_at && ends_at && room_id

    overlapping = self.class.by_room(room_id).active \
      .where("starts_at < ? AND ? < ends_at", ends_at, starts_at) \
      .where.not(id: id)

    if overlapping.exists?
      errors.add(:base, \
        "Reservation overlaps with an existing active reservation")
    end
  end

  def maximum_duration
    return if starts_at.blank? || ends_at.blank?

    if (ends_at - starts_at) > MAX_DURATION_HOURS.hours
      errors.add(:ends_at, \
        "Reservation cannot be longer than #{MAX_DURATION_HOURS} hours")
    end
  end

  def within_business_hours
    return if starts_at.blank? || ends_at.blank?

    if starts_at.to_date != ends_at.to_date
      errors.add(:base, "Reservation must be within the same day")
      return
    end

    unless starts_at.wday.between?(1, 5)
      errors.add(:base, "Reservations can only be made Monday to Friday")
      return
    end

    business_start = starts_at.beginning_of_day + BUSINESS_START_HOUR.hours
    business_end = starts_at.beginning_of_day + BUSINESS_END_HOUR.hours

    unless starts_at >= business_start && ends_at <= business_end
      errors.add(:base, \
        "Reservations must be between " \
        "#{BUSINESS_START_HOUR}:00 and #{BUSINESS_END_HOUR}:00")
    end
  end

  def active_reservation_limit
    return if user&.is_admin?
    return if user.blank?

    active_count = user.reservations.active_and_future.count

    if active_count >= MAX_ACTIVE_RESERVATIONS
      errors.add(:base, \
        "You cannot have more than #{MAX_ACTIVE_RESERVATIONS} " \
        "active reservations")
    end
  end

  def advance_cancellation
    return unless cancelled_at_changed? && cancelled_at.present?
    return if user&.is_admin?
    return if starts_at.blank?

    time_until_start = starts_at - cancelled_at

    if time_until_start < CANCELLATION_ADVANCE_MINUTES.minutes
      errors.add(:cancelled_at, \
        "Reservation must be cancelled at least " \
        "#{CANCELLATION_ADVANCE_MINUTES} minutes before start time")
    end
  end

  def validate_recurring
    return if recurring.blank?

    errors.add(:recurring_until, "must be present") and return \
      if recurring_until.blank?

    if recurring_until < ends_at.to_date
      errors.add(:recurring_until, "must be after start date")
    end
  end
end
