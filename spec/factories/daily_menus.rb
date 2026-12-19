FactoryBot.define do
  factory :daily_menu do
    served_on { Date.current }
    bento
    capacity { 10 }
  end
end
