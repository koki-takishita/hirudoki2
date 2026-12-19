require "rails_helper"

RSpec.describe "利用者登録" do
  it "氏名・メールアドレス・パスワード・電話番号を入れて登録すると、献立の一覧に移り、登録完了の文言が出ること" do
    visit new_user_path
    fill_in "氏名", with: "山田太郎"
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    fill_in "電話番号", with: "09012345678"
    click_button "登録する"

    expect(page).to have_text("利用者登録が完了しました").and have_current_path(root_path)
  end

  it "登録済みのメールアドレスで登録すると、登録されず、すでに存在する旨が出ること" do
    create(:user, email: "taro@example.com")

    visit new_user_path
    fill_in "氏名", with: "山田太郎"
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    fill_in "電話番号", with: "09012345678"
    click_button "登録する"

    expect(page).to have_text("メールアドレスはすでに存在します")
  end

  it "英字だけのパスワードを入れて登録を押すと、入力欄が不正の状態になり、登録画面にとどまること" do
    visit new_user_path
    fill_in "氏名", with: "山田太郎"
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "abcdefgh"
    fill_in "電話番号", with: "09012345678"
    click_button "登録する"

    expect(page).to have_css("#user_password:invalid").and have_current_path(new_user_path)
  end

  it "7文字のパスワードを入れて登録を押すと、入力欄が不正の状態になり、登録画面にとどまること" do
    visit new_user_path
    fill_in "氏名", with: "山田太郎"
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "abcde12"
    fill_in "電話番号", with: "09012345678"
    click_button "登録する"

    expect(page).to have_css("#user_password:invalid").and have_current_path(new_user_path)
  end

  it "目のマークを押すと、入力したパスワードが見える状態になること" do
    visit new_user_path
    fill_in "パスワード", with: "password123"
    find("[aria-label='パスワードを表示する']").click

    expect(page).to have_field("パスワード", type: "text", with: "password123")
  end
end
