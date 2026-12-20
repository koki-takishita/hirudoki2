class DeliveryArea < ApplicationRecord
  has_many :orders, dependent: :restrict_with_error
  has_many :subscriptions, dependent: :restrict_with_error

  normalizes :name, with: ->(value) { value.strip }
  normalizes :postal_code, with: ->(value) { value.strip }

  validates :name, presence: true, length: { maximum: 50 }
  validates :postal_code, presence: true, uniqueness: true, format: { with: /\A\d{7}\z/ }

  scope :active, -> { where(active: true) }
end
