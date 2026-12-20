# ベース

- 状態：作成済み（2026/12/19）

機能テンプレ・パターン集・`questions.md` の答えと、人が決めた案から書いたもの。

## 1. Rails アプリ
- アプリ名（英小文字とアンダースコア）：`hirudoki`
- 画像のアップロード（Active Storage）を使うか：使う（`docs/schema.md` の弁当の画像）
- Ruby 3.3.14、Rails 8.1.4.1
- ほかは `docs/patterns.md` の I-1〜I-9 のとおり（ここに書き写さない）
- I-2 と違う所：`compose.yaml` の `name` は `hirudoki2`（アプリ名の `hirudoki` だと、前の作業のコンテナ・ボリュームを使い回してしまうため）。DB 名は `hirudoki_development`・`hirudoki_test` のまま
- I-6 に足した所：`db/migrate/*` を `Metrics/MethodLength`・`Metrics/AbcSize` から、`config/environments/*` を `Metrics/BlockLength` から外した（理由は `.rubocop.yml` のコメント）。あとから、`Style/ClassAndModuleChildren` を `compact` にし（`config/application.rb` は対象外）、`Rails/I18nLocaleTexts` を外した

## 2. Gemfile
`docs/patterns.md` の I-5 のとおり。足すものがあるときだけ、下の表に書く（無ければ「なし」）。

なし

## 3. migration
`docs/schema.md` のとおり（ここに書き写さない）。作る順（外部キーの向き）：

1. `users`
2. `admins`
3. `bentos`
4. `delivery_areas`
5. `daily_menus`（`bentos`）
6. `subscriptions`（`users`、`delivery_areas`）
7. `orders`（`users`、`daily_menus`、`delivery_areas`、`subscriptions`）
8. `reviews`（`orders`）
9. Active Storage のテーブル（`bin/rails active_storage:install`）

## 4. モデルの関連
| モデル | 関連 |
|---|---|
| `User` | `has_many :orders, dependent: :restrict_with_error`、`has_many :subscriptions, dependent: :restrict_with_error` |
| `Admin` | なし |
| `Bento` | `has_many :daily_menus, dependent: :restrict_with_error`、`has_one_attached :image`（variant は `thumb` 192×144、`large` 800×600） |
| `DeliveryArea` | `has_many :orders, dependent: :restrict_with_error`、`has_many :subscriptions, dependent: :restrict_with_error` |
| `DailyMenu` | `belongs_to :bento`、`has_many :orders, dependent: :restrict_with_error` |
| `Subscription` | `belongs_to :user`、`belongs_to :delivery_area`、`has_many :orders, dependent: :restrict_with_error` |
| `Order` | `belongs_to :user`、`belongs_to :daily_menu`、`belongs_to :delivery_area`、`belongs_to :subscription, optional: true`、`has_one :review, dependent: :restrict_with_error` |
| `Review` | `belongs_to :order` |

- 関連のほかに、次もベースでモデルに書く（理由：ほかの機能が「enum があること」「ログインできること」だけを待たずに、並列で始められる）
  - enum：`Bento`・`Subscription` の `bento_type`、`Order` の `status`（値は `docs/schema.md`。`validate: true`）
  - `User`・`Admin` の `has_secure_password` と `normalizes :email`（B-13）
- バリデーション・scope・メソッドは書かない（各機能が書く）

## 5. routes
```ruby
Rails.application.routes.draw do
  root "daily_menus#index"

  resources :users, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resources :daily_menus, only: %i[index show]
  resource :mypage, only: %i[show]
  resources :orders, only: %i[show new create edit update] do
    resource :cancellation, only: %i[create], module: :orders
    resource :review, only: %i[new create], module: :orders
  end
  resources :subscriptions, only: %i[index new create edit update]

  namespace :admin do
    root "delivery_lists#show"

    resource :session, only: %i[new create destroy]
    resource :delivery_list, only: %i[show]
    resources :orders, only: %i[index show update]
    resources :daily_menus, only: %i[index new create edit update destroy]
    resource :subscription_generation, only: %i[new create]
    resources :bentos, only: %i[index new create edit update destroy]
    resources :delivery_areas, only: %i[index new create edit update destroy]
    resources :users, only: %i[index show]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
```

