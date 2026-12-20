# 管理：注文の管理（admin_orders）

- 仕様書の節：2-5、3-1、3-6
- 状態：実装済み（2026/12/20）

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/orders` | `Admin::OrdersController#index` | 管理者 | B-1 |
| `GET /admin/orders/:id` | `Admin::OrdersController#show` | 管理者 | B-1 |
| `PATCH /admin/orders/:id` | `Admin::OrdersController#update` | 管理者 | B-1、B-11 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resources :orders, only: %i[index show update]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/orders_controller.rb` | index | 全利用者の `Order` を出す。`Order.served_on(params[:served_on])` で絞る。並び順は提供日の新しい順、同じ日は id の新しい順（`eager_load(:daily_menu)` で並べ、`preload(:user, daily_menu: :bento)` で読む）。ページ送りは 20件（L-4） | L-1、L-2、L-4、L-6 |
| `app/controllers/admin/orders_controller.rb` | show | `Order.find` | B-4 |
| `app/controllers/admin/orders_controller.rb` | update | 注文のステータス（注文済／受取済／キャンセル済）を変える。締切を過ぎていても変えられる（仕様書 3-6）。どの向きにも変えられる。成功：注文の詳細へ、flash は「ステータスを変更しました」。失敗：保存前の値に戻して（`restore_attributes`。一覧に無いステータスのままだと、詳細を描くときに `order_status_text` が例外になるため）、注文の詳細を 422 で描く | B-11、FL-1、FL-2 |

受け取るパラメータ（`params.expect` に書くもの）：`order: %i[status]`

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| なし（`orders` のテンプレ） | なし | なし | なし | なし | なし |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| なし | なし | なし | なし | なし |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| なし | なし |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `Order` | `served_on`（scope） | 日付（文字） | `daily_menus.served_on` がその日の注文。空なら全件。日付にできない文字なら該当なし | L-2、L-3 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| ヘルパー | `app/helpers/orders_helper.rb` | `order_status_text` | 注文 | ステータスの文言（注文済／受取済／キャンセル済）。`case` で返し、定義に無い値は `ArgumentError` | U-7、U-9 |
| ヘルパー | `app/helpers/orders_helper.rb` | `order_status_options` | なし | ステータスの選択肢（文言と値の組の配列。注文済・受取済・キャンセル済の順） | U-9 |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/orders/index.html.erb` | 見出し「注文」、絞り込み（欄「提供日」（date。パラメータは `served_on`）、ボタン「絞り込む」）、注文の一覧（表）。列は 提供日、利用者（氏名）、弁当（弁当名。詳細へのリンク。定期注文から生成された注文には「定期」の印）、個数、合計（税込）、ステータス（バッジ）。「操作」の列と「詳細」リンクは作らない（U-13）。その下にページ送り | 0件：「注文はありません」 | 表のまま横にスクロール（U-4） | L-2、L-4、L-5、U-4、U-5、U-7、U-13、B-7、LY-5、LY-6 |
| `app/views/admin/orders/show.html.erb` | 「‹ 注文の一覧へ」のリンク（`.admin-back`）、見出し「注文の詳細」、注文の内容（`.detail-list.admin-detail`）：ステータス（バッジ）、利用者「氏名（電話番号）」、種類（手動注文／定期注文）、弁当、提供日、個数「2個」、配達エリア「エリア名（郵便番号）」、配達先住所、単価（税抜）、割引額（1個あたり）、合計（税込）。小計と消費税は出さない。ステータスの変更のフォーム（`.inline-form`）：ラベル「ステータスを変更する」の選択、ボタン「変更する」（`turbo_confirm`「ステータスを変更します。よろしいですか？」） | 変更に失敗：選択の下に `application/_field_errors` | 明細の下にフォームを縦に並べる（PC 幅も同じ） | U-5、U-6、U-7、V-5、F-5、B-7、LY-5 |

\1
- 金額は `number_to_currency(金額, precision: 0)`（B-7。「1,296円」の形。「¥」は付けない）
- 種類（手動注文／定期注文）は、ERB の三項演算子で出し分ける（2通りだけなので、ヘルパーを作らない）

デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-orders.dc.html`、`docs/design/admin-order.dc.html`、`docs/design/admin-m-orders.dc.html`、`docs/design/admin-m-order.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

system spec のログインは、example ごとに書き、ログイン後の待ちは `assert_text "ログインしました"`（`before` と `expect` にすると、rubocop の `RSpec/ExpectInHook`・`RSpec/ContextWording`・`RSpec/MultipleExpectations` に当たるため）。

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/admin/orders_spec.rb` | 正常 | 複数の利用者の注文が、一覧に出ること（2人の利用者の氏名と弁当名が出る） |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 一覧から詳細を開くと、その注文の内容が出ること（氏名・弁当名・配達先住所・合計が出る） |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 注文済の注文を受取済に変えると、「ステータスを変更しました」が出て、ステータスが受取済と出ること |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 締切を過ぎた注文を、キャンセル済に変えられること |
| model | `spec/models/order_spec.rb` | 正常 | `served_on` に提供日を渡すと、その日の注文だけが返ること |
| model | `spec/models/order_spec.rb` | 正常 | `served_on` に空を渡すと、全件が返ること |
| model | `spec/models/order_spec.rb` | 異常値 | `served_on` に日付でない文字を渡すと、該当なしになること（例外にならない） |
| helper | `spec/helpers/orders_helper_spec.rb` | 正常 | `order_status_text` が、注文済・受取済・キャンセル済の文言を返すこと |
| system | `spec/system/admin/orders_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/orders_controller.rb` | 新規 |
| `app/views/admin/orders/`（index・show） | 新規 |
| `app/assets/stylesheets/components/inline_form.css`（`.inline-form`。ステータスの変更のフォーム。768px 以上はセレクト 240px とボタンを横に、SP は縦に並べて幅いっぱい） | 新規 |
| `app/models/order.rb` | 変更（scope `served_on`） |
| `app/helpers/orders_helper.rb` | 新規 |
| `spec/models/order_spec.rb` | 新規（orders も新規で作るので、マージのときに合わせる） |
| `spec/helpers/orders_helper_spec.rb` | 新規 |
| `spec/system/admin/orders_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
| orders | `Order` のステータスの enum |
