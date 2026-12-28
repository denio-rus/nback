import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult, resultHtml } from "controllers/games/base"

export default class extends Controller {
  static targets = ["stimulus", "status", "startBtn", "matchBtn", "hits", "misses", "falseAlarms", "liveStats", "serverResult"]
  static values = {
    submitUrl: String,
    messages: Object,
    completionMessage: String,
    n: Number,
    stimulusDuration: Number,
    sequence: Array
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
    this.hitCount = 0
    this.missCount = 0
    this.falseAlarmCount = 0
    this.trials = []
    this.isGameActive = false
    this.isTrialActive = false
    this.hasAnswered = false
    this.expectedMatch = false
    this.startBtnTarget.hidden = false
    this.startBtnTarget.disabled = false
    this.matchBtnTarget.hidden = true
    this.matchBtnTarget.disabled = true
    this.liveStatsTarget.hidden = false
    this.serverResultTarget.innerHTML = ""
    this.updateStats()
  }

  start() {
    this.resetGame()
    this.isGameActive = true
    this.startBtnTarget.hidden = true
    this.matchBtnTarget.hidden = false
    this.matchBtnTarget.disabled = true
    this.statusTarget.textContent = this.message("started")
    this.timers.set(() => this.showNextStimulus(), 1200)
  }

  showNextStimulus() {
    if (!this.isGameActive || this.currentIndex >= this.sequenceValue.length) {
      this.finish()
      return
    }

    this.hasAnswered = false
    const current = this.sequenceValue[this.currentIndex]
    const previous = this.sequenceValue[this.currentIndex - this.nValue]
    this.expectedMatch = this.currentIndex >= this.nValue && current === previous
    this.isTrialActive = true
    this.matchBtnTarget.disabled = false

    this.stimulusTarget.textContent = current
    this.stimulusTarget.classList.remove("animate-pop")
    void this.stimulusTarget.offsetWidth
    this.stimulusTarget.classList.add("animate-pop")

    this.timers.set(() => {
      this.isTrialActive = false
      this.matchBtnTarget.disabled = true
      this.checkIfMissed()
      this.stimulusTarget.textContent = "?"
      this.stimulusTarget.classList.remove("scale-110", "ring-4", "ring-accent")
      this.currentIndex++
      this.showNextStimulus()
    }, this.stimulusDurationValue)
  }

  recordTrial() {
    this.trials.push({ pressed: this.hasAnswered })
  }

  checkIfMissed() {
    if (!this.hasAnswered && this.expectedMatch) {
      this.missCount++
      this.flash("!bg-danger")
    }

    this.recordTrial()
    this.updateStats()
  }

  match() {
    if (!this.isGameActive || !this.isTrialActive || this.hasAnswered) return

    this.hasAnswered = true
    if (this.expectedMatch) {
      this.hitCount++
      this.flash("!bg-success")
    } else {
      this.falseAlarmCount++
      this.flash("!bg-danger")
    }

    this.updateStats()
  }

  flash(colorClass) {
    this.stimulusTarget.classList.add(colorClass)
    this.timers.set(() => this.stimulusTarget.classList.remove(colorClass), 300)
  }

  finish() {
    this.isGameActive = false
    this.isTrialActive = false
    this.startBtnTarget.hidden = true
    this.matchBtnTarget.hidden = true
    this.matchBtnTarget.disabled = true
    // Live counters are in-play feedback only; the server result is the final figure.
    this.liveStatsTarget.hidden = true
    this.statusTarget.textContent = this.message("saving")
    this.saveResults()
  }

  updateStats() {
    this.hitsTarget.textContent = this.hitCount
    this.missesTarget.textContent = this.missCount
    this.falseAlarmsTarget.textContent = this.falseAlarmCount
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
