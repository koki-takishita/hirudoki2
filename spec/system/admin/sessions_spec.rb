require "rails_helper"

RSpec.describe "管理者ログイン" do
  it "管理者のメールアドレスとパスワードでログインすると、製造・配達リストに移り、「ログインしました」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    expect(page).to have_text("ログインしました").and have_current_path(admin_root_path)
  end

  it "ログインしてからメニューの「ログアウト」を押すと、管理者のログイン画面に移り、「ログアウトしました」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find("summary", text: "メニュー").click
    click_button "ログアウト"

    expect(page).to have_text("ログアウトしました").and have_current_path(new_admin_session_path)
  end

  it "パスワードが違うと、ログインできず、「メールアドレスまたはパスワードが違います」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password999"
    click_button "ログイン"

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
  end

  it "利用者のメールアドレスとパスワードでは、管理者としてログインできず、「メールアドレスまたはパスワードが違います」が出ること" do
    create(:user, email: "taro@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"

    expect(page).to have_text("メールアドレスまたはパスワードが違います")
  end

  it "ログインせずに製造・配達リストを開くと、管理者のログイン画面に移り、「ログインしてください」が出ること" do
    visit admin_root_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end

  it "利用者としてログインしていても、製造・配達リストを開くと、管理者のログイン画面に移り、「ログインしてください」が出ること" do
    create(:user, email: "taro@example.com", password: "password123")

    visit new_session_path
    fill_in "メールアドレス", with: "taro@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_root_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end
end
