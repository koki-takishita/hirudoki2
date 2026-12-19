require "rails_helper"

# 設計のルールを、普通のテストとして止める（AGENTS.md「設計思想」）
# build-base が spec/architecture_spec.rb に写す
RSpec.describe "アーキテクチャ" do # rubocop:disable RSpec/DescribeClass
  def lines_matching(glob, pattern)
    Rails.root.glob(glob).flat_map do |path|
      path.each_line.with_index(1).filter_map do |line, number|
        "#{path.relative_path_from(Rails.root)}:#{number}: #{line.strip}" if line.match?(pattern)
      end
    end
  end

  it "7アクション以外のルートがない" do
    allowed = %w[index show new create edit update destroy]
    ignored_prefixes = %w[rails/ active_storage/ action_mailbox/ turbo/]

    violations = Rails.application.routes.routes.filter_map do |route|
      controller = route.defaults[:controller].to_s
      action = route.defaults[:action].to_s
      next if controller.empty? || allowed.include?(action)
      next if ignored_prefixes.any? { |prefix| controller.start_with?(prefix) }

      "#{controller}##{action}"
    end

    expect(violations).to be_empty, <<~MSG
      7アクション以外のルートがあります：#{violations.join(", ")}
      機能テンプレに書かれたコントローラーの create / destroy にしてください（docs/patterns.md B-2）
    MSG
  end

  it "app/ の直下は Rails が用意したフォルダだけ" do
    allowed = %w[assets channels controllers helpers javascript jobs mailers models views]
    names = Rails.root.join("app").children.select(&:directory?).map { |child| child.basename.to_s }
    extra = names.reject { |name| name.start_with?(".") } - allowed

    expect(extra).to be_empty, <<~MSG
      app/ の直下に Rails が用意していないフォルダがあります：#{extra.join(", ")}
      処理は app/models に置いてください（docs/patterns.md B-3）
    MSG
  end

  it "Service などの、用意していないパターンの名前のクラスがない" do
    suffixes = %w[
      Services? Forms? Presenters? Decorators? Interactors? UseCases?
      Repositor(y|ies) Polic(y|ies) Commands? Quer(y|ies) Managers? Utils?
    ].join("|")
    violations = lines_matching("app/**/*.rb", /^\s*(class|module)\s+\S*(#{suffixes})\b/)

    expect(violations).to be_empty, <<~MSG
      用意していないパターンの名前のクラスがあります：
      #{violations.join("\n")}
      機能テンプレに書かれたモデル・コントローラーだけを作ってください
    MSG
  end

  it "default_scope を使っていない" do
    violations = lines_matching("app/**/*.rb", /\bdefault_scope\b/)

    expect(violations).to be_empty, <<~MSG
      default_scope があります：
      #{violations.join("\n")}
      名前の付いた scope を、使う場所で呼んでください（docs/patterns.md L-1）
    MSG
  end

  it "ビューに script タグ・onclick などの属性・style 属性を書いていない" do
    pattern = /<script\b|\s(on[a-z]+|style)=["']|\b(on[a-z]+|style):\s*["']/i
    violations = lines_matching("app/{views,helpers}/**/*.{erb,rb}", pattern)

    expect(violations).to be_empty, <<~MSG
      ビューに script タグ・on〜 属性・style 属性があります：
      #{violations.join("\n")}
      見た目は CSS のクラスに書いてください（docs/patterns.md U-1）
    MSG
  end
end
