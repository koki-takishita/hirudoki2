# マイページ：評価の投稿（reviews）

- 仕様書の節：1-4、4（評価）
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /orders/:order_id/review/new` | `Orders::ReviewsController#new` | 利用者 | B-1 |
| `POST /orders/:order_id/review` | `Orders::ReviewsController#create` | 利用者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :orders, only: [] do
  resource :review, only: %i[new create], module: :orders
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/orders/reviews_controller.rb` | new | `current_user.orders.find` で注文を探し（他人のものは 404）、空の評価のフォームを出す | F-1、B-4、B-8 |
| `app/controllers/orders/reviews_controller.rb` | create | 注文を探し、評価を保存する。成功：？Q61（移動先）、flash は ？Q58。失敗：new を 422 で描く | F-2、FL-1、FL-2、B-4 |

受け取るパラメータ（`params.expect` に書くもの）：`review: %i[rating comment]`

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `Review`（`reviews`） | `docs/schema.md` の「評価」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Review` | `rating` | 必須。整数。1〜5 | 既定 | V-1、V-2 |
| `Review` | `comment` | 任意。長さ ？Q59 | 既定 | V-1 |
| `Review` | `order` | 必須。一意（1つの注文に1回だけ） | 既定 | V-1 |
| `Review` | `order`（ステータス） | 受取済みの注文だけ | ？Q58（受取済みでない注文に投稿したときの文言） | U-8 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `Review` | `belongs_to :order` |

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
| `app/views/orders/reviews/new.html.erb` | 見出し ？Q58、評価（5段階。入力欄の種類は ？Q60）、コメント、投稿ボタン ？Q58 | エラーは各項目の下。文言は 既定・？Q58 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5、LY-5 |
| `app/views/orders/show.html.erb` | 投稿への入口 ？Q58 を足す。受取済みでない注文では、消さずに非活性にし、理由 ？Q58 を近くに出す。投稿済みの注文に出すものは ？Q58 | なし | なし | U-2、U-11 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_field_errors`（V-5）、`application/_flash`（FL-4）、`.field`（U-6）、`.button`（U-2）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/review_spec.rb` | 異常値 | 受取済の注文には保存でき、注文済の注文には保存できないこと |
| model | `spec/models/review_spec.rb` | 異常値 | キャンセル済の注文には保存できないこと |
| system | `spec/system/orders/reviews_spec.rb` | 正常 | 受取済みの注文に評価とコメントを投稿すると、？Q61（移動先）に移り、？Q58（投稿成功の文言）と投稿した内容が出ること |
| system | `spec/system/orders/reviews_spec.rb` | 異常値 | 評価済みの注文には、もう一度投稿できないこと（出し方は ？Q58） |
| system | `spec/system/orders/reviews_spec.rb` | 権限 | 他人の注文への投稿の URL を開くと、404 になること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/orders/reviews_controller.rb`、`app/controllers/orders/application_controller.rb`（B-8。無ければ）、`app/views/orders/reviews/new.html.erb`、`spec/system/orders/reviews_spec.rb` | 新規 |
| `app/views/orders/show.html.erb` | 変更 |
| `app/models/review.rb` | 変更 |
| `spec/models/review_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_login | ログイン |
| orders | `Order` のステータスの enum |
| mypage | 注文の詳細の画面（投稿への入口を足す） |
