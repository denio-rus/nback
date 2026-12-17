import { Controller } from "@hotwired/stimulus"
import { t, createTimers, submitResult, resultHtml } from "controllers/games/base"

export default class extends Controller {
  static targets = ["circle", "status", "results", "serverResult", "startBtn"]
  static values = {
    submitUrl: String,
    messages: Object,
    setup: Object
  }

  connect() {
    this.timers = createTimers()
    this.boundKeyHandler = this.handleKeyDown.bind(this)
    this.state = "ready"
    this.submitting = false
    this.disconnected = false
  }

  disconnect() {
    this.disconnected = true
    this.timers.clearAll()
    this.disconnectKeyboard()
  }

  start() {
    if (this.state !== "ready") return

    this.startBtnTarget.disabled = true
    this.results = []
    this.practiceIndex = 0
    this.currentTrial = 0
    this.resultsTarget.innerHTML = ""
    this.resultsTarget.hidden = false
    this.serverResultTarget.innerHTML = ""
    this.statusTarget.textContent = this.message("get_ready")
    this.connectKeyboard()

    this.timers.set(() => this.runPracticeTrial(), 700)
  }

  runPracticeTrial() {
    if (this.practiceIndex >= this.setupValue.practice_intervals.length) {
      this.statusTarget.textContent = this.message("measured_ready")
      this.timers.set(() => this.runNextTrial(), 700)
      return
    }

    this.practiceIndex++
    this.statusTarget.textContent = this.message("practice_trial", {
      current: this.practiceIndex,
      total: this.setupValue.practice_intervals.length
    })
    this.runTrial(this.setupValue.practice_intervals[this.practiceIndex - 1], true)
  }

  runNextTrial() {
    if (this.currentTrial >= this.setupValue.intervals.length) {
      this.finish()
      return
    }

    this.currentTrial++
    this.statusTarget.textContent = this.message("trial", {
      current: this.currentTrial,
      total: this.setupValue.intervals.length
    })
    this.runTrial(this.setupValue.intervals[this.currentTrial - 1], false)
  }

  runTrial(foreperiod, practice) {
    this.state = "waiting_for_signal"
    this.isPracticeTrial = practice
    this.trialStartedAt = performance.now()
    this.signalOnsetMs = null
    this.showCircleIdle()

    this.signalTimer = this.timers.set(() => {
      this.signalOnsetMs = Math.round(performance.now() - this.trialStartedAt)
      this.showCircleGo()
      this.state = "accepting_response"
      this.responseTimer = this.timers.set(() => this.completeTrial("miss", practice), 2000)
    }, foreperiod)
  }

  handleKeyDown(event) {
    if (event.code !== "Space" || !["waiting_for_signal", "accepting_response"].includes(this.state)) return
    event.preventDefault()
    this.completeTrial("response", this.isPracticeTrial)
  }

  completeTrial(kind, practice) {
    if (!["waiting_for_signal", "accepting_response"].includes(this.state)) return

    this.timers.clear(this.signalTimer)
    this.timers.clear(this.responseTimer)
    const responseMs = kind === "response" ? Math.round(performance.now() - this.trialStartedAt) : null
    const signalOnsetMs = this.signalOnsetMs
    const outcome = kind === "miss" ? "miss" : signalOnsetMs === null ? "false_start" : "valid"
    const reactionTime = outcome === "valid" ? responseMs - signalOnsetMs : null

    this.state = "trial_completed"
    this.showCircleIdle()

    if (practice) {
      this.addPracticeResult(outcome)
      this.timers.set(() => this.runPracticeTrial(), 700)
      return
    }

    this.results.push({ signal_onset_ms: signalOnsetMs, response_ms: responseMs })
    this.addResult(outcome, reactionTime)
    this.timers.set(() => this.runNextTrial(), 700)
  }

  showCircleIdle() {
    this.circleTarget.classList.remove("bg-success")
    this.circleTarget.classList.add("bg-ink-muted")
  }

  showCircleGo() {
    this.circleTarget.classList.remove("bg-ink-muted")
    this.circleTarget.classList.add("bg-success")
  }

  addPracticeResult(outcome) {
    const key = outcome === "valid" ? "practice_valid" : outcome === "miss" ? "practice_missed" : "practice_false_start"
    this.appendResult(this.message(key))
  }

  addResult(outcome, time) {
    const key = outcome === "valid" ? "trial_result" : outcome === "miss" ? "trial_missed" : "trial_false_start"
    this.appendResult(this.message(key, { n: this.currentTrial, time }))
  }

  appendResult(message) {
    const div = document.createElement("div")
    div.className = "py-2"
    div.textContent = message
    this.resultsTarget.appendChild(div)
  }

  async finish() {
    if (this.submitting) return
    this.submitting = true
    this.state = "submitting"
    this.disconnectKeyboard()
    // The per-trial list is in-play feedback only; the server result replaces it.
    this.resultsTarget.hidden = true
    this.statusTarget.textContent = this.message("saving")

    const response = await submitResult(this.submitUrlValue, { trials: this.results })
    if (this.disconnected) return

    const html = resultHtml(response)
    if (html === null) {
      this.state = "submission_failed"
      this.statusTarget.textContent = this.message("save_failed")
      return
    }

    this.state = "completed"
    // html is trusted server-rendered output (the result partial).
    this.serverResultTarget.innerHTML = html
    this.statusTarget.textContent = this.message("finished")
  }

  connectKeyboard() {
    document.addEventListener("keydown", this.boundKeyHandler)
  }

  disconnectKeyboard() {
    document.removeEventListener("keydown", this.boundKeyHandler)
  }

  message(key, vars) {
    return t(this.messagesValue, key, vars)
  }
}
