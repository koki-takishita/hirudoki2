require "rails_helper"

RSpec.describe User do
  it "氏名が空だと、入力を求めるエラーになること" do
    user = build(:user, name: "")

    user.valid?

    expect(user.errors.full_messages).to eq ["氏名を入力してください"]
  end

  it "メールアドレスが空だと、入力を求めるエラーになること" do
    user = build(:user, email: "")

    user.valid?

    expect(user.errors.full_messages).to eq ["メールアドレスを入力してください"]
  end

  it "パスワードが空だと、入力を求めるエラーになること" do
    user = build(:user, password: "")

    user.valid?

    expect(user.errors.full_messages).to eq ["パスワードを入力してください"]
  end

  it "パスワードが英字と数字の7文字だと、8文字以上を求めるエラーになること" do
    user = build(:user, password: "abcde12")

    user.valid?

    expect(user.errors.full_messages).to eq ["パスワードは8文字以上で入力してください"]
  end

  it "パスワードが英字と数字の8文字だと、保存できること" do
    user = build(:user, password: "abcdef12")

    expect(user.save).to be true
  end

  it "パスワードが英字だけだと、英字と数字の両方を求めるエラーになること" do
    user = build(:user, password: "abcdefgh")

    user.valid?

    expect(user.errors.full_messages).to eq ["パスワードは英字と数字を両方含めてください"]
  end

  it "パスワードが数字だけだと、英字と数字の両方を求めるエラーになること" do
    user = build(:user, password: "12345678")

    user.valid?

    expect(user.errors.full_messages).to eq ["パスワードは英字と数字を両方含めてください"]
  end

  it "電話番号が空だと、入力を求めるエラーになること" do
    user = build(:user, phone_number: "")

    user.valid?

    expect(user.errors.full_messages).to eq ["電話番号を入力してください"]
  end

  it "メールアドレスに @ が無いと、不正な値のエラーになること" do
    user = build(:user, email: "taro.example.com")

    user.valid?

    expect(user.errors.full_messages).to eq ["メールアドレスは不正な値です"]
  end

  it "電話番号にハイフンがあると、ハイフンなしを求めるエラーになること" do
    user = build(:user, phone_number: "090-1234-5678")

    user.valid?

    expect(user.errors.full_messages).to eq ["電話番号はハイフンなしの数字10桁か11桁で入力してください"]
  end

  it "電話番号が9桁だと、エラーになること" do
    user = build(:user, phone_number: "031234567")

    user.valid?

    expect(user.errors.full_messages).to eq ["電話番号はハイフンなしの数字10桁か11桁で入力してください"]
  end

  it "電話番号が10桁だと、保存できること" do
    user = build(:user, phone_number: "0312345678")

    expect(user.save).to be true
  end

  it "電話番号が11桁だと、保存できること" do
    user = build(:user, phone_number: "09012345678")

    expect(user.save).to be true
  end

  it "電話番号が12桁だと、エラーになること" do
    user = build(:user, phone_number: "090123456789")

    user.valid?

    expect(user.errors.full_messages).to eq ["電話番号はハイフンなしの数字10桁か11桁で入力してください"]
  end
end
