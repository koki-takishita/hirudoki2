# 管理：注文の管理（admin_orders）

- 仕様書の節：2-5、3-1、3-6
- 状態：下書き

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
| `app/controllers/admin/orders_controller.rb` | index | 全利用者の `Order` を出す。並び順・絞り込みは ？Q80。ページ送りは 20件（L-4） | L-1、L-6 |
| `app/controllers/admin/orders_controller.rb` | show | `Order.find` | B-4 |
| `app/controllers/admin/orders_controller.rb` | update | 注文のステータス（注文済／受取済／キャンセル済）を変える。締切を過ぎていても変えられる（仕様書 3-6）。どの向きにも変えられる。成功：注文の詳細へ、flash は ？Q79。失敗：注文の詳細を 422 で描く | B-11、FL-1、FL-2 |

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
| `Order` | ？Q80（絞り込みの scope の名前。絞り込みを置かないなら「なし」） | ？Q80 | ？Q80 | L-2、L-3 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/admin/orders/index.html.erb` | 見出し ？Q79、絞り込み（置くかは ？Q80）、注文の一覧。各行に出す項目は ？Q80（仕様書に項目の記載が無い）。詳細へのリンクにする要素は ？Q80（U-13） | 0件：？Q79 | ？Q80（U-3 か U-4 か決まらない） | L-5、U-5、U-7、U-13、B-7、LY-5、LY-6、？Q80 |
| `app/views/admin/orders/show.html.erb` | 見出し ？Q79、注文の内容。出す項目は ？Q80（仕様書に項目の記載が無い）。ステータスの変更（詳細の中にフォームを置く。ステータスの選択と変更ボタン。文言は ？Q79） | なし | ？Q80（並びがパターン集から決まらない） | U-5、U-7、B-7、LY-5、？Q80 |

\1
デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-orders.dc.html`、`docs/design/admin-order.dc.html`、`docs/design/admin-m-orders.dc.html`、`docs/design/admin-m-order.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/admin/orders_spec.rb` | 正常 | 複数の利用者の注文が、一覧に出ること（確かめる項目は ？Q80） |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 一覧から詳細を開くと、その注文の内容が出ること（確かめる項目は ？Q80） |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 注文済の注文を受取済に変えると、？Q79（変更成功の文言）が出て、ステータスが受取済と出ること |
| system | `spec/system/admin/orders_spec.rb` | 正常 | 締切を過ぎた注文を、キャンセル済に変えられること |
| system | `spec/system/admin/orders_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/orders_controller.rb` | 新規 |
| `app/views/admin/orders/`（index・show） | 新規 |
| `app/models/order.rb` | ？Q80（絞り込みの scope を足すなら変更、足さないなら「なし」） |
| `app/assets/stylesheets/components/？Q80（部品の名前）.css` | 新規 |
| `spec/system/admin/orders_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
| orders | `Order` のステータスの enum |
