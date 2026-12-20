require "rails_helper"

RSpec.describe "配達エリアの管理" do
  def login_as_admin
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
  end

  it "エリア名と郵便番号を入れて登録すると、一覧に入力した値が出て、「配達エリアを登録しました」が出ること" do
    login_as_admin

    visit new_admin_delivery_area_path
    fill_in "エリア名", with: "渋谷区神南一丁目"
    fill_in "郵便番号", with: "1500041"
    click_button "保存する"

    expect(page).to have_text("配達エリアを登録しました")
      .and have_current_path(admin_delivery_areas_path)
      .and have_text("渋谷区神南一丁目")
      .and have_text("1500041")
  end

  it "配達エリアを編集すると、一覧に変更後の値が出ること" do
    create(:delivery_area, name: "渋谷区神南一丁目", postal_code: "1500041")
    login_as_admin

    visit admin_delivery_areas_path
    click_link "渋谷区神南一丁目"
    fill_in "エリア名", with: "渋谷区宇田川町"
    fill_in "郵便番号", with: "1500042"
    click_button "保存する"

    expect(page).to have_current_path(admin_delivery_areas_path)
      .and have_text("渋谷区宇田川町")
      .and have_text("1500042")
      .and have_no_text("渋谷区神南一丁目")
  end

  it "有効な配達エリアを無効に切り替えられること（編集画面のラジオボタン）" do
    area = create(:delivery_area, name: "渋谷区神南一丁目", active: true)
    login_as_admin

    visit edit_admin_delivery_area_path(area)
    choose "無効", allow_label_click: true
    click_button "保存する"

    expect(page).to have_text("配達エリアを更新しました").and have_css(".status-badge-inactive", text: "無効")
  end

  it "参照されていない配達エリアを削除すると、一覧から消え、ほかの配達エリアは残ること" do
    create(:delivery_area, name: "渋谷区神南一丁目", postal_code: "1500041")
    create(:delivery_area, name: "渋谷区宇田川町", postal_code: "1500042")
    login_as_admin

    visit admin_delivery_areas_path
    accept_confirm { within("tr", text: "渋谷区神南一丁目") { click_button "削除" } }

    expect(page).to have_text("配達エリアを削除しました")
      .and have_no_text("渋谷区神南一丁目")
      .and have_text("渋谷区宇田川町")
  end

  it "注文から参照されている配達エリアを削除しようとすると、削除されず、「注文が存在しているので削除できません」が出ること" do
    area = create(:delivery_area, name: "渋谷区神南一丁目")
    create(:order, delivery_area: area)
    login_as_admin

    visit admin_delivery_areas_path
    accept_confirm { click_button "削除" }

    expect(page).to have_text("注文が存在しているので削除できません").and have_text("渋谷区神南一丁目")
  end

  it "定期注文設定から参照されている配達エリアを削除しようとすると、削除されず、「定期注文設定が存在しているので削除できません」が出ること" do
    area = create(:delivery_area, name: "渋谷区神南一丁目")
    create(:subscription, delivery_area: area)
    login_as_admin

    visit admin_delivery_areas_path
    accept_confirm { click_button "削除" }

    expect(page).to have_text("定期注文設定が存在しているので削除できません").and have_text("渋谷区神南一丁目")
  end

  it "ログインせずに一覧を開くと、管理者のログイン画面（/admin/session/new）に移り、「ログインしてください」が出ること" do
    visit admin_delivery_areas_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end
end
