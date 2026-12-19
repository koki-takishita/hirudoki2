FactoryBot.define do
  factory :user do
    name { "山田太郎" }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password123" }
    phone_number { "09012345678" }
  end
end
