@AGENTS.md

# Claude Code での進め方

- 機能の作業を頼まれたら、AGENTS.md の「作業の流れ」の Skill を必ず使う。Skill を通さずに実装を始めない
- 「止まるルール」に当たったら、決まっていない項目を、案を1つと理由を付けて返して終える。選択肢だけを並べて聞かない。人が決めるまで、案のとおりに作らない
- Hook（`.claude/hooks/`）に止められたら、メッセージの「代わりにどうするか」に従う。Hook・`.rubocop.yml`・テストを緩めて通さない
- コミットは、人に頼まれたときだけ行う。push はしない

## Hook がやること

| いつ | 何を | ファイル |
|---|---|---|
| 書き込みの前 | `app/services` など Rails が用意していないフォルダ、`*_service.rb` などへの書き込みを止める | `.claude/hooks/guard_files.rb` |
| 編集の後 | 7アクション以外のアクション定義と、`member`・`collection` などのルートを見つけたら差し戻す | `.claude/hooks/guard_actions.rb` |
| 編集の後 | 編集したファイルに `bin/rubocop -a`、対応する spec を実行 | `.claude/hooks/lint_and_test.rb` |
| 終了の前 | 設計のルールを全体で確かめ、rubocop と rspec の全体を実行 | `.claude/hooks/run_tests_before_stop.rb` |

Rails アプリがまだ無い（`bin/rubocop`・`Gemfile` が無い）あいだは、Lint とテストは何もせず通る。
