# 注文（orders）

- 仕様書の節：1-2、3-1、3-2、3-4、3-5、4（注文）
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /orders/new` | `OrdersController#new` | 利用者 | B-1 |
| `POST /orders` | `OrdersController#create` | 利用者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :orders, only: %i[new create]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/orders_controller.rb` | new | `current_user.orders.build`。`delivery_area_id` と `delivery_address` の初期値は、その利用者の直近の注文（`created_at` が最も新しいもの。ステータスは問わない）の値。過去に注文が無ければ空欄。提供日・弁当の受け取り方は ？Q44 | F-1、B-4 |
| `app/controllers/orders_controller.rb` | create | ？Q46（注文を作るメソッド）を呼ぶ。`unit_price` に弁当の `price`、`unit_discount` に0、`total_price` に計算結果を控える。成功：？Q45（移動先）、flash は ？Q43。失敗：new を 422 で描く | F-2、FL-1、FL-2、B-4、B-6 |

受け取るパラメータ（`params.expect` に書くもの）：`order: %i[daily_menu_id quantity delivery_area_id delivery_address]`。提供日・弁当の受け取り方は ？Q44

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `Order`（`orders`） | `docs/schema.md` の「注文」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Order` | `quantity` | 必須。整数。1〜3 | 既定 | V-1、V-2 |
| `Order` | `delivery_address` | 必須。前後の空白を除く。長さ 100文字まで | 既定 | V-1、V-4 |
| `Order` | `status` | enum（`ordered`／`received`／`canceled`）、`validate: true` | 既定 | V-3 |
| `Order` | `delivery_area` | 手動注文では、有効な配達エリアだけ | 「この配達エリアは現在利用できません」（配達エリアの欄） | U-8 |
| `Order` | `daily_menu`（提供日） | 手動注文では、提供日が当日〜14日先 | 「提供日は本日から14日先までを指定してください」（フォームの上） | U-8、T-6 |
| `Order` | `daily_menu`（締切） | 手動注文では、提供日当日の 10:00 まで。10:00:00 ちょうどは受け付ける | 「この提供日の注文は締め切りました（当日 10:00 まで）」（フォームの上） | U-8、T-6 |
| `Order` | `daily_menu`（弁当） | 手動注文では、販売中の弁当だけ | 「この弁当は販売していません」（フォームの上） | U-8 |
| `Order` | `daily_menu`（残数） | 手動注文では、残数が `quantity` 以上 | 「残数が足りません（残り n 個）」（個数の欄） | U-8 |
| `Order` | `quantity`（1日の合計） | その利用者の同じ提供日の注文の個数の合計（キャンセル済みを除く）が、この注文を足して3個まで | 「同じ提供日に注文できるのは合計3個までです」（個数の欄） | U-8 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `Order` | `belongs_to :user` |
| `Order` | `belongs_to :daily_menu` |
| `Order` | `belongs_to :delivery_area` |
| `Order` | `belongs_to :subscription, optional: true` |
| `Order` | `has_one :review`。`dependent: :restrict_with_error` |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| `Order` | ？Q46（注文を作るメソッドの名前） | 入力値、現在日時 | `daily_menu` の行をロックして残数を読み、検証を通れば、単価・割引単価・合計金額を控えて保存する。通らなければ false | B-6、T-6 |
| `Order` | `calculate_total_price` | なし | 小計＝（`unit_price`−`unit_discount`）×`quantity`。（単価−割引単価）が0円未満なら0円。消費税＝小計×消費税率（1円未満切り捨て）。合計金額＝小計＋消費税（`ConsumptionTax.with_tax`） | B-3、M-10 |
| `DailyMenu` | `order_deadline`・`deadline_passed?` | なし（`Time.current` を使う） | `order_deadline` は提供日当日の 10:00。`deadline_passed?` は 10:00 を過ぎていれば真（10:00:00 ちょうどは偽） | B-3、T-6 |
| `User` | `ordered_quantity_on` | 提供日 | キャンセル済みを除く注文の `quantity` の合計 | M-5 |
| `Order` | ？Q46（直近の注文を返す scope・メソッドの名前） | なし（利用者の関連から呼ぶ） | `created_at` が最も新しい注文（ステータスは問わない）。無ければ nil | ？Q46 |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| クラス | `app/models/consumption_tax.rb` | `ConsumptionTax`（定数 `RATE = 8`、クラスメソッド `with_tax`） | 金額（整数） | 消費税率 8% を1か所で持つ（仕様書 3-4）。`with_tax` は、金額＋金額×`RATE`÷100（1円未満切り捨て）を返す | M-10 |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/orders/new.html.erb` | 見出し ？Q43、提供日・弁当（指定のしかたは ？Q44）、個数（1〜3）、配達エリア（有効なものだけ。「エリア名（郵便番号）」を郵便番号の順）、配達先住所、注文ボタン ？Q43 | エラーは各項目の下。文言は 既定と、3 の表の文言。項目に結び付かないエラー（`:base`）はフォームの上 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、F-4、U-2、U-6、V-5、LY-5 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_field_errors`（V-5）、`application/_flash`（FL-4）、`.field`（U-6）、`.button`（U-2）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/order_spec.rb` | 正常 | 残数のある献立に1個注文すると保存でき、単価が弁当の価格、割引単価が0、ステータスが注文済になること |
| model | `spec/models/order_spec.rb` | 境界 | 提供日当日の 9:59:59 は注文でき、10:00:01 は注文できないこと。10:00:00 は注文できること |
| model | `spec/models/consumption_tax_spec.rb` | 境界 | 1円未満が切り捨てられること（999円 → 1,078円） |
| model | `spec/models/order_spec.rb` | 境界 | 提供日が当日（締切前）・14日先だと注文でき、前日・15日先だと注文できないこと |
| model | `spec/models/order_spec.rb` | 境界 | 残数が2の献立に、2個は注文でき、3個は注文できないこと |
| model | `spec/models/order_spec.rb` | 正常 | キャンセル済みの注文の個数は残数に数えず、その分は注文できること |
| model | `spec/models/order_spec.rb` | 境界 | 同じ提供日に2個注文済みのとき、1個は注文でき、2個は注文できないこと |
| model | `spec/models/order_spec.rb` | 境界 | 同じ提供日の別の弁当の献立への注文も、3個までの合計に数えること |
| model | `spec/models/order_spec.rb` | 正常 | 同じ提供日のキャンセル済みの注文は、3個までの合計に数えないこと |
| model | `spec/models/order_spec.rb` | 異常値 | 販売中の弁当の献立には注文でき、非販売の弁当の献立には注文できないこと |
| model | `spec/models/order_spec.rb` | 異常値 | 有効な配達エリアでは注文でき、無効な配達エリアでは注文できないこと |
| model | `spec/models/order_spec.rb` | 正常 | 価格500円を2個で、合計金額が1080円（小計1000円、消費税80円）になること |
| model | `spec/models/order_spec.rb` | 境界 | 価格333円を1個で、合計金額が359円（消費税26円。1円未満切り捨て）になること |
| model | `spec/models/order_spec.rb` | 境界 | （単価−割引単価）が0円未満のとき、合計金額は0円になること |
| model | `spec/models/order_spec.rb` | 正常 | 注文のあとで弁当の価格を変えても、その注文の単価と合計金額は変わらないこと |
| model | `spec/models/order_spec.rb` | 正常 | 直近の注文は、作成日時が最も新しい注文（キャンセル済みでも）を返すこと |
| model | `spec/models/order_spec.rb` | 境界 | 過去に注文が無い利用者の直近の注文は、nil であること |
| system | `spec/system/orders_spec.rb` | 正常 | 提供日・弁当・個数・配達エリア・配達先住所を指定して注文すると、？Q45（移動先）に移り、？Q43（注文成功の文言）と、その注文の内容が出ること |
| system | `spec/system/orders_spec.rb` | 正常 | 過去に注文がある利用者が注文画面を開くと、配達エリアと配達先住所に直近の注文の値が入っていること |
| system | `spec/system/orders_spec.rb` | 正常 | 配達エリアの選択肢に、有効な配達エリアが出て、無効な配達エリアは出ないこと |
| system | `spec/system/orders_spec.rb` | 異常値 | 残数を超える個数で注文すると、注文されず、「残数が足りません（残り n 個）」が出ること |
| system | `spec/system/orders_spec.rb` | 権限 | ログインせずに注文画面を開くと、ログイン画面（`/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/orders_controller.rb` | 新規 |
| `app/views/orders/new.html.erb` | 新規 |
| `app/models/order.rb` | 変更 |
| `app/models/consumption_tax.rb` | 新規 |
| `spec/models/consumption_tax_spec.rb` | 新規 |
| `spec/models/order_spec.rb` | 新規 |
| `spec/system/orders_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_login | ログイン |
| menus | `DailyMenu` の残数のメソッド |
| admin_delivery_areas | `DeliveryArea` の、有効なものだけを返す scope |
