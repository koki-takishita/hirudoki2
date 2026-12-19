FactoryBot.define do
  factory :delivery_area do
    name { "中央区" }
    sequence(:postal_code) { |n| format("%07d", n) }
  end
end