## 6. 役割とログインの確認
| 役割 | モデル | 名前空間 | ログインを確かめる Controller | セッションに入れるもの | ログインしていないとき |
|---|---|---|---|---|---|
| 利用者 | `User` | なし | `ApplicationController`（`require_login`、`current_user`。B-13） | `session[:user_id]` | `/session/new` へ、alert「ログインしてください」 |
| 管理者 | `Admin` | `Admin::` | `Admin::ApplicationController`（`require_admin_login`、`current_admin`、`layout "admin"`。B-8、LY-6） | `session[:admin_id]` | `/admin/session/new` へ、alert「ログインしてください」 |

- `Admin::ApplicationController` は `ApplicationController` を継承し、`require_login` を外して `require_admin_login` を付ける。利用者としてログインしていても、管理者の画面は管理者のログイン画面に移る
- ログインせずに開ける画面：利用者登録、利用者ログイン、管理者ログイン。献立の一覧・詳細は `questions.md` の Q36 で決める
- `SessionsController`・`Admin::SessionsController` そのものは、機能（user_login・admin_login）が作る

## 7. レイアウト
見た目の元は `docs/design/`（Design の画面と `design.css` の写し。2026/12/20 に取り込み）。決めごとは「8-2. デザインの使い方」。

- layout のファイル：`app/views/layouts/application.html.erb`（利用者）、`app/views/layouts/admin.html.erb`（管理者）（LY-6）
- ブレークポイント：768px の1つ（LY-1）
- 本文の入れ物の幅・余白：利用者は最大 752px（左右の余白 16px を引いて、中身は 720px）。管理者は最大幅なし
- トークン（色・余白・角丸・文字の大きさ）：`tokens.css`。値はデザインのもの。アクセントの色は `#c9420d`。部品の CSS は変数だけを使う（U-17）。余白は 4px 刻みに丸めた（デザインの 10px → 8px か 12px、14px → 12px か 16px）
- 利用者のヘッダー：
  - SP：上に、左にサイト名「ひるどき」（献立の一覧へのリンク。アクセントの色・太字）、右に「ログアウト」（ログインしていないときは「ログイン」「利用者登録」）。ナビ「献立」「マイページ」「定期注文設定」は、画面の下に固定したタブバー（アイコン付き。今いるタブはアクセントの色）
  - 768px 以上：1段。左からサイト名、ナビ（今いるタブの下にアクセントの色の線。アイコンは出さない）、右端に「ログアウト」
  - ナビは、ログインしていないときも出す
  - 今いるタブは `controller_name`・`controller_path` で決める（献立＝`daily_menus`、マイページ＝`mypages`・`orders` で始まるもの、定期注文設定＝`subscriptions`）
- 見出し：利用者の画面は `<h1 class="page-title">`。管理者の画面は `<div class="admin-head">` の中に `<h1>` と、右に置くボタン（あれば）。小見出しは `<h2 class="admin-sub">`。一覧へ戻るリンクは `.back-link`（利用者）・`.admin-back`（管理者）
- 管理者のナビ：
  - 768px 以上は左にサイドバー（幅 200px、濃い灰色の背景）。SP は上に、横にスクロールするナビ（ハンバーガーメニューはやめた。理由：開く操作が要らず、system spec からもそのまま押せる）
  - いちばん上に「ひるどき 管理」（製造・配達リストへのリンク）。「ログアウト」は、サイドバーではいちばん下、SP ではナビの右端
  - 今いる画面の項目に、明るい背景とアクセントの色の線を付ける（`.admin-nav-link-current`）。どの項目かは `controller_name` で決める
  - 項目と順：「製造・配達リスト」「注文」「日別献立」「定期注文の生成」「弁当」「配達エリア」「利用者」「ログアウト」（理由：毎日使う順。デザインは「注文」が先だが、ログイン後に開く画面が製造・配達リストなので変えない）
  - ログイン画面は、薄い灰色の画面の中央に白いカード（`.admin-login`）。サイドバーは出さない。flash はカードと同じ幅で、カードのすぐ上に出す
  - system spec の注意：768px 以上の幅で確かめるとき、サイドバーのボタンはそのまま押せる（`<details>` をやめたため）
- flash：layout の本文の上に `application/_flash`（FL-4）

