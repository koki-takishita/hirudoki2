require "rails_helper"

RSpec.describe OrdersHelper do
  describe "#order_status_text" do
    it "注文済・受取済・キャンセル済の文言を返すこと" do
      texts = %w[ordered received canceled].map { |status| helper.order_status_text(build(:order, status: status)) }

      expect(texts).to eq %w[注文済 受取済 キャンセル済]
    end
  end
end
