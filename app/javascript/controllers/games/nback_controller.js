import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult } from "controllers/games/base"

export default class extends Controller {
  static targets = ["stimulus", "status", "startBtn", "matchBtn", "hits", "misses", "falseAlarms"]
  static values = {
    submitUrl: String,
    messages: Object,
    n: Number,
    stimulusDuration: Number,
    sequence: Array
  }

  connect() {
    this.timers = createTimers()
    this.resetGame()
  }

  disconnect() {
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
    this.matchBtnTarget.disabled = true
    this.updateStats()
  }

  start() {
    this.resetGame()
    this.isGameActive = true
    this.startBtnTarget.disabled = true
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
    this.startBtnTarget.disabled = true
    this.matchBtnTarget.disabled = true
    this.statusTarget.textContent = this.message("saving")
    this.saveResults()
  }

  updateStats() {
    this.hitsTarget.textContent = this.hitCount
    this.missesTarget.textContent = this.missCount
    this.falseAlarmsTarget.textContent = this.falseAlarmCount
  }

  // The server validates every response against the sequence stored for this session.
  async saveResults() {
    const response = await submitResult(this.submitUrlValue, { trials: this.trials })
    if (!response.ok) {
      this.statusTarget.textContent = this.message("submission_failed")
      return
    }

    this.statusTarget.textContent = this.message("finished", {
      hits: this.hitCount,
      misses: this.missCount,
      false_alarms: this.falseAlarmCount
    })
  }

  message(key, vars) {
    return t(this.messagesValue, key, vars)
  }
}
