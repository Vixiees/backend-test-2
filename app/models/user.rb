class User < ApplicationRecord
  has_many :reservations, dependent: :destroy
  has_many :rooms, through: :reservations


  validates :name, presence: true, length: { maximum: 100 }
  validates :department, presence: true, length: { maximum: 100 }
  validates :max_capacity_allowed, presence: true, numericality: { greater_than: 0 }
  validates :email, presence: true, \
    format: { with: URI::MailTo::EMAIL_REGEXP, \
    message: "must be a valid email address" }
end
