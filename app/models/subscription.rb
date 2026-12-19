class Subscription < ApplicationRecord
  belongs_to :user
  belongs_to :delivery_area

  has_many :orders, dependent: :restrict_with_error

  enum :bento_type, { japanese: "japanese", western: "western", chinese: "chinese", healthy: "healthy" }, validate: true
end
