class Bento < ApplicationRecord
  IMAGE_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  IMAGE_MAX_BYTES = 15.megabytes

  has_many :daily_menus, dependent: :restrict_with_error

  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [192, 144]
    attachable.variant :large, resize_to_fill: [800, 600]
  end

  enum :bento_type, { japanese: "japanese", western: "western", chinese: "chinese", healthy: "healthy" }, validate: true

  normalizes :name, with: ->(value) { value.strip }

  validates :name, presence: true, length: { maximum: 50 }
  validates :description, length: { maximum: 1000 }
  validates :price, presence: true, numericality: { only_integer: true, in: 0..99_999 }
  validates :display_order, presence: true, numericality: { only_integer: true, in: 0..9_999 }
  validate :image_must_be_allowed_content_type
  validate :image_must_be_within_max_bytes

  private

  def image_must_be_allowed_content_type
    return unless image.attached?

    errors.add(:image, :content_type) unless IMAGE_CONTENT_TYPES.include?(image.content_type)
  end

  def image_must_be_within_max_bytes
    return unless image.attached?

    errors.add(:image, :too_large) if image.byte_size > IMAGE_MAX_BYTES
  end
end
