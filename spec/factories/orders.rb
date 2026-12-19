FactoryBot.define do
  factory :order do
    user
    daily_menu
    quantity { 1 }
    delivery_area
    delivery_address { "中央1-2-3" }
    unit_price { 600 }
    unit_discount { 0 }
    total_price { 648 }
  end
end
