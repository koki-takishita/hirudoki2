require "rails_helper"

RSpec.describe DailyMenu do
  it "同じ提供日に、別の弁当タイプの献立は保存でき、同じ弁当タイプの別の弁当の献立は保存できないこと" do
    create(:daily_menu, served_on: Date.new(2026, 12, 24), bento: create(:bento, bento_type: "japanese"))
    western = build(:daily_menu, served_on: Date.new(2026, 12, 24), bento: create(:bento, bento_type: "western"))
    japanese = build(:daily_menu, served_on: Date.new(2026, 12, 24), bento: create(:bento, bento_type: "japanese"))

    expect([western.save, japanese.save]).to eq [true, false]
  end

  it "別の提供日なら、同じ弁当タイプの献立を保存できること" do
    create(:daily_menu, served_on: Date.new(2026, 12, 24), bento: create(:bento, bento_type: "japanese"))
    daily_menu = build(:daily_menu, served_on: Date.new(2026, 12, 25), bento: create(:bento, bento_type: "japanese"))

    expect(daily_menu.save).to be true
  end

  it "登録済みの献立を、弁当を変えずに更新できること" do
    daily_menu = create(:daily_menu, served_on: Date.new(2026, 12, 24), capacity: 10)

    expect(daily_menu.update(capacity: 20)).to be true
  end

  it "登録済みの献立を、同じ弁当タイプの別の弁当に変えて更新できること" do
    daily_menu = create(:daily_menu, bento: create(:bento, bento_type: "japanese"))

    expect(daily_menu.update(bento: create(:bento, bento_type: "japanese"))).to be true
  end

  it "非販売の弁当の献立は保存できないこと" do
    daily_menu = build(:daily_menu, bento: create(:bento, on_sale: false))

    daily_menu.valid?

    expect(daily_menu.errors.full_messages).to eq ["弁当は販売中のものを選んでください"]
  end

  it "登録したあとで弁当が非販売になっても、提供数上限を更新できること" do
    daily_menu = create(:daily_menu, capacity: 10)
    daily_menu.bento.update!(on_sale: false)

    expect(daily_menu.update(capacity: 20)).to be true
  end

  describe "#selectable_bentos" do
    it "販売中の弁当と今の弁当だけを、表示順で返すこと" do
      second = create(:bento, display_order: 2)
      first = create(:bento, display_order: 1)
      create(:bento, display_order: 3, on_sale: false)
      daily_menu = build(:daily_menu, bento: create(:bento, display_order: 4, on_sale: false))

      expect(daily_menu.selectable_bentos).to eq [first, second, daily_menu.bento]
    end
  end
end
