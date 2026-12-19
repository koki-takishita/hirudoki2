# 設計のルール（AGENTS.md「設計思想」）を、ファイルの中身から確かめる
# Rails アプリが無くても動くよう、標準ライブラリだけで書く（古い Ruby でも動く書き方にする）
module DesignRules
  ACTIONS = %w[index show new create edit update destroy].freeze
  APP_DIRS = %w[assets channels controllers helpers javascript jobs mailers models views].freeze
  PATTERN_SUFFIXES = %w[
    services? forms? presenters? decorators? interactors? use_cases?
    repositor(y|ies) polic(y|ies) commands? quer(y|ies) managers? utils?
  ].freeze
  PATTERN_FILE = /_(#{PATTERN_SUFFIXES.join("|")})\.rb\z/.freeze
  ROUTE_VERBS = /\A\s*(get|post|patch|put|delete|match)\b/.freeze

  module_function

  # ファイルの入っている作業フォルダ（main の作業フォルダか、git worktree）。.git のある所まで上って決める
  def work_root(path, fallback)
    dir = File.dirname(path)
    dir = File.dirname(dir) until File.exist?(File.join(dir, ".git")) || dir == File.dirname(dir)
    File.exist?(File.join(dir, ".git")) ? dir : fallback
  end

  # app/ の直下にある、Rails が用意していないフォルダ
  def extra_app_dirs(root)
    app = File.join(root, "app")
    return [] unless File.directory?(app)

    names = Dir.children(app).select { |name| File.directory?(File.join(app, name)) }
    names.reject { |name| name.start_with?(".") } - APP_DIRS
  end

  def controller_file?(relative)
    relative.match?(%r{\Aapp/controllers/.+_controller\.rb\z}) && !relative.start_with?("app/controllers/concerns/")
  end

  # Controller の、7アクション以外の public なメソッド。["行番号: def 名前", ...]
  def controller_violations(path)
    visible = true
    violations = []
    File.readlines(path, encoding: "utf-8").each_with_index do |line, index|
      case line
      when /\A\s*(class|module)\s/ then visible = true
      when /\A\s*(private|protected)\s*(#.*)?\z/ then visible = false
      when /\A\s*public\s*(#.*)?\z/ then visible = true
      when /\A\s*def\s+(?!self\.)([a-z_]\w*[?!=]?)/
        name = Regexp.last_match(1)
        violations << "#{index + 1}: def #{name}" if visible && !ACTIONS.include?(name)
      end
    end
    violations
  end

  # routes.rb の、7アクションの外に出る書き方。["行番号: 中身", ...]
  def route_violations(path)
    violations = []
    File.readlines(path, encoding: "utf-8").each_with_index do |raw, index|
      line = raw.sub(/#.*\z/, "").rstrip
      next if line.strip.empty? || line.include?("rails/health")

      bad =
        if line.match?(/\b(member|collection)\s+do\b/) || line.match?(/\bon:\s*:(member|collection)\b/)
          true
        elsif line.match?(ROUTE_VERBS)
          action = line[/#(\w+)/, 1] || line[/\baction:\s*[:"'](\w+)/, 1]
          !ACTIONS.include?(action)
        end
      violations << "#{index + 1}: #{line.strip}" if bad
    end
    violations
  end

  def controller_message(relative, violations)
    <<~MSG
      #{relative} に、7アクション（#{ACTIONS.join(" / ")}）以外の public なメソッドがあります：
      #{violations.map { |v| "  #{v}" }.join("\n")}
      代わりにどうするか：
      - アクションではないメソッド（パラメータの取り出しなど）は `private` の下に置く
      - 新しい操作なら、機能テンプレに書かれたコントローラーの create / destroy にする（docs/patterns.md B-2）
      - 機能テンプレにそのコントローラーが無ければ、書かずに止まって返す（AGENTS.md「止まるルール」）
    MSG
  end

  def route_message(relative, violations)
    <<~MSG
      #{relative} に、7アクションの外に出るルートがあります：
      #{violations.map { |v| "  #{v}" }.join("\n")}
      代わりにどうするか：
      - `resources` / `resource` と `only:` だけで書く。`member`・`collection`・単発の `get "…"` は書かない（docs/patterns.md B-1）
      - 収まらない操作は、機能テンプレに書かれたコントローラーの create / destroy にする（B-2）
      - 機能テンプレの「1. URL / routes」に無いルートなら、書かずに止まって返す
    MSG
  end

  def app_dir_message(names)
    <<~MSG
      app/ の直下に、Rails が用意していないフォルダがあります：#{names.map { |n| "app/#{n}" }.join("、")}
      Service クラスなどの新しい概念は作りません（AGENTS.md「設計思想」）。
      代わりにどうするか：フォルダを消し、処理は機能テンプレに書かれたモデルのメソッドにする（docs/patterns.md B-3）。
      機能テンプレに置き場所が無ければ、書かずに止まって返す。
    MSG
  end
end
