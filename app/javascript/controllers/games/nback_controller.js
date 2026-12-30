import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult, resultHtml } from "controllers/games/base"

export default class extends Controller {
  static targets = ["stimulus", "status", "startBtn", "matchBtn", "progress", "progressFill", "serverResult"]
  static values = {
    submitUrl: String,
    messages: Object,
    completionMessage: String,
    stimulusDuration: Number,
    sequence: Array,
    n: Number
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
    this.trials = []
    this.isGameActive = false
    this.isTrialActive = false
    this.hasAnswered = false
    this.expectedMatch = false
    if (this.feedbackTimer) this.timers.clear(this.feedbackTimer)
    this.feedbackTimer = null
    this.stimulusTarget.classList.remove("!bg-success", "!bg-danger")
    this.startBtnTarget.hidden = false
    this.startBtnTarget.disabled = false
    this.matchBtnTarget.hidden = true
    this.matchBtnTarget.disabled = true
    this.progressTarget.hidden = true
    this.updateProgress(0)
    this.serverResultTarget.innerHTML = ""
  }

  start() {
    this.resetGame()
    this.isGameActive = true
    this.startBtnTarget.hidden = true
    this.matchBtnTarget.hidden = false
    this.matchBtnTarget.disabled = true
    this.progressTarget.hidden = false
    this.statusTarget.textContent = this.message("started")
    this.timers.set(() => this.showNextStimulus(), 1200)
  }

  showNextStimulus() {
    if (!this.isGameActive || this.currentIndex >= this.sequenceValue.length) {
      this.finish()
      return
    }

    this.hasAnswered = false
    if (this.feedbackTimer) this.timers.clear(this.feedbackTimer)
    this.feedbackTimer = null
    this.stimulusTarget.classList.remove("!bg-success", "!bg-danger")
    const current = this.sequenceValue[this.currentIndex]
    this.expectedMatch = this.currentIndex >= this.nValue &&
      current === this.sequenceValue[this.currentIndex - this.nValue]
    this.isTrialActive = true
    this.matchBtnTarget.disabled = false

    this.stimulusTarget.textContent = current
    this.stimulusTarget.classList.remove("animate-pop")
    void this.stimulusTarget.offsetWidth
    this.stimulusTarget.classList.add("animate-pop")

    this.timers.set(() => {
      this.isTrialActive = false
      this.matchBtnTarget.disabled = true
      this.recordTrial()
      this.stimulusTarget.textContent = "?"
      this.stimulusTarget.classList.remove("scale-110", "ring-4", "ring-accent")
      this.currentIndex++
      this.updateProgress(this.currentIndex)
      this.showNextStimulus()
    }, this.stimulusDurationValue)
  }

  recordTrial() {
    this.trials.push({ pressed: this.hasAnswered })
  }

  match() {
    if (!this.isGameActive || !this.isTrialActive || this.hasAnswered) return

    this.hasAnswered = true
    this.flash(this.expectedMatch ? "!bg-success" : "!bg-danger")
  }

  flash(colorClass) {
    this.stimulusTarget.classList.remove("!bg-success", "!bg-danger")
    this.stimulusTarget.classList.add(colorClass)
    if (this.feedbackTimer) this.timers.clear(this.feedbackTimer)
    this.feedbackTimer = this.timers.set(() => {
      this.stimulusTarget.classList.remove(colorClass)
      this.feedbackTimer = null
    }, 300)
  }

  finish() {
    this.isGameActive = false
    this.isTrialActive = false
    this.startBtnTarget.hidden = true
    this.matchBtnTarget.hidden = true
    this.matchBtnTarget.disabled = true
    this.progressTarget.hidden = true
    this.statusTarget.textContent = this.message("saving")
    this.saveResults()
  }

  updateProgress(completed) {
    const percentage = Math.round((completed / this.sequenceValue.length) * 100)
    this.progressFillTarget.style.width = `${percentage}%`
    this.progressTarget.setAttribute("aria-valuenow", percentage)
  }

  // The server validates every response against the sequence stored for this session.
  // States: running -> submitting -> completed | submission_failed.
  async saveResults() {
    const response = await submitResult(this.submitUrlValue, { trials: this.trials })
    if (this.disconnected) return

    const html = resultHtml(response)
    if (html === null) {
      this.statusTarget.textContent = this.message("submission_failed")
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
