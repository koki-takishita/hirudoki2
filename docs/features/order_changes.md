# マイページ：注文のキャンセルと個数の変更（order_changes）

- 仕様書の節：1-3、1-4、3-1、3-2、3-4、3-5
- 状態：下書き
- 機能の分け方：個数の変更は `OrdersController` の edit・update、キャンセルは専用の `Orders::CancellationsController`

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes

個数の変更は属性の編集なので `update`、キャンセルはイベントなのでサブリソースの `create`（B-11）。

| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /orders/:id/edit` | `OrdersController#edit` | 利用者 | B-1 |
| `PATCH /orders/:id` | `OrdersController#update` | 利用者 | B-1、B-11 |
| `POST /orders/:order_id/cancellation` | `Orders::CancellationsController#create` | 利用者 | B-1、B-2、B-11 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :orders, only: %i[edit update] do
  resource :cancellation, only: %i[create], module: :orders
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/orders_controller.rb` | edit | `current_user.orders.find`（他人のものは 404）。個数のフォームを出す | F-1、B-4 |
| `app/controllers/orders_controller.rb` | update | ？Q55（個数を変えるメソッド）を呼ぶ。成功：注文の詳細へ、flash は ？Q54。失敗：edit を 422 で描く | F-2、FL-1、FL-2、B-4、B-6 |
| `app/controllers/orders/cancellations_controller.rb` | create | `current_user.orders.find` で探し、？Q55（キャンセルするメソッド）を呼ぶ。成功：注文の詳細へ、flash は ？Q54。拒否（締切後など）：注文の詳細へ、alert は 3 の表の文言 | B-2、B-4、B-8、F-5、FL-1、FL-3 |

受け取るパラメータ（`params.expect` に書くもの）：`order: %i[quantity]`

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| なし（`orders` のテンプレ） | なし | なし | なし | なし | なし |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Order` | 個数の変更（締切） | 提供日当日の 10:00 まで。10:00:00 ちょうどは受け付ける | 「この提供日の注文は締め切りました（当日 10:00 まで）」（フォームの上） | U-8、T-6 |
| `Order` | 個数の変更（残数） | 変更前のこの注文の個数を戻した残数が、変更後の個数以上 | 「残数が足りません（残り n 個）」（個数の欄） | U-8 |
| `Order` | 個数の変更（1日の合計） | その利用者の同じ提供日の注文の個数の合計（キャンセル済みを除く）が、変更後の個数で3個まで | 「同じ提供日に注文できるのは合計3個までです」（個数の欄） | U-8 |
| `Order` | 個数の変更・キャンセル（ステータス） | ？Q56（受取済み・キャンセル済みの注文を変更・キャンセルできるか） | ？Q56 | U-8 |
| `Order` | キャンセル（締切） | 提供日当日の 10:00 まで。10:00:00 ちょうどは受け付ける | 「この提供日の注文は締め切りました（当日 10:00 まで）」（注文の詳細の alert） | U-8、T-6 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| なし | なし |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `Order` | ？Q55（個数を変えるメソッドの名前） | 変更後の個数、現在日時 | `daily_menu` の行をロックして残数を読み、条件を満たせば、個数を変え、注文時に控えた `unit_price`・`unit_discount` で `total_price` を計算し直して保存する。弁当の現在の価格は使わない。計算し直すときの消費税率は ？Q57。満たさなければ false | B-6、T-6 |
| `Order` | ？Q55（キャンセルするメソッドの名前） | 現在日時 | 締切前なら、ステータスを `canceled` にする。できなければ false | C-5、T-6 |
| `Order` | ？Q55（変更・キャンセルできるかを返すメソッドの名前） | 現在日時 | 画面でボタンを非活性にする判定に使う | U-11 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| なし | なし | なし | なし | なし | なし |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/orders/edit.html.erb` | 見出し ？Q54、個数（1〜3）、変更ボタン ？Q54 | エラーは個数の下。文言は 既定と、3 の表の文言。項目に結び付かないエラー（`:base`）はフォームの上 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5、LY-5 |
| `app/views/orders/show.html.erb` | 個数の変更画面へのリンク ？Q54、キャンセルのボタン ？Q54（確認の文言 ？Q54）を足す。締切後などで使えないときは、消さずに非活性にし、理由 ？Q54 を近くに出す | なし | ボタンは SP で幅 100%（U-2） | F-5、U-2、U-11 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_field_errors`（V-5）、`application/_flash`（FL-4）、`.field`（U-6）、`.button`（U-2）、`.button-danger`（F-5）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/order_spec.rb` | 境界 | 提供日当日の 9:59:59 は個数を変更でき、10:00:01 は変更できないこと。10:00:00 は変更できること |
| model | `spec/models/order_spec.rb` | 境界 | 提供数上限5、自分の注文2個、他人の注文3個のとき、2個→3個は変更できないこと |
| model | `spec/models/order_spec.rb` | 境界 | 提供数上限5、自分の注文2個、他人の注文2個のとき、2個→3個に変更できること |
| model | `spec/models/order_spec.rb` | 境界 | 同じ提供日に自分の別の注文が1個あるとき、1個→2個に変更でき、1個→3個は変更できないこと |
| model | `spec/models/order_spec.rb` | 正常 | 単価500円・割引単価50円の注文を2個→3個に変えると、合計金額が1458円（小計1350円、消費税108円）になること（消費税率は ？Q57） |
| model | `spec/models/order_spec.rb` | 正常 | 注文のあとで弁当の価格を変えてから個数を変えても、注文時に控えた単価で計算されること |
| model | `spec/models/order_spec.rb` | 境界 | 提供日当日の 9:59:59 はキャンセルでき、10:00:01 はキャンセルできないこと。10:00:00 はキャンセルできること |
| model | `spec/models/order_spec.rb` | 正常 | キャンセルすると、ステータスがキャンセル済になり、その個数は残数に数えなくなること |
| model | `spec/models/order_spec.rb` | 異常値 | 受取済み・キャンセル済みの注文への変更・キャンセル：？Q56 |
| system | `spec/system/orders_spec.rb` | 正常 | 締切前の注文の個数を変更すると、注文の詳細に移り、？Q54（変更成功の文言）と変更後の個数が出ること |
| system | `spec/system/orders_spec.rb` | 正常 | 締切前の注文をキャンセルすると、注文の詳細に移り、？Q54（キャンセル成功の文言）とキャンセル済が出ること |
| system | `spec/system/orders_spec.rb` | 正常 | 定期注文設定から生成された注文も、個数の変更とキャンセルができること |
| system | `spec/system/orders_spec.rb` | 異常値 | 残数を超える個数に変更すると、変更されず、「残数が足りません（残り n 個）」が出ること |
| system | `spec/system/orders_spec.rb` | 境界 | 締切後の注文の詳細では、キャンセルのボタンが非活性で、？Q54（理由の文言）が出ること |
| system | `spec/system/orders_spec.rb` | 権限 | 他人の注文の個数の変更画面の URL を開くと、404 になること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/orders_controller.rb` | 変更 |
| `app/controllers/orders/cancellations_controller.rb`、`app/controllers/orders/application_controller.rb`（B-8） | 新規 |
| `app/views/orders/edit.html.erb` | 新規 |
| `app/views/orders/show.html.erb` | 変更 |
| `app/models/order.rb` | 変更 |
| `spec/models/order_spec.rb` | 変更 |
| `spec/system/orders_spec.rb` | 変更 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_login | ログイン |
| menus | `DailyMenu` の残数のメソッド |
| orders | `Order` の、締切の判定・金額の計算・同じ提供日の個数の合計 |
| mypage | 注文の詳細の画面（リンクとボタンを足す） |
