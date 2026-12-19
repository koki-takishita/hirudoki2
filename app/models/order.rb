class Order < ApplicationRecord
  belongs_to :user
  belongs_to :daily_menu
  belongs_to :delivery_area
  belongs_to :subscription, optional: true

  has_one :review, dependent: :restrict_with_error

  enum :status, { ordered: "ordered", received: "received", canceled: "canceled" }, validate: true
end
