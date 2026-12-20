require "rails_helper"

RSpec.describe "管理：注文の管理" do
  it "複数の利用者の注文が、一覧に出ること" do
    create(:order, user: create(:user, name: "山田太郎"),
                   daily_menu: create(:daily_menu, bento: create(:bento, name: "鮭の塩焼き弁当")))
    create(:order, user: create(:user, name: "佐藤花子"),
                   daily_menu: create(:daily_menu, bento: create(:bento, name: "ハンバーグ弁当", bento_type: "western")))
    create(:admin, email: "admin@example.com", password: "password123")
    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    assert_text "ログインしました"

    visit admin_orders_path

    expect(page).to have_text("山田太郎").and have_text("鮭の塩焼き弁当")
      .and have_text("佐藤花子").and have_text("ハンバーグ弁当")
  end

  it "一覧から詳細を開くと、その注文の内容が出ること" do
    create(:order, user: create(:user, name: "山田太郎"),
                   daily_menu: create(:daily_menu, bento: create(:bento, name: "鮭の塩焼き弁当")),
                   delivery_address: "神南1-2-3 サンプルビル5F", total_price: 1296)
    create(:admin, email: "admin@example.com", password: "password123")
    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    assert_text "ログインしました"

    visit admin_orders_path
    click_link "鮭の塩焼き弁当"

    expect(page).to have_text("注文の詳細").and have_text("山田太郎").and have_text("鮭の塩焼き弁当")
      .and have_text("神南1-2-3 サンプルビル5F").and have_text("1,296円")
  end

  it "注文済の注文を受取済に変えると、「ステータスを変更しました」が出て、ステータスが受取済と出ること" do
    order = create(:order, status: "ordered")
    create(:admin, email: "admin@example.com", password: "password123")
    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    assert_text "ログインしました"

    visit admin_order_path(order)
    select "受取済", from: "ステータスを変更する"
    accept_confirm("ステータスを変更します。よろしいですか？") { click_button "変更する" }

    expect(page).to have_text("ステータスを変更しました")
      .and have_css("[data-test-id='order_status']", text: "受取済")
  end

  it "締切を過ぎた注文を、キャンセル済に変えられること" do
    order = create(:order, status: "ordered", daily_menu: create(:daily_menu, served_on: Date.new(2026, 12, 1)))
    create(:admin, email: "admin@example.com", password: "password123")
    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    assert_text "ログインしました"

    travel_to Time.zone.local(2026, 12, 1, 10, 0, 1) do
      visit admin_order_path(order)
      select "キャンセル済", from: "ステータスを変更する"
      accept_confirm("ステータスを変更します。よろしいですか？") { click_button "変更する" }

      expect(page).to have_text("ステータスを変更しました")
        .and have_css("[data-test-id='order_status']", text: "キャンセル済")
    end
  end

  it "ログインせずに一覧を開くと、管理者のログイン画面に移り、「ログインしてください」が出ること" do
    visit admin_orders_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end
end
