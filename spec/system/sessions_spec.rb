require "rails_helper"

RSpec.describe "利用者ログイン" do
  it "登録済みのメールアドレスとパスワードでログインすると、献立の一覧に移り、「ログインしました」が出ること" do
    create(:user, email: "taro@example.com", password: "password123")

    visit new_session_path
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    expect(page).to have_text("ログインしました").and have_current_path(root_path)
  end

  it "ログインしてからヘッダーの「ログアウト」を押すと、ログイン画面に移り、「ログアウトしました」が出ること" do
    create(:user, email: "taro@example.com", password: "password123")

    visit new_session_path
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    click_button "ログアウト"

    expect(page).to have_text("ログアウトしました").and have_current_path(new_session_path)
  end

  it "パスワードが違うと、ログインできず、「メールアドレスまたはパスワードが違います」が出ること" do
    create(:user, email: "taro@example.com", password: "password123")

    visit new_session_path
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password999"
    click_button "ログイン"

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
  end

  it "登録されていないメールアドレスでも、同じ「メールアドレスまたはパスワードが違います」が出ること" do
    visit new_session_path
    fill_in "メールアドレス", with: "unknown@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
  end

  it "管理者のメールアドレスとパスワードでは、利用者としてログインできず、「メールアドレスまたはパスワードが違います」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
  end

  it "ログインせずに献立の一覧を開くと、ログイン画面に移り、「ログインしてください」が出ること" do
    visit root_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_session_path)
  end
end
