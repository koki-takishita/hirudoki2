class Admin < ApplicationRecord
  has_secure_password

  normalizes :email, with: ->(email) { email.strip.downcase }
end