## 8. 共通 partial・CSS の部品
| ファイル | 何を出すか | 使う機能 | パターン |
|---|---|---|---|
| `app/views/application/_flash.html.erb`、`components/flash.css` | notice・alert | 全機能 | FL-4 |
| `app/views/application/_field_errors.html.erb` | 項目ごとのエラー | フォームのある機能 | V-5 |
| `components/field.css`（`.field`、`.form-box`、`.field-hint`、`.form-note`） | ラベルと入力欄、フォーム全体のカード、欄の下の案内、フォームの下の導線 | フォームのある機能 | U-6、F-1 |
| `app/views/application/_password_field.html.erb`、`app/javascript/controllers/password_visibility_controller.js`、`components/password_field.css` | 目のマークで表示を切り替えるパスワード欄（引数は `form`・`autocomplete`・`minlength`） | user_registration、user_login、admin_login | U-15 |
| `app/controllers/daily_menus_controller.rb`、`app/views/daily_menus/index.html.erb` | 見出しだけの仮の画面（`/` に移る機能のテストのため。中身は menus が書く） | menus | なし |
| `app/controllers/admin/delivery_lists_controller.rb`、`app/views/admin/delivery_lists/show.html.erb` | 見出しだけの仮の画面（`/admin` に移る機能のテストのため。中身は admin_delivery_list が書く） | admin_delivery_list | なし |
| `components/button.css`（`.button`、`.button-secondary`、`.button-danger-outline`、`.button-danger`、`.button-compact`、`.button-compact-primary`、`.link-danger`） | 幅いっぱいのボタンと色違い、管理者の画面の小さいボタン、表の中の赤い文字のボタン | 全機能 | U-2、F-5 |
| `components/field.css`（`.admin-form`、`.admin-filter`、`.choice`） | 管理者のフォーム（最大 520px）、一覧の上の絞り込み、2つから選ぶラジオボタン | 管理者の機能、subscriptions | U-6、L-2 |
| `components/table.css`（`.table-scroll`、`.data-table`、`.data-table-number`、`.data-table-nowrap`、`.data-table-actions`） | 表。SP では横にスクロールする | 管理者の一覧 | U-4 |
| `components/badge.css`（`.status-badge` と `-ordered`・`-received`・`-canceled`・`-active`・`-inactive`、`.type-badge`、`.subscription-badge`） | 注文のステータス、販売中・有効、弁当タイプ、定期注文の印 | menus、mypage、orders、管理者の一覧 | U-7 |
| `components/detail_list.css`（`.detail-list`、`.detail-list-total`、`.detail-list-discount`、`.admin-detail`） | 項目名と値を並べる明細（`<dl>` の中に `<div>`、その中に `<dt>`・`<dd>`） | orders、admin_orders、admin_users | U-5 |
| `components/note.css`（`.empty-note`、`.page-note`、`.lead`） | 0件のときの表示、補足、見出しの下の説明 | 一覧のある機能 | L-5、U-11 |
| `app/views/application/_no_image.html.erb`、`components/no_image.css`（`.no-image`、`.thumb`、`.thumb-large`） | 画像が無いときの絵（枠の大きさは置く側で決める）。一覧の小さい画像の枠 | menus、admin_bentos、orders | U-8 |
| `app/assets/stylesheets/tokens.css` | 色・余白などの変数 | 全機能 | U-17 |
| `app/assets/stylesheets/layout.css` | ヘッダー、ナビ、サイドバー、本文の入れ物 | 全機能 | LY-1〜LY-3 |
| `app/views/application/_pagination.html.erb`、`components/pagination.css` | 「前へ」「次へ」のリンク（引数は一覧のレコードと現在のページ） | mypage、menus（評価の一覧）、admin_bentos、admin_delivery_areas、admin_menus、admin_orders、admin_users | L-4（理由：7つの機能が使うのに、L-4 にリンクの出し方が無い） |
| `app/models/application_record.rb` の `PER_PAGE = 20` と scope `page` | ページ送り | 同上 | L-4 |

