# 定期注文設定（subscriptions ？Q1（英語名は仮））

- 仕様書の節：1-3、4（定期注文設定）
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes

設定の削除は作らない（仕様書 1-3、6）。

| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /subscriptions` | `SubscriptionsController#index` | 利用者 | B-1 |
| `GET /subscriptions/new` | `SubscriptionsController#new` | 利用者 | B-1 |
| `POST /subscriptions` | `SubscriptionsController#create` | 利用者 | B-1 |
| `GET /subscriptions/:id/edit` | `SubscriptionsController#edit` | 利用者 | B-1 |
| `PATCH /subscriptions/:id` | `SubscriptionsController#update` | 利用者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :subscriptions, only: %i[index new create edit update]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/subscriptions_controller.rb` | index | `current_user.subscriptions` を出す。並び順は ？Q48 | L-1、L-6、B-4 |
| `app/controllers/subscriptions_controller.rb` | new | `current_user.subscriptions.build` | F-1、B-4 |
| `app/controllers/subscriptions_controller.rb` | create | 保存する。成功：一覧へ、flash は ？Q47。失敗：new を 422 で描く | F-2、FL-1、FL-2、B-4 |
| `app/controllers/subscriptions_controller.rb` | edit | `current_user.subscriptions.find`（他人のものは 404） | F-1、B-4 |
| `app/controllers/subscriptions_controller.rb` | update | 更新する。成功：一覧へ、flash は ？Q47。失敗：edit を 422 で描く。変えられる項目は ？Q50 | F-2、FL-1、FL-2、B-4 |

受け取るパラメータ（`params.expect` に書くもの）：`subscription: %i[day_of_week bento_type quantity delivery_area_id delivery_address active]`。編集で受け取る項目は ？Q50

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `Subscription`（`subscriptions`） | `docs/schema.md` の「定期注文設定」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Subscription` | `day_of_week` | 必須。月〜金（1〜5）のどれか。同じ利用者で一意。選択肢と表示名の書き方は ？Q50 | ？Q22 | V-1、？Q50 |
| `Subscription` | `bento_type` | enum（`japanese`／`western`／`chinese`／`healthy`）、`validate: true` | ？Q22 | V-3 |
| `Subscription` | `quantity` | 必須。整数。1〜3 | ？Q22 | V-1、V-2 |
| `Subscription` | `delivery_area` | 必須。無効な配達エリアを選べるかは ？Q49 | ？Q22 | V-1 |
| `Subscription` | `delivery_address` | 必須。前後の空白を除く。長さ ？Q29 | ？Q22 | V-1、V-4 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `Subscription` | `belongs_to :user` |
| `Subscription` | `belongs_to :delivery_area` |
| `Subscription` | `has_many :orders`。`dependent:` は ？Q17 |

### scope・メソッド

| モデル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|
| なし | なし | なし | なし | なし |

### テーブルのない普通のクラス（M-10）・ヘルパー（U-9）

作るものだけ書く。無ければ「なし」。ここにないクラス・ヘルパーは作らない。

| 種類（クラス ／ ヘルパー） | ファイル | 名前 | 引数 | 返すもの・やること | パターン |
|---|---|---|---|---|---|
| ？Q50（曜日の表示名をヘルパーにするか） | ？Q50 | ？Q50 | ？Q50 | 曜日の数（1〜5）から表示名（月〜金）を返す | U-9、？Q50 |

## 4. views

仕様書にないものは作らない。画面ごとに、出すものを上から順に書く。

| 画面（ファイル） | 出すもの（項目・ボタン・リンク・文言。上から順） | 空のとき・エラーのときの表示 | SP 幅での形 | パターン |
|---|---|---|---|---|
| `app/views/subscriptions/index.html.erb` | 見出し ？Q47、登録画面へのリンク ？Q47、設定の一覧（曜日・弁当タイプ・個数・配達エリア・配達先住所・有効か無効か）。編集へのリンクにする要素と文言は ？Q47 | 0件：？Q47 | ？Q48（U-3 か U-4 か決まらない） | L-5、U-2、U-5、LY-5、？Q48 |
| `app/views/subscriptions/new.html.erb` | 見出し ？Q47、フォーム | なし | なし | LY-5 |
| `app/views/subscriptions/edit.html.erb` | 見出し ？Q47、フォーム | なし | なし | LY-5 |
| `app/views/subscriptions/_form.html.erb` | 曜日（選択肢は月〜金だけ）、弁当タイプ、個数（1〜3）、配達エリア（表示と並び順は ？Q27。無効なものを出すかは ？Q49）、配達先住所、有効フラグ（入力欄の書き方は ？Q28）、送信ボタン ？Q47 | エラーは各項目の下。文言は ？Q22 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5、？Q28 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_field_errors`（V-5）、`application/_flash`（FL-4）、`.field`（U-6）、`.button`（U-2）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（？Q30）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/subscriptions_spec.rb` | 正常 | 曜日・弁当タイプ・個数・配達エリア・配達先住所を入れて登録すると、一覧にその内容が出ること |
| system | `spec/system/subscriptions_spec.rb` | 正常 | 曜日の選択肢に、月〜金があり、土・日が無いこと |
| system | `spec/system/subscriptions_spec.rb` | 正常 | 編集で有効フラグを外すと、一覧で無効と出ること |
| system | `spec/system/subscriptions_spec.rb` | 権限 | 他人の設定の編集画面の URL を開くと、404 になること |
| system | `spec/system/subscriptions_spec.rb` | 権限 | ログインせずに一覧を開くと、？Q24（移動先と文言）になること |
| model | `spec/models/subscription_spec.rb` | 異常値 | ？Q30（標準のバリデーションのうち、テストする項目。無ければこの行とファイルは「なし」） |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/subscriptions_controller.rb` | 新規 |
| `app/views/subscriptions/`（index・new・edit・_form） | 新規 |
| `app/models/subscription.rb` | 変更 |
| `app/assets/stylesheets/components/？Q48（部品の名前）.css` | 新規 |
| `spec/system/subscriptions_spec.rb` | 新規 |
| `spec/models/subscription_spec.rb` | ？Q30（テストする項目があれば新規） |
| `？Q50（曜日の表示名のヘルパーと helper spec）` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_login | ログイン |
| admin_bentos | 弁当タイプの enum の表示名（locale） |
| admin_delivery_areas | `DeliveryArea` の、有効なものだけを返す scope（？Q49 しだい） |
