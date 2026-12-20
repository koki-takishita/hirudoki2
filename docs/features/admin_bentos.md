# 管理：弁当の管理（admin_bentos）

- 仕様書の節：2-1、3-7、4（弁当）
- 状態：実装済み（2026/12/20）

書き方のルール
- 仕様書から決められない所は「？」と書く。推測で埋めない
- 該当しない欄は「なし」と書く。空欄のままにしない（空欄と「？」は、実装が止まる）
- 「パターン」の列には `docs/patterns.md` の ID を書く（例：`F-2`）
- 名前は `docs/schema.md` と、そこから規約で決まるもの（`B-14`）

## 1. URL / routes

詳細（show）の画面は作らない（仕様書は「登録・編集・削除できる」）。

| メソッドと URL | コントローラー#アクション | ログイン | パターン |
|---|---|---|---|
| `GET /admin/bentos` | `Admin::BentosController#index` | 管理者 | B-1 |
| `GET /admin/bentos/new` | `Admin::BentosController#new` | 管理者 | B-1 |
| `POST /admin/bentos` | `Admin::BentosController#create` | 管理者 | B-1 |
| `GET /admin/bentos/:id/edit` | `Admin::BentosController#edit` | 管理者 | B-1 |
| `PATCH /admin/bentos/:id` | `Admin::BentosController#update` | 管理者 | B-1 |
| `DELETE /admin/bentos/:id` | `Admin::BentosController#destroy` | 管理者 | B-1 |

`config/routes.rb` に書く行（ベースで書き済みなら「ベースで作成済み」）：

```ruby
namespace :admin do
  resources :bentos, only: %i[index new create edit update destroy]
end
```

## 2. controller