### 8-2. デザインの使い方（2026/12/20 に決定）
- **出すものは機能テンプレが決める。見た目と「？」の文言はデザインが決める**。デザインにあって機能テンプレに無い要素（リンク・ボタン・項目）は、作らずに止まって聞く
- デザインの HTML はそのまま写さない。クラス名は下の表で読み替える。値は `tokens.css` の変数で書く（U-17）
- どの部品にも当たらない、その機能だけの見た目（献立の行、個数の＋−、星の入力など）は、その機能が `components/<部品名>.css` を新しく作る（機能テンプレの「触るファイル」に足す）。ベースの CSS は触らない
- 作らないもの：デザインの確認ダイアログ（`.dialog`。確認は `turbo_confirm` のブラウザ標準。F-5）、フォームの上のエラーのまとめ（`.error-summary`）と欄の赤い枠（エラーは欄の下に `application/_field_errors`。V-5）、入力欄の placeholder、デザインの中の説明の文（「（3-6）」のような仕様書の番号）
- ボタンの文言・見出しなどは、機能テンプレに書いてあればそれを使う（実装済みの「ログイン」「利用者登録」「登録する」は変えない）

| デザインのクラス | このアプリでの書き方 |
|---|---|
| `site-header`・`site-logo`・`header-link`・`tab-bar` | layout が出す（機能は書かない） |
| `admin-side`・`admin-nav`・`admin-logout`・`admin-main` | layout が出す（機能は書かない） |
| `phone-body`・`container`・`phone`・`desktop` | 書かない（layout の `.site-main`） |
| `page-title` | `page-title` |
| `back-link`／`admin-back` | `back-link`／`admin-back` |
| `admin-head`・`admin-sub` | 同じ |
| `order-box` | `form-box` |
| `field` | `field`（中にラベル・入力欄・`field-hint`・`application/_field_errors`） |
| `help` | `field-hint`（欄の下）／`page-note`（それ以外） |
| `form-footer` | `form-note` |
| `btn-primary` | `button` |
| `btn-secondary` | `button button-secondary` |
| `btn-danger-outline` | `button button-danger-outline` |
| `admin-btn` | `button-compact` |
| `admin-btn is-primary` | `button-compact button-compact-primary` |
| `admin-link-danger` | `link-danger`（`button_to` に付ける） |
| `admin-table` | `data-table`（外側に `table-scroll`） |
| `is-num` | `data-table-number` |
| `is-nowrap` | `data-table-nowrap` |
| `status status-ordered` など | `status-badge status-badge-ordered`（`-received`・`-canceled`・`-active`・`-inactive`）。クラス名はフルで書いて条件で選ぶ（U-7） |
| `type-badge` | `type-badge` |
| `badge-subscription` | `subscription-badge` |
| `detail-list`・`is-total`・`is-discount` | `detail-list`・`detail-list-total`・`detail-list-discount` |
| `admin-detail`・`admin-form`・`admin-filter` | 同じ |
| `choice` | `choice` |
| `admin-thumb`・`is-large` | `thumb`・`thumb-large`（中に画像か `application/_no_image`） |
| `photo-icon` の絵 | `render "no_image"` |
| `flash`・`flash is-error` | layout が出す（`application/_flash`） |
| `pagination` | `render "pagination", total_pages: …` |
| `password-field` | `render "password_field", …` |
| 一覧が0件のときの文 | `empty-note` |
| 上に無いもの（`menu-row`・`qty`・`star-input`・`sub-list`・`deadline-banner` など） | その機能が `components/<部品名>.css` を作る |

## 9. locale
`config/locales/ja.yml` に入れるキー。

- `activerecord.models`：`user` 利用者、`admin` 管理者、`bento` 弁当、`delivery_area` 配達エリア、`daily_menu` 日別献立、`order` 注文、`subscription` 定期注文設定、`review` 評価
- `activerecord.attributes`：全カラム。表示名は `docs/schema.md` の「仕様書の項目」の言葉（例：`bento.name` 弁当名、`daily_menu.served_on` 提供日、`daily_menu.capacity` 提供数上限）。`password` はパスワード、`bento.image` は画像
- enum の表示名：`activerecord.attributes.bento/bento_type`（和食・洋食・中華・ヘルシー）、`subscription/bento_type`（同じ）、`order/status`（注文済・受取済・キャンセル済）。画面では `Bento.human_attribute_name("bento_type.japanese")` で出す（理由：Rails 標準の仕組みで、ヘルパーを足さずに済む。パターン集に enum の表示名の書き方が無い）
- `activerecord.errors.models.bento.attributes.image`：`content_type`「は JPEG・PNG・WebP のいずれかにしてください」、`too_large`「は 15MB 以下にしてください」
- 標準のエラーメッセージは `rails-i18n` の既定

