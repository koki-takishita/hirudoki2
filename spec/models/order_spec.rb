require "rails_helper"

RSpec.describe Order do
  describe ".served_on" do
    it "提供日を渡すと、その日の注文だけが返ること" do
      order_on_the_day = create(:order, daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 3)))
      create(:order, daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 4)))

      expect(described_class.served_on("2026-12-03")).to contain_exactly(order_on_the_day)
    end

    it "空を渡すと、全件が返ること" do
      order_on_the_day = create(:order, daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 3)))
      order_on_next_day = create(:order, daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 4)))

      expect(described_class.served_on("")).to contain_exactly(order_on_the_day, order_on_next_day)
    end

    it "日付でない文字を渡すと、該当なしになること" do
      create(:order, daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 3)))

      expect(described_class.served_on("あいう")).to be_empty
    end
  end
end
