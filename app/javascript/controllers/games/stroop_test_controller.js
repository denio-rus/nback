import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult, resultHtml } from "controllers/games/base"

export default class extends Controller {
  static targets = ["stimulus", "status", "buttonsContainer", "colorBtn", "startBtn", "correct", "errors", "liveStats", "serverResult"]
  static values = {
    submitUrl: String,
    messages: Object,
    completionMessage: String,
    sequence: Array,
    stimulusDuration: Number
  }

  connect() {
    this.disconnected = false
    this.timers = createTimers()
    this.resetGame()
  }

  disconnect() {
    this.disconnected = true
    this.timers.clearAll()
  }

  resetGame() {
    this.currentIndex = 0
    this.correctCount = 0
    this.errorCount = 0
    this.trials = []
    this.shownAt = null
    this.isGameActive = false
    this.hasAnswered = false
    this.currentColor = null
    this.liveStatsTarget.hidden = false
    this.serverResultTarget.innerHTML = ""
    this.updateStats()
  }

  start() {
    this.resetGame()
    this.isGameActive = true
    this.startBtnTarget.classList.add("hidden")
    this.buttonsContainerTarget.classList.remove("hidden")
    this.buttonsContainerTarget.disabled = false
    this.disableButtons()
    this.statusTarget.textContent = this.message("started")
    this.timers.set(() => this.showNextStimulus(), 1000)
  }

  showNextStimulus() {
    if (!this.isGameActive || this.currentIndex >= this.sequenceValue.length) {
      this.finish()
      return
    }

    this.hasAnswered = false
    const current = this.sequenceValue[this.currentIndex]
    this.currentColor = current.ink_color
    this.stimulusTarget.textContent = current.word
    this.paintStimulus(this.currentColor)

    this.stimulusTarget.classList.remove("animate-pop")
    void this.stimulusTarget.offsetWidth
    this.stimulusTarget.classList.add("animate-pop")

    this.enableButtons()
    this.shownAt = performance.now()

    this.timers.set(() => {
      this.checkIfMissed()
      this.stimulusTarget.textContent = "?"
      this.stimulusTarget.classList.remove("scale-110", "ring-4", "ring-success", "ring-danger")
      this.currentIndex++
      this.showNextStimulus()
    }, this.stimulusDurationValue)
  }

  selectColor(event) {
    if (!this.isGameActive || this.hasAnswered) return

    const reactionTime = Math.round(performance.now() - this.shownAt)
    if (reactionTime > this.stimulusDurationValue) return

    const selectedColor = event.currentTarget.dataset.color
    this.hasAnswered = true
    this.trials.push({
      rt_ms: reactionTime,
      answer: selectedColor
    })

    if (this.currentColor !== selectedColor) {
      this.errorCount++
      this.flash("ring-danger")
    } else {
      this.correctCount++
      this.flash("ring-success")
    }

    this.updateStats()
    this.disableButtons()
  }

  checkIfMissed() {
    if (this.hasAnswered) return

    this.trials.push({ rt_ms: null, answer: null })
    this.errorCount++
    this.flash("ring-danger")
    this.updateStats()
  }

  updateStats() {
    this.correctTarget.textContent = this.correctCount
    this.errorsTarget.textContent = this.errorCount
  }

  finish() {
    this.isGameActive = false
    // Live counters are in-play feedback only; the server result is the final figure.
    this.liveStatsTarget.hidden = true
    this.statusTarget.textContent = this.message("saving")
    this.saveResults()
  }

  disableButtons() {
    this.colorBtnTargets.forEach(btn => btn.disabled = true)
  }

  enableButtons() {
    this.colorBtnTargets.forEach(btn => btn.disabled = false)
  }

  flash(colorClass) {
    this.stimulusTarget.classList.add("ring-4", colorClass)
    this.timers.set(() => this.stimulusTarget.classList.remove("ring-4", colorClass), 300)
  }

  paintStimulus(colorName) {
    const classes = {
      red: "text-stimulus-red",
      green: "text-stimulus-green",
      blue: "text-stimulus-blue",
      yellow: "text-stimulus-yellow"
    }
    this.stimulusTarget.classList.remove(...Object.values(classes))
    const colorClass = classes[colorName?.toLowerCase()]
    if (colorClass) this.stimulusTarget.classList.add(colorClass)
  }

  async saveResults() {
    const response = await submitResult(this.submitUrlValue, { trials: this.trials })
    if (this.disconnected) return

    const html = resultHtml(response)
    if (html === null) {
      this.statusTarget.textContent = this.message("save_failed")
      return
    }

    // html is server-rendered ERB output returned by resultHtml, so it is trusted.
    this.serverResultTarget.innerHTML = html
    this.statusTarget.textContent = this.completionMessageValue
  }

  message(key, vars) {
    return t(this.messagesValue, key, vars)
  }
}