## 10. テストの土台
`spec/rails_helper.rb`（`spec/support/**/*.rb` の読み込み、FactoryBot、TimeHelpers、`infer_spec_type_from_file_location!`）、`spec/support/system.rb`（I-7）、`spec/support/chrome_reset.rb`（Capybara 3.40.0 と新しい Chrome の組み合わせで、後始末が落ちるのを避ける）。ファクトリは B で作る。

## 11. worktree の DB
`docs/patterns.md` の I-3 のとおり。

## 12. 進める順番
| グループ | 機能（英語名） | 依存 | ブランチ・worktree | 始められる条件 |
|---|---|---|---|---|
| 1 | user_registration | なし | `.claude/worktrees/user_registration` | ベースが main に入っている |
| 1 | user_login | user_registration（ベースで解決） | `.claude/worktrees/user_login` | 同上 |
| 1 | admin_login | なし | `.claude/worktrees/admin_login` | 同上 |
| 2 | menus | admin_bentos（ベースで解決）、user_login（Q36 しだい） | `.claude/worktrees/menus` | user_login が main に入っている |
| 2 | admin_bentos | admin_login | `.claude/worktrees/admin_bentos` | admin_login が main に入っている |
| 2 | admin_delivery_areas | admin_login | `.claude/worktrees/admin_delivery_areas` | 同上 |
| 2 | admin_menus | admin_login、admin_bentos（ベースで解決） | `.claude/worktrees/admin_menus` | 同上 |
| 2 | admin_orders | admin_login、orders（ベースで解決） | `.claude/worktrees/admin_orders` | 同上 |
| 2 | admin_delivery_list | admin_login、orders（ベースで解決） | `.claude/worktrees/admin_delivery_list` | 同上 |
| 2 | admin_users | admin_login、orders（ベースで解決） | `.claude/worktrees/admin_users` | 同上 |
| 3 | orders | user_login、menus、admin_delivery_areas | `.claude/worktrees/orders` | menus・admin_delivery_areas が main に入っている |
| 3 | subscriptions | user_login、admin_delivery_areas、admin_bentos（ベースで解決） | `.claude/worktrees/subscriptions` | admin_delivery_areas が main に入っている |
| 4 | mypage | user_login、orders | `.claude/worktrees/mypage` | orders が main に入っている |
| 4 | admin_subscription_generation | admin_login、subscriptions、orders | `.claude/worktrees/admin_subscription_generation` | orders・subscriptions が main に入っている |
| 5 | order_changes | user_login、menus、orders、mypage | `.claude/worktrees/order_changes` | mypage が main に入っている |
| 5 | reviews | user_login、orders、mypage | `.claude/worktrees/reviews` | mypage が main に入っている |

- order_changes と reviews は、どちらも注文の詳細（`app/views/orders/show.html.erb`）に入口を足すので、並列に進めるとマージでぶつかる。片方が main に入ってから、もう片方を始める

## 13. ベースで作ったファイル
機能のブランチは、ここにあるファイルを触らない。触る必要が出たら止まる。ただし、機能テンプレの「6. 触るファイル」に「変更」とあるファイル（モデル・ファクトリなど）は、その機能が中身を足す。

