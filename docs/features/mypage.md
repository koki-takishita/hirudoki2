# マイページ：注文履歴（mypage）

- 仕様書の節：1-2、1-3、1-4
- 状態：下書き
- 「マイページ」という画面：注文履歴の一覧そのもの（`/mypage`）。ほかのものは置かない
- 機能の分け方：一覧は `MypagesController#show`（単数リソース）、詳細は `OrdersController#show`

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /mypage` | `MypagesController#show` | 利用者 | B-1 |
| `GET /orders/:id` | `OrdersController#show` | 利用者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resource :mypage, only: %i[show]
resources :orders, only: %i[show]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/mypages_controller.rb` | show | `current_user.orders` を出す（手動注文も、定期注文設定から生成された注文も）。並び順は ？Q52。ページ送りは 20件（L-4） | L-1、L-6、B-4 |
| `app/controllers/orders_controller.rb` | show | `current_user.orders.find`（他人のものは 404） | B-4 |

受け取るパラメータ（`params.expect` に書くもの）：なし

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
| なし | なし | なし | なし | なし |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/mypages/show.html.erb` | 見出し ？Q51、注文の一覧。各行に出す項目は ？Q52（仕様書に項目の記載が無い）。詳細へのリンクにする要素は ？Q52（U-13） | 0件：？Q51 | ？Q53（U-3 か U-4 か決まらない） | L-5、U-5、U-7、U-13、B-7、LY-5、？Q53 |
| `app/views/orders/show.html.erb` | 見出し ？Q51、注文の内容。出す項目は ？Q52（仕様書に項目の記載が無い） | なし | ？Q53（並びがパターン集から決まらない） | U-5、U-7、B-7、LY-5、？Q53 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_flash`（FL-4）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/mypages_spec.rb` | 正常 | 自分の注文が一覧に出て、他人の注文は出ないこと（確かめる項目は ？Q52） |
| system | `spec/system/mypages_spec.rb` | 正常 | 定期注文設定から生成された注文も、一覧に出ること |
| system | `spec/system/mypages_spec.rb` | 正常 | マイページから詳細を開くと、その注文の内容が出ること（確かめる項目は ？Q52） |
| system | `spec/system/orders_spec.rb` | 権限 | 他人の注文の詳細の URL を開くと、404 になること |
| system | `spec/system/mypages_spec.rb` | 権限 | ログインせずにマイページを開くと、ログイン画面（`/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/mypages_controller.rb` | 新規 |
| `app/controllers/orders_controller.rb` | 変更 |
| `app/views/mypages/show.html.erb` | 新規 |
| `app/views/orders/show.html.erb` | 新規 |
| `app/assets/stylesheets/components/？Q53（部品の名前）.css` | 新規 |
| `spec/system/mypages_spec.rb` | 新規 |
| `spec/system/orders_spec.rb` | 変更 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_login | ログイン |
| orders | `OrdersController`、`Order` のステータスの enum |
