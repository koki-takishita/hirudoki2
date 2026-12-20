require "rails_helper"

RSpec.describe Bento do
  def bento_with_image(content, filename)
    build(:bento, image: { io: StringIO.new(content.b), filename: filename })
  end

  it "画像（JPEG・PNG・WebP）は保存でき、画像でないファイルは保存できないこと" do
    jpeg = bento_with_image(file_fixture("sample.jpg").binread, "sample.jpg")
    png = bento_with_image("\x89PNG\r\n\x1A\n", "sample.png")
    webp = bento_with_image("RIFF\x00\x00\x00\x00WEBP", "sample.webp")
    text = bento_with_image("text", "sample.txt")

    expect([jpeg, png, webp, text].map(&:save)).to eq [true, true, true, false]
  end

  it "拡張子だけ画像のファイルを付けると保存できないこと" do
    bento = bento_with_image("%PDF-1.4\n", "sample.jpg")

    bento.valid?

    expect(bento.errors.full_messages).to eq ["画像は JPEG・PNG・WebP のいずれかにしてください"]
  end

  it "上限のサイズ（15MB）ちょうどの画像は保存でき、超える画像は保存できないこと" do
    jpeg = file_fixture("sample.jpg").binread
    just = bento_with_image(jpeg.ljust(15.megabytes, "\0"), "sample.jpg")
    over = bento_with_image(jpeg.ljust(15.megabytes + 1, "\0"), "sample.jpg")

    expect([just.save, over.save]).to eq [true, false]
  end
end
