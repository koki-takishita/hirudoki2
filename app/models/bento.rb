class Bento < ApplicationRecord
  has_many :daily_menus, dependent: :restrict_with_error

  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [192, 144]
    attachable.variant :large, resize_to_fill: [800, 600]
  end

  enum :bento_type, { japanese: "japanese", western: "western", chinese: "chinese", healthy: "healthy" }, validate: true
end
