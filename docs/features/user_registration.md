# 利用者登録（user_registration ？Q1（英語名は仮））

- 仕様書の節：1-0、4（利用者）
- 状態：下書き

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /users/new` | `UsersController#new` | 不要 | B-1 |
| `POST /users` | `UsersController#create` | 不要 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resources :users, only: %i[new create]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/users_controller.rb` | new | 空の `User` を作り、フォームを出す。ログインの確認を `only: %i[new create]` で外す | F-1、B-4 |
| `app/controllers/users_controller.rb` | create | `User` を保存する。成功：？Q33（移動先。ログイン状態にするか）、flash は ？Q31。失敗：new を 422 で描く | F-2、FL-1、FL-2 |

受け取るパラメータ（`params.expect` に書くもの）：`user: %i[name email password phone_number]`。確認入力（`password_confirmation`）を受けるかは ？Q32

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `User`（`users`） | `docs/schema.md` の「利用者」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `User` | `name` | 必須。前後の空白を除く。長さ ？Q32 | ？Q22 | V-1、V-4 |
| `User` | `email` | 必須。一意。前後の空白を除き小文字にする。長さ・形式 ？Q32 | ？Q22 | V-1、V-4、B-13 |
| `User` | `password` | `has_secure_password`。長さ ？Q32 | ？Q22 | B-13 |
| `User` | `phone_number` | 必須。前後の空白を除く。形式 ？Q32 | ？Q22 | V-1、V-4 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `User` | `has_many :orders`。`dependent:` は ？Q17 |
| `User` | `has_many :subscriptions`。`dependent:` は ？Q17 |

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
| `app/views/users/new.html.erb` | 見出し ？Q31、氏名、メールアドレス、パスワード、確認入力（置くかは ？Q32）、電話番号、登録ボタン ？Q31 | エラーは各項目の下。文言は ？Q22 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、V-5、LY-5 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_field_errors`（V-5）、`application/_flash`（FL-4）、`.field`（U-6）、`.button`（U-2）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（？Q30）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/users_spec.rb` | 正常 | 氏名・メールアドレス・パスワード・電話番号を入れて登録すると、？Q33（移動先）に移り、？Q31（登録成功の文言）が出ること |
| model | `spec/models/user_spec.rb` | 異常値 | ？Q30（標準のバリデーションのうち、テストする項目。無ければこの行とファイルは「なし」） |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/users_controller.rb` | 新規 |
| `app/views/users/new.html.erb` | 新規 |
| `app/models/user.rb` | 変更 |
| `spec/system/users_spec.rb` | 新規 |
| `spec/models/user_spec.rb` | ？Q30（テストする項目があれば新規） |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| なし | なし |
