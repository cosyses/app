import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['count']
  declare readonly countTarget: HTMLElement

  increase() {
    this.countTarget.textContent = String(Number(this.countTarget.textContent) + 1)
  }
}
