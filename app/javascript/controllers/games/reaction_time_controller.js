import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult } from "controllers/games/base"

export default class extends Controller {
  static targets = ["circle", "status", "results", "startBtn", "retryBtn"]
  static values = {
    submitUrl: String,
    nextForeperiodUrl: String,
    messages: Object,
    practiceTrials: Number,
    measuredTrials: Number,
    responseTimeout: Number
  }

  connect() {
    this.timers = createTimers()
    this.currentTrial = 0
    this.practiceTrial = 0
    this.results = []
    this.phase = "idle"
    this.trialToken = 0
    this.startTime = null
    this.timeout = null
    this.currentIsPractice = false
    this.retryBtnTarget.hidden = true

    this.boundKeyHandler = this.handleKeyDown.bind(this)
  }

  disconnect() {
    this.timers.clearAll()
    this.disconnectKeyboard()
  }

  start() {
    this.timers.clearAll()
    this.startBtnTarget.disabled = true
    this.retryBtnTarget.hidden = true
    this.results = []
    this.currentTrial = 0
    this.practiceTrial = 0
    this.resultsTarget.innerHTML = ""
    this.phase = "idle"

    this.statusTarget.textContent = this.message("get_ready")

    this.timers.set(() => {
      this.connectKeyboard()
      this.runNextTrial()
    }, 1000)
  }

  async runNextTrial() {
    if (this.practiceTrial >= this.practiceTrialsValue &&
        this.currentTrial >= this.measuredTrialsValue) {
      this.finish()
      return
    }

    this.currentIsPractice = this.practiceTrial < this.practiceTrialsValue
    if (this.currentIsPractice) {
      this.practiceTrial++
      this.statusTarget.textContent = this.message("practice_trial", {
        current: this.practiceTrial,
        total: this.practiceTrialsValue
      })
    } else {
      this.currentTrial++
      this.statusTarget.textContent = this.message("trial", {
        current: this.currentTrial,
        total: this.measuredTrialsValue
      })
    }

    this.phase = "foreperiod"
    this.showCircleIdle()
    const token = ++this.trialToken

    try {
      const foreperiod = await this.fetchForeperiod()
      if (token !== this.trialToken || this.phase !== "foreperiod") return

      this.timers.set(() => {
        if (token !== this.trialToken || this.phase !== "foreperiod") return

        this.phase = "signal"
        this.showCircleGo()
        this.startTime = performance.now()
        this.timeout = this.timers.set(() => this.handleMiss(), this.responseTimeoutValue)
      }, foreperiod)
    } catch (_error) {
      if (token !== this.trialToken) return

      this.phase = "error"
      this.disconnectKeyboard()
      this.statusTarget.textContent = this.message("foreperiod_error")
      this.startBtnTarget.disabled = false
    }
  }

  async fetchForeperiod() {
    const response = await fetch(this.nextForeperiodUrlValue, {
      headers: { Accept: "application/json" },
      cache: "no-store"
    })
    if (!response.ok) throw new Error("Could not fetch the next foreperiod")

    const body = await response.json()
    if (!Number.isInteger(body.foreperiod_ms) || body.foreperiod_ms < 0) {
      throw new Error("Invalid foreperiod")
    }

    return body.foreperiod_ms
  }

  handleKeyDown(event) {
    if (event.code !== "Space" || event.repeat) return
    if (this.phase !== "foreperiod" && this.phase !== "signal") return

    event.preventDefault()

    if (this.phase === "foreperiod") {
      this.completeTrial({ rt_ms: null, false_start: true })
      return
    }

    this.completeTrial({
      rt_ms: Math.round(performance.now() - this.startTime),
      false_start: false
    })
  }

  handleMiss() {
    if (this.phase !== "signal") return

    this.completeTrial({ rt_ms: null, false_start: false })
  }

  completeTrial(trial) {
    this.trialToken++
    this.timers.clear(this.timeout)
    this.timeout = null
    this.phase = "completed"
    this.showCircleIdle()

    if (this.currentIsPractice) {
      this.addResult(trial, true)
    } else {
      this.results.push(trial)
      this.addResult(trial, false)
    }

    this.timers.set(() => this.runNextTrial(), 700)
  }

  addResult(trial, practice) {
    const div = document.createElement("div")
    div.className = "py-2"

    let key
    let vars
    if (trial.false_start) {
      key = practice ? "practice_trial_false_start" : "trial_false_start"
      vars = { n: practice ? this.practiceTrial : this.currentTrial }
    } else if (trial.rt_ms === null) {
      key = practice ? "practice_trial_missed" : "trial_missed"
      vars = { n: practice ? this.practiceTrial : this.currentTrial }
    } else {
      key = practice ? "practice_trial_result" : "trial_result"
      vars = { n: practice ? this.practiceTrial : this.currentTrial, time: trial.rt_ms }
    }

    div.textContent = this.message(key, vars)
    this.resultsTarget.appendChild(div)
  }

  async finish() {
    this.phase = "completed"
    this.disconnectKeyboard()
    this.statusTarget.textContent = this.message("saving")
    const saved = await this.saveResults()
    if (saved) {
      this.statusTarget.textContent = this.message("finished")
    } else {
      this.statusTarget.textContent = this.message("save_failed")
      this.retryBtnTarget.hidden = false
    }
  }

  async retrySave() {
    this.retryBtnTarget.disabled = true
    this.statusTarget.textContent = this.message("saving")
    const saved = await this.saveResults()
    if (saved) {
      this.statusTarget.textContent = this.message("finished")
      this.retryBtnTarget.hidden = true
    } else {
      this.statusTarget.textContent = this.message("save_failed")
      this.retryBtnTarget.disabled = false
    }
  }

  async saveResults() {
    const response = await submitResult(this.submitUrlValue, { trials: this.results })
    return response.ok
  }

  connectKeyboard() {
    document.addEventListener("keydown", this.boundKeyHandler)
  }

  disconnectKeyboard() {
    document.removeEventListener("keydown", this.boundKeyHandler)
  }

  showCircleIdle() {
    this.circleTarget.classList.remove("bg-success")
    this.circleTarget.classList.add("bg-ink-muted")
  }

  showCircleGo() {
    this.circleTarget.classList.remove("bg-ink-muted")
    this.circleTarget.classList.add("bg-success")
  }

  message(key, vars) {
    return t(this.messagesValue, key, vars)
  }
}
