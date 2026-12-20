require "rails_helper"

RSpec.describe "日別献立の管理" do
  it "提供日・弁当・提供数上限を入れて登録すると、一覧に入力した値が出て、「献立を登録しました」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    create(:bento, name: "唐揚げ弁当", bento_type: "japanese")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit new_admin_daily_menu_path
    fill_in "提供日", with: Date.new(2026, 12, 24)
    select "唐揚げ弁当（和食）", from: "弁当"
    fill_in "提供数上限", with: "35"
    click_button "保存する"

    expect(page).to have_text("献立を登録しました").and have_text("2026年12月24日(木)")
      .and have_text("唐揚げ弁当").and have_text("和食").and have_text("35")
  end

  it "提供数上限を編集すると、一覧に変更後の値が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    create(:daily_menu, served_on: Date.new(2026, 12, 24), capacity: 10)

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_daily_menus_path
    click_link "2026年12月24日(木)"
    fill_in "提供数上限", with: "35"
    click_button "保存する"

    expect(page).to have_text("献立を更新しました").and have_text("35")
  end

  it "注文が無い献立を削除すると、一覧から消え、ほかの献立は残ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    daily_menu = create(:daily_menu, bento: create(:bento, name: "唐揚げ弁当", bento_type: "japanese"))
    create(:daily_menu, bento: create(:bento, name: "ハンバーグ弁当", bento_type: "western"))

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_daily_menus_path
    within("[data-test-id='daily_menu_#{daily_menu.id}']") { accept_confirm { click_button "削除" } }

    expect(page).to have_text("献立を削除しました").and have_no_text("唐揚げ弁当").and have_text("ハンバーグ弁当")
  end

  it "同じ提供日に同じ弁当タイプの献立を登録すると、登録されず、「弁当と同じ弁当タイプの献立が、この提供日に登録済みです」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    create(:daily_menu, served_on: Date.new(2026, 12, 24), bento: create(:bento, name: "唐揚げ弁当", bento_type: "japanese"))
    create(:bento, name: "焼き魚弁当", bento_type: "japanese")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit new_admin_daily_menu_path
    fill_in "提供日", with: Date.new(2026, 12, 24)
    select "焼き魚弁当（和食）", from: "弁当"
    fill_in "提供数上限", with: "35"
    click_button "保存する"

    expect(page).to have_text("弁当と同じ弁当タイプの献立が、この提供日に登録済みです")
  end

  it "キャンセル済みの注文だけがある献立も、削除されず、「注文が存在しているので削除できません」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    daily_menu = create(:daily_menu, bento: create(:bento, name: "唐揚げ弁当"))
    create(:order, daily_menu: daily_menu, status: "canceled")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_daily_menus_path
    accept_confirm { click_button "削除" }

    expect(page).to have_text("注文が存在しているので削除できません").and have_text("唐揚げ弁当")
  end

  it "ログインせずに一覧を開くと、管理者のログイン画面に移り、「ログインしてください」が出ること" do
    visit admin_daily_menus_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end
end
