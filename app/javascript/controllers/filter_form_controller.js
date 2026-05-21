import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["search"];
  static values = { delay: { type: Number, default: 300 } };

  connect() {
    this.timeoutId = null;
  }

  submitNow() {
    this.element.requestSubmit();
  }

  submitDebounced() {
    if (this.timeoutId) clearTimeout(this.timeoutId);

    this.timeoutId = setTimeout(() => {
      this.submitNow();
    }, this.delayValue);
  }
}