| コントローラー（ファイル） | アクション（7つのどれか） | やること（呼ぶモデルのメソッド、成功時の移動先と flash、失敗時の表示） | パターン |
|---|---|---|---|
| `app/controllers/admin/bentos_controller.rb` | index | `Bento` を出す（販売中も非販売も）。並び順は `display_order` の小さい順、同じなら `id` の小さい順。ページ送りは 20件（L-4） | L-1 |
| `app/controllers/admin/bentos_controller.rb` | new | 空の `Bento` を作り、フォームを出す | F-1 |
| `app/controllers/admin/bentos_controller.rb` | create | 保存する。成功：一覧へ、notice「弁当を登録しました」。失敗：new を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/bentos_controller.rb` | edit | `Bento.find(params.expect(:id))`（rubocop の `Rails/StrongParametersExpect` に合わせる。update・destroy も同じ） | F-1、B-4 |
| `app/controllers/admin/bentos_controller.rb` | update | 更新する。成功：一覧へ、notice「弁当を更新しました」。失敗：edit を 422 で描く | F-2、FL-1、FL-2 |
| `app/controllers/admin/bentos_controller.rb` | destroy | 削除する。成功：一覧へ、notice「弁当を削除しました」。日別献立から参照されていて削除できないとき：一覧へ、alert はモデルのエラー（既定の「日別献立が存在しているので削除できません」） | F-6、FL-1、FL-3 |

受け取るパラメータ（`params.expect` に書くもの）：`bento: %i[name description bento_type price on_sale display_order image]`

## 3. model

### カラム

| モデル（テーブル） | カラム | 型 | NULL | 既定値 | DB 制約（一意・外部キー・check） |
|---|---|---|---|---|---|
| `Bento`（`bentos`） | `docs/schema.md` の「弁当」のとおり | 同左 | 同左 | 同左 | 同左 |

### バリデーション

| モデル | 項目 | ルール（必須・長さ・範囲・形式・一意） | エラーメッセージ | パターン |
|---|---|---|---|---|
| `Bento` | `name` | 必須。前後の空白を除く。50文字まで | 既定 | V-1、V-4 |
| `Bento` | `description` | 任意。1000文字まで | 既定 | V-1 |
| `Bento` | `bento_type` | enum（`japanese`／`western`／`chinese`／`healthy`）、`validate: true` | 既定 | V-3 |
| `Bento` | `price` | 必須。整数。0〜99,999 | 既定 | V-1、V-2 |
| `Bento` | `display_order` | 必須。整数。0〜9,999 | 既定 | V-1、V-2 |
| `Bento` | `image` | 任意。JPEG・PNG・WebP、15MB まで | 「は JPEG・PNG・WebP のいずれかにしてください」「は 15MB 以下にしてください」 | U-8 |

### 関連

| モデル | 関連（`belongs_to`・`has_many` と `dependent:`） |
|---|---|
| `Bento` | `has_many :daily_menus, dependent: :restrict_with_error`（日別献立から参照されている弁当は削除できない。注文は日別献立を通して弁当を参照する） |
| `Bento` | `has_one_attached :image`。variant は `thumb`（192×144。一覧用）と `large`（800×600。詳細用） |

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
| `app/views/admin/bentos/index.html.erb` | 見出し「弁当」、その右に登録画面へのリンク「＋ 弁当を登録する」、弁当の一覧（表。列は 画像（`thumb`。無ければ「画像なし」の枠）、弁当名（編集へのリンク）、弁当タイプ、価格（税抜。「650円」の形。`number_to_currency(価格, precision: 0)`。B-7 から `unit: "¥"` を外す）、販売（「販売中」「非販売」のバッジ）、表示順、操作）、操作の列に削除ボタン「削除」（確認の文言「「（弁当名）」を削除します。よろしいですか？」）、ページ送り | 0件：「弁当はまだありません」 | 表のまま、表の中だけ横にスクロール（U-4） | L-4、L-5、F-5、U-2、U-4、U-5、U-7、U-8、U-13、B-7、LY-5、LY-6 |
| `app/views/admin/bentos/new.html.erb` | 一覧へ戻るリンク「‹ 弁当の一覧へ」、見出し「弁当の登録」、フォーム | なし | なし | LY-5 |
| `app/views/admin/bentos/edit.html.erb` | 一覧へ戻るリンク「‹ 弁当の一覧へ」、見出し「弁当の編集」、フォーム | なし | なし | LY-5 |
| `app/views/admin/bentos/_form.html.erb` | 弁当名、説明、弁当タイプ、価格、販売フラグ（ラジオボタン：販売中／非販売。欄の下に「販売しない弁当は、利用者の献立一覧に表示されません」）、表示順（欄の下に「小さい数字ほど、献立一覧で上に表示されます」）、画像（ファイル欄の上に今の画像を `thumb thumb-large` で。今の画像は、保存済みのときだけ出す＝`bento.image.persisted?`。U-8 の `attached?` だと、画像のエラーでフォームを描き直すときに、保存前の画像を出そうとして落ちる。無ければ「画像なし」の枠）、送信ボタン「保存する」 | エラーは各項目の下。文言は 既定と、3 の表の画像の文言 | ラベルは欄の上、欄は幅 100%（U-6） | F-1、F-3、U-2、U-6、U-8、V-5 |

デザイン（見た目と「？」の文言の元。出すものは上の表が決め、表に無い要素は作らずに止まる。クラス名の読み替えは `docs/base.md` の 8-2）：`docs/design/admin-bentos.dc.html`、`docs/design/admin-bento-form.dc.html`、`docs/design/admin-bentos-delete-error.dc.html`、`docs/design/admin-m-bentos.dc.html`、`docs/design/admin-m-bento-form.dc.html`、`docs/design/admin-m-bentos-delete-error.dc.html`

## 5. rspec

区分は「正常」「異常値」「権限」「境界」。何を書くかは `docs/patterns.md` の T-1・T-3 に従う。

- system spec の「正常」は、必ず1行以上書く
- 「異常値」「境界」は、自分で実装した部分（カスタムバリデーション、scope、モデルのメソッド、ヘルパー）に書く
- Rails 標準のバリデーションだけの項目（必須・長さ・範囲・一意）は、既定では書かない。業務上とくに重要で、テストすると決めたものだけ行を書く（今回は無い）
- 本人のものだけを扱う機能は、「権限」（他人の ID）を必ず1行書く

| 種類 | ファイル | 区分 | ケース（何を入れると、何が起きるか） |
|---|---|---|---|
| model | `spec/models/bento_spec.rb` | 異常値 | 画像（JPEG・PNG・WebP）は保存でき、画像でないファイルは保存できないこと |
| model | `spec/models/bento_spec.rb` | 異常値 | 拡張子だけ画像のファイルを付けると保存できないこと |
| model | `spec/models/bento_spec.rb` | 境界 | 上限のサイズ（15MB）ちょうどの画像は保存でき、超える画像は保存できないこと |
| system | `spec/system/admin/bentos_spec.rb` | 正常 | 弁当名・弁当タイプ・価格・表示順・画像を入れて登録すると、一覧に入力した値が出て、「弁当を登録しました」が出ること |
| system | `spec/system/admin/bentos_spec.rb` | 正常 | 弁当を編集すると、一覧に変更後の値が出ること |
| system | `spec/system/admin/bentos_spec.rb` | 正常 | 販売中の弁当を非販売に切り替えられること（編集画面のラジオボタン） |
| system | `spec/system/admin/bentos_spec.rb` | 正常 | 日別献立から参照されていない弁当を削除すると、一覧から消え、ほかの弁当は残ること |
| system | `spec/system/admin/bentos_spec.rb` | 異常値 | 日別献立から参照されている弁当を削除しようとすると、削除されず、「日別献立が存在しているので削除できません」が出ること |
| system | `spec/system/admin/bentos_spec.rb` | 権限 | ログインせずに一覧を開くと、管理者のログイン画面（`/admin/session/new`）に移り、「ログインしてください」が出ること |

## 6. 触るファイル

ここにないファイルは変更しない。ベースで作成済みのファイルを読むだけなら書かない。

| ファイル | 新規 ／ 変更 |
|---|---|
| `app/controllers/admin/bentos_controller.rb` | 新規 |
| `app/views/admin/bentos/`（index・new・edit・_form） | 新規 |
| `app/models/bento.rb` | 変更 |
| `app/assets/stylesheets/components/no_image.css`（`.thumb` を 40×40 から 56×42 に。4:3 の画像の左右が切れないようにする） | 変更 |
| `config/locales/ja.yml`（`activerecord.attributes.bento.daily_menus: 日別献立`。削除できないときの文言に出る関連の名前） | 変更 |
| `spec/models/bento_spec.rb` | 新規（先に `menus` が入っていれば変更） |
| `spec/system/admin/bentos_spec.rb` | 新規 |
| `spec/fixtures/files/sample.jpg` | 新規 |

## 7. 依存する機能

| 機能（英語名） | 何に依存するか（モデル・画面・ログインなど） |
|---|---|
| admin_login | 管理者のログイン |
