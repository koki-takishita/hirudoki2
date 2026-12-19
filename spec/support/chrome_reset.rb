# Capybara 3.40.0 は、example の後始末で CDP の Storage.clearDataForOrigin を origin "*" で送る。
# 新しい Chrome はこれを「* is not a valid URL」で断るので、同じ目的のコマンド（クッキーを全部消す）に置き換える
module ChromeResetWithoutWildcardOrigin
  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)
