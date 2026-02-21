class Room < ApplicationRecord
  has_many :reservations, dependent: :destroy
  has_many :users, through: :reservations

  validates :name, presence: true, length: { maximum: 100 }
  validates :capacity, presence: true, numericality: { greater_than: 0 }
  validates :has_projector, inclusion: { in: [true, false] }
  validates :has_video_conference, inclusion: { in: [true, false] }
  validates :floor, presence: true, numericality: { greater_than: 0 }
end
