require "rails_helper"

RSpec.describe DeliveryArea do
  describe ".active" do
    it "有効な配達エリアを返し、無効な配達エリアを返さないこと" do
      active_area = create(:delivery_area, active: true)
      create(:delivery_area, active: false)

      expect(described_class.active).to contain_exactly(active_area)
    end
  end
end
