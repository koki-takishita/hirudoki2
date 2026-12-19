# 利用者ログイン（user_login）

- 仕様書の節：1-0
- 状態：実装済み（2026/12/19）
- ログアウト（`destroy`）：作る。文言は「ログアウト」。ヘッダーの右上に置く。ログアウト後はログイン画面へ、flash は「ログアウトしました」
- サイトのトップ（`/`）に出す画面：献立の閲覧（`root "daily_menus#index"`）

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes


| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /session/new` | `SessionsController#new` | 不要 | B-1、B-13 |
| `POST /session` | `SessionsController#create` | 不要 | B-1、B-13 |
| `DELETE /session` | `SessionsController#destroy` | 利用者 | B-1、B-13 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
resource :session, only: %i[new create destroy]
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/sessions_controller.rb` | new | ログインのフォームを出す | B-13 |
| `app/controllers/sessions_controller.rb` | create | `User.authenticate_by` で確かめる。成功：`reset_session` して `session[:user_id]` に入れ、献立の一覧（`/`）へ、flash は「ログインしました」。失敗：`flash.now[:alert]` に「メールアドレスまたはパスワードが違います」（メールアドレスとパスワードのどちらが違っても同じ文言）、new を 422 で描く | B-13、B-9 |
| `app/controllers/sessions_controller.rb` | destroy | `reset_session`。ログイン画面へ、flash は「ログアウトしました」 | B-13 |

受け取るパラメータ（`params.expect` に書くもの）：`params[:email]`・`params[:password]`（B-13）

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| なし（`user_registration` のテンプレ） | なし | なし | なし | なし | なし |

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
| `app/views/sessions/new.html.erb` | 見出し「ログイン」（ページのタイトルも同じ）、メールアドレス、パスワード、ログインボタン「ログイン」。フォームは `form_with url: session_path, class: "form-box"`（`scope` を付けない）。ラベルは `form.label :email, "メールアドレス"`・`form.label :password, "パスワード"` と文言を直接書く。メールアドレスは `form.email_field :email, value: params[:email], required: true, autocomplete: "email"`、パスワードは `render "password_field", form: form, autocomplete: "current-password"`。フォームの下に、中央ぞろえで「はじめての方は 利用者登録」（「利用者登録」が利用者登録の画面へのリンク。`.form-note`） | ログイン失敗：flash の alert（FL-4） | ラベルは欄の上、欄は幅 100%（U-6） | B-13、F-3、U-2、U-6、LY-5 |

使う共通 partial・CSS の部品（ベースで作ったもの）：`application/_flash`（FL-4）、`application/_password_field`（目のマークで表示を切り替えるパスワード欄。U-15）、`.field`（U-6）、`.button`（U-2）、`.form-note`（フォームの下の導線）

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| system | `spec/system/sessions_spec.rb` | 正常 | 登録済みのメールアドレスとパスワードでログインすると、献立の一覧（`/`）に移り、「ログインしました」が出ること |
| system | `spec/system/sessions_spec.rb` | 正常 | ログインしてからヘッダーの「ログアウト」を押すと、ログイン画面に移り、「ログアウトしました」が出ること |
| system | `spec/system/sessions_spec.rb` | 異常値 | パスワードが違うと、ログインできず、「メールアドレスまたはパスワードが違います」が出ること |
| system | `spec/system/sessions_spec.rb` | 異常値 | 登録されていないメールアドレスでも、同じ「メールアドレスまたはパスワードが違います」が出ること |
| system | `spec/system/sessions_spec.rb` | 権限 | 管理者のメールアドレスとパスワードでは、利用者としてログインできないこと |
| system | `spec/system/sessions_spec.rb` | 権限 | ログインせずに、利用者のログインが要る画面（献立の一覧 `/`）を開くと、ログイン画面（`/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/sessions_controller.rb` | 新規 |
| `app/views/sessions/new.html.erb` | 新規 |
| `spec/system/sessions_spec.rb` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| user_registration | `User` に書く `has_secure_password` と `normalizes :email` |
