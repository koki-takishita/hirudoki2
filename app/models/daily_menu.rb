class DailyMenu < ApplicationRecord
  belongs_to :bento

  has_many :orders, dependent: :restrict_with_error

  validates :served_on, presence: true
  validates :bento, uniqueness: { scope: :served_on }
  validates :capacity, numericality: { only_integer: true, in: 0..999 }
  validate :bento_type_must_be_unique_on_served_on
  validate :bento_must_be_on_sale, if: :bento_id_changed?

  def selectable_bentos
    Bento.where(on_sale: true).or(Bento.where(id: bento_id)).order(:display_order, :id)
  end

  private

  def bento_type_must_be_unique_on_served_on
    return if bento.nil?

    other_bentos = Bento.where(bento_type: bento.bento_type).where.not(id: bento_id)
    same_type = DailyMenu.where(served_on: served_on, bento: other_bentos).where.not(id: id)
    errors.add(:bento, :bento_type_taken) if same_type.exists?
  end

  def bento_must_be_on_sale
    return if bento.nil?

    errors.add(:bento, :not_on_sale) unless bento.on_sale?
  end
end
