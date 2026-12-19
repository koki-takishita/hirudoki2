FactoryBot.define do
  factory :bento do
    name { "唐揚げ弁当" }
    bento_type { "japanese" }
    price { 600 }
    display_order { 1 }
  end
end