- `.dockerignore`
- `.gitattributes`
- `.github/dependabot.yml`
- `.github/workflows/ci.yml`
- `.gitignore`
- `.rspec`
- `.rubocop.yml`
- `.ruby-version`
- `Dockerfile`
- `Gemfile`
- `Gemfile.lock`
- `README.md`
- `Rakefile`
- `app/assets/images/.keep`
- `app/assets/stylesheets/application.css`
- `app/assets/stylesheets/components/badge.css`
- `app/assets/stylesheets/components/button.css`
- `app/assets/stylesheets/components/detail_list.css`
- `app/assets/stylesheets/components/field.css`
- `app/assets/stylesheets/components/flash.css`
- `app/assets/stylesheets/components/no_image.css`
- `app/assets/stylesheets/components/note.css`
- `app/assets/stylesheets/components/pagination.css`
- `app/assets/stylesheets/components/password_field.css`
- `app/assets/stylesheets/components/table.css`
- `app/assets/stylesheets/layout.css`
- `app/assets/stylesheets/tokens.css`
- `app/controllers/admin/application_controller.rb`
- `app/controllers/admin/delivery_lists_controller.rb`
- `app/controllers/application_controller.rb`
- `app/controllers/concerns/.keep`
- `app/helpers/application_helper.rb`
- `app/javascript/application.js`
- `app/javascript/controllers/application.js`
- `app/javascript/controllers/index.js`
- `app/javascript/controllers/password_visibility_controller.js`
- `app/jobs/application_job.rb`
- `app/mailers/application_mailer.rb`
- `app/models/admin.rb`
- `app/models/application_record.rb`
- `app/models/bento.rb`
- `app/models/concerns/.keep`
- `app/models/daily_menu.rb`
- `app/models/delivery_area.rb`
- `app/models/order.rb`
- `app/models/review.rb`
- `app/models/subscription.rb`
- `app/models/user.rb`
- `app/views/admin/delivery_lists/show.html.erb`
- `app/views/application/_field_errors.html.erb`
- `app/views/application/_flash.html.erb`
- `app/views/application/_no_image.html.erb`
- `app/views/application/_pagination.html.erb`
- `app/views/application/_password_field.html.erb`
- `app/views/layouts/admin.html.erb`
- `app/views/layouts/application.html.erb`
- `app/views/layouts/mailer.html.erb`
- `app/views/layouts/mailer.text.erb`
- `app/views/pwa/manifest.json.erb`
- `app/views/pwa/service-worker.js`
- `bin/brakeman`
- `bin/bundler-audit`
- `bin/ci`
- `bin/dev`
- `bin/docker-entrypoint`
- `bin/importmap`
- `bin/rails`
- `bin/rake`
- `bin/rubocop`
- `bin/setup`
- `bin/thrust`
- `compose.yaml`
- `config.ru`
- `config/application.rb`
- `config/boot.rb`
- `config/bundler-audit.yml`
- `config/cable.yml`
- `config/ci.rb`
- `config/credentials.yml.enc`
- `config/database.yml`
- `config/environment.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/environments/test.rb`
- `config/importmap.rb`
- `config/initializers/assets.rb`
- `config/initializers/content_security_policy.rb`
- `config/initializers/filter_parameter_logging.rb`
- `config/initializers/inflections.rb`
- `config/locales/en.yml`
- `config/locales/ja.yml`
- `config/puma.rb`
- `config/routes.rb`
- `config/storage.yml`
- `docs/design/`（デザインの写し。読むだけ）
- `db/migrate/20261219003001_create_users.rb`
- `db/migrate/20261219003002_create_admins.rb`
- `db/migrate/20261219003003_create_bentos.rb`
- `db/migrate/20261219003004_create_delivery_areas.rb`
- `db/migrate/20261219003005_create_daily_menus.rb`
- `db/migrate/20261219003006_create_subscriptions.rb`
- `db/migrate/20261219003007_create_orders.rb`
- `db/migrate/20261219003008_create_reviews.rb`
- `db/migrate/20261219003009_create_active_storage_tables.active_storage.rb`
- `db/schema.rb`
- `db/seeds.rb`
- `lib/tasks/.keep`
- `public/400.html`
- `public/404.html`
- `public/406-unsupported-browser.html`
- `public/422.html`
- `public/500.html`
- `public/icon.png`
- `public/icon.svg`
- `public/robots.txt`
- `render.yaml`
- `script/.keep`
- `spec/factories/admins.rb`
- `spec/factories/bentos.rb`
- `spec/factories/daily_menus.rb`
- `spec/factories/delivery_areas.rb`
- `spec/factories/orders.rb`
- `spec/factories/reviews.rb`
- `spec/factories/subscriptions.rb`
- `spec/factories/users.rb`
- `spec/rails_helper.rb`
- `spec/spec_helper.rb`
- `spec/support/chrome_reset.rb`
- `spec/support/system.rb`
- `storage/.keep`
- `vendor/.keep`
- `vendor/javascript/.keep`
