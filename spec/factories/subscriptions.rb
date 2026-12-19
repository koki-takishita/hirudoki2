FactoryBot.define do
  factory :subscription do
    user
    day_of_week { 1 }
    bento_type { "japanese" }
    quantity { 1 }
    delivery_area
    delivery_address { "中央1-2-3" }
  end
end
