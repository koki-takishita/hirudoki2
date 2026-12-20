require "rails_helper"

RSpec.describe "弁当の管理" do
  it "弁当名・弁当タイプ・価格・表示順・画像を入れて登録すると、一覧に入力した値が出て、「弁当を登録しました」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_bentos_path
    click_link "＋ 弁当を登録する"
    fill_in "弁当名", with: "幕の内弁当"
    select "洋食", from: "弁当タイプ"
    fill_in "価格", with: "1200"
    fill_in "表示順", with: "35"
    attach_file "画像", file_fixture("sample.jpg")
    click_button "保存する"

    expect(page).to have_text("弁当を登録しました").and have_text("幕の内弁当").and have_text("洋食")
      .and have_text("1,200円").and have_text("35").and have_css("img[alt='幕の内弁当の画像']")
  end

  it "弁当を編集すると、一覧に変更後の値が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    create(:bento, name: "唐揚げ弁当", price: 600)

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_bentos_path
    click_link "唐揚げ弁当"
    fill_in "弁当名", with: "特製唐揚げ弁当"
    fill_in "価格", with: "720"
    click_button "保存する"

    expect(page).to have_text("弁当を更新しました").and have_text("特製唐揚げ弁当").and have_text("720円")
  end

  it "販売中の弁当を非販売に切り替えられること（編集画面のラジオボタン）" do
    create(:admin, email: "admin@example.com", password: "password123")
    create(:bento, name: "唐揚げ弁当", on_sale: true)

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_bentos_path
    click_link "唐揚げ弁当"
    choose "非販売", allow_label_click: true
    click_button "保存する"

    expect(page).to have_text("弁当を更新しました").and have_text("非販売").and have_no_text("販売中")
  end

  it "日別献立から参照されていない弁当を削除すると、一覧から消え、ほかの弁当は残ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    bento = create(:bento, name: "唐揚げ弁当")
    create(:bento, name: "鮭弁当")

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_bentos_path
    within("[data-test-id='bento_#{bento.id}']") do
      accept_confirm { click_button "削除" }
    end

    expect(page).to have_text("弁当を削除しました").and have_no_text("唐揚げ弁当").and have_text("鮭弁当")
  end

  it "日別献立から参照されている弁当を削除しようとすると、削除されず、「日別献立が存在しているので削除できません」が出ること" do
    create(:admin, email: "admin@example.com", password: "password123")
    bento = create(:bento, name: "唐揚げ弁当")
    create(:daily_menu, bento: bento)

    visit new_admin_session_path
    fill_in "メールアドレス", with: "admin@example.com"
    fill_in "パスワード", with: "password123"
    click_button "ログイン"
    find_button("ログアウト")
    visit admin_bentos_path
    within("[data-test-id='bento_#{bento.id}']") do
      accept_confirm { click_button "削除" }
    end

    expect(page).to have_text("日別献立が存在しているので削除できません").and have_text("唐揚げ弁当")
  end

  it "ログインせずに一覧を開くと、管理者のログイン画面（/admin/session/new）に移り、「ログインしてください」が出ること" do
    visit admin_bentos_path

    expect(page).to have_text("ログインしてください").and have_current_path(new_admin_session_path)
  end
end
