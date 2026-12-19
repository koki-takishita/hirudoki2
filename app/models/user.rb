class User < ApplicationRecord
  has_secure_password

  has_many :orders, dependent: :restrict_with_error
  has_many :subscriptions, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :name, :phone_number, with: ->(value) { value.strip }

  validates :name, presence: true, length: { maximum: 50 }
  validates :email, presence: true, length: { maximum: 255 }, uniqueness: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :password, format: { with: /\A(?=.*[a-zA-Z])(?=.*[0-9])/, message: "は英字と数字を両方含めてください" },
                       allow_nil: true
  validates :phone_number, presence: true,
                           format: { with: /\A[0-9]{10,11}\z/, allow_blank: true,
                                     message: "はハイフンなしの数字10桁か11桁で入力してください" }
end
