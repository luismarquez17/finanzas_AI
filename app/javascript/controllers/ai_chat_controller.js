import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["modal", "input", "messages", "recordingIndicator", "imageInput", "imagePreview", "sendButton"]

  connect() {
    this.isRecording = false
  }

  open() {
    this.modalTarget.classList.remove("hidden")
    setTimeout(() => this.inputTarget.focus(), 150)
  }

  close() {
    this.modalTarget.classList.add("hidden")
  }

  handleKeydown(event) {
    if (event.key === "Enter" && !event.shiftKey) {
      event.preventDefault()
      this.send()
    }
  }

  autoResize() {
    const el = this.inputTarget
    el.style.height = "auto"
    el.style.height = `${Math.min(el.scrollHeight, 128)}px`
  }

  resetHeight() {
    this.inputTarget.style.height = "auto"
  }

  async send() {
    const text = this.inputTarget.value.trim()
    const file = this.imageInputTarget.files[0]

    if (!text && !file) return

    // Append user bubble
    this.appendMessage(text || "📎 Foto adjunta", "user")
    this.inputTarget.value = ""
    this.resetHeight()

    // Show AI typing indicator
    const typingId = this.showTypingIndicator()

    // Build form data
    const formData = new FormData()
    if (text) formData.append("message", text)
    if (file) formData.append("image", file)

    // Clear file selection
    this.imageInputTarget.value = ""
    if (this.hasImagePreviewTarget) this.imagePreviewTarget.classList.add("hidden")

    try {
      const response = await fetch("/ai_chat", {
        method: "POST",
        headers: {
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
        },
        body: formData
      })

      const data = await response.json()
      this.removeTypingIndicator(typingId)
      this.appendMessage(data.reply, "ai")

      // If transactions were created, refresh dashboard in background after 1 second
      if (data.created_count > 0) {
        setTimeout(() => {
          Turbo.visit(window.location.href, { action: "replace" })
        }, 1200)
      }
    } catch (err) {
      this.removeTypingIndicator(typingId)
      this.appendMessage("Disculpa, hubo un problema procesando tu mensaje. Intenta de nuevo.", "ai")
    }
  }

  toggleVoice() {
    if (!('webkitSpeechRecognition' in window) && !('SpeechRecognition' in window)) {
      alert("Tu navegador no soporta reconocimiento de voz directo. Puedes escribir en el chat.")
      return
    }

    const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition
    if (!this.recognition) {
      this.recognition = new SpeechRecognition()
      this.recognition.lang = "es-ES"
      this.recognition.continuous = false
      this.recognition.interimResults = false

      this.recognition.onstart = () => {
        this.isRecording = true
        if (this.hasRecordingIndicatorTarget) this.recordingIndicatorTarget.classList.remove("hidden")
      }

      this.recognition.onresult = (event) => {
        const transcript = event.results[0][0].transcript
        this.inputTarget.value = transcript
        this.send()
      }

      this.recognition.onerror = () => {
        this.stopVoice()
      }

      this.recognition.onend = () => {
        this.stopVoice()
      }
    }

    if (this.isRecording) {
      this.recognition.stop()
    } else {
      this.recognition.start()
    }
  }

  stopVoice() {
    this.isRecording = false
    if (this.hasRecordingIndicatorTarget) this.recordingIndicatorTarget.classList.add("hidden")
  }

  handleImageChange(event) {
    const file = event.target.files[0]
    if (file && this.hasImagePreviewTarget) {
      this.imagePreviewTarget.innerText = `📎 ${file.name}`
      this.imagePreviewTarget.classList.remove("hidden")
    }
  }

  appendMessage(text, sender) {
    const isUser = sender === "user"
    const bubble = document.createElement("div")
    bubble.className = `flex ${isUser ? "justify-end" : "justify-start"} animate-in fade-in slide-in-from-bottom-2 duration-200`

    const inner = document.createElement("div")
    inner.className = `max-w-[85%] min-w-0 overflow-hidden rounded-2xl px-4 py-2.5 text-xs leading-relaxed break-words ${
      isUser
        ? "bg-emerald-500 text-slate-950 font-semibold rounded-br-none shadow-md whitespace-pre-wrap"
        : "bg-slate-800 text-slate-100 rounded-bl-none border border-slate-700/60 shadow-md whitespace-pre-line"
    }`
    inner.innerText = text

    bubble.appendChild(inner)
    this.messagesTarget.appendChild(bubble)
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }

  showTypingIndicator() {
    const id = `typing-${Date.now()}`
    const bubble = document.createElement("div")
    bubble.id = id
    bubble.className = "flex justify-start"
    bubble.innerHTML = `
      <div class="bg-slate-800 text-slate-400 rounded-2xl rounded-bl-none px-4 py-3 text-xs border border-slate-700/60 flex items-center gap-1.5 shadow-md">
        <span class="w-2 h-2 rounded-full bg-emerald-400 animate-bounce"></span>
        <span class="w-2 h-2 rounded-full bg-emerald-400 animate-bounce [animation-delay:0.2s]"></span>
        <span class="w-2 h-2 rounded-full bg-emerald-400 animate-bounce [animation-delay:0.4s]"></span>
      </div>
    `
    this.messagesTarget.appendChild(bubble)
    this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
    return id
  }

  removeTypingIndicator(id) {
    const el = document.getElementById(id)
    if (el) el.remove()
  }
}
