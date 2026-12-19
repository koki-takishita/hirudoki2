import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "button", "showIcon", "hideIcon"]

  toggle() {
    const visible = this.inputTarget.type === "password"

    this.inputTarget.type = visible ? "text" : "password"
    this.buttonTarget.setAttribute("aria-label", visible ? "パスワードを隠す" : "パスワードを表示する")
    this.showIconTarget.hidden = visible
    this.hideIconTarget.hidden = !visible
  }
}
