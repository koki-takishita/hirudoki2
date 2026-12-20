# 管理：製造・配達リスト（admin_delivery_list）

- 仕様書の節：2-6
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/delivery_list`（`GET /admin` も同じ画面） | `Admin::DeliveryListsController#show` | 管理者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  root "delivery_lists#show"
  resource :delivery_list, only: %i[show]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/delivery_lists_controller.rb` | show | 指定した日付が提供日の注文（キャンセル済みを除く）から、弁当ごとの合計個数と、注文ごとの一覧を出す。日付の指定が無いときの日付は ？Q82。並び順は ？Q82 | L-2、L-3、L-6、M-5 |

受け取るパラメータ（`params.expect` に書くもの）：なし（日付は GET の `params`。名前は `served_on`）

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
| `Order` | ？Q83（提供日で絞る scope の名前） | 日付（文字） | `daily_menus.served_on` がその日の注文。空のときは ？Q82。日付にできない文字なら該当なし | L-2、L-3 |
| `Order` | ？Q83（キャンセル済みを除く scope の名前） | なし | `status` が `canceled` でない注文 | L-2 |
| `Order` | ？Q83（弁当ごとの合計個数を返すメソッド・scope の名前） | なし | 弁当ごとに、`quantity` の合計 | M-5 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/delivery_lists/show.html.erb` | 見出し ？Q81、日付の指定フォーム（日付、表示ボタン ？Q81）、製造用：弁当ごとの合計個数（弁当名・合計個数）、配達用：注文ごとの一覧（配達エリア・配達先住所・電話番号・弁当名・個数） | その日の注文が0件：？Q81。日付でない文字：該当なしとして同じ表示 | ？Q82（U-3 か U-4 か決まらない） | L-2、L-5、U-5、LY-5、LY-6、？Q82 |

\1
デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-list.dc.html`、`docs/design/admin-m-list.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/order_spec.rb` | 正常 | 日付を指定すると、提供日がその日の注文が返り、別の提供日の注文は返らないこと |
| model | `spec/models/order_spec.rb` | 異常値 | 日付に日付でない文字を渡すと、該当なしになること（例外にならない） |
| model | `spec/models/order_spec.rb` | 正常 | 注文済・受取済の注文は返り、キャンセル済みの注文は返らないこと |
| model | `spec/models/order_spec.rb` | 正常 | 同じ弁当への注文が2個と3個のとき、その弁当の合計個数は5であること |
| system | `spec/system/admin/delivery_lists_spec.rb` | 正常 | 日付を指定すると、弁当ごとの合計個数が出ること |
| system | `spec/system/admin/delivery_lists_spec.rb` | 正常 | 日付を指定すると、注文ごとに配達エリア・配達先住所・電話番号・弁当名・個数が出て、キャンセル済みの注文は出ないこと |
| system | `spec/system/admin/delivery_lists_spec.rb` | 異常値 | URL の日付に日付でない文字を入れて開くと、エラーにならず、？Q81（0件のときの文言）が出ること |
| system | `spec/system/admin/delivery_lists_spec.rb` | 権限 | ログインせずに開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/delivery_lists_controller.rb`、`app/views/admin/delivery_lists/show.html.erb` | 新規 |
| `app/models/order.rb` | 変更 |
| `app/assets/stylesheets/components/？Q82（部品の名前）.css` | 新規 |
| `spec/models/order_spec.rb` | 変更 |
| `spec/system/admin/delivery_lists_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
| orders | `Order` のステータスの enum |
