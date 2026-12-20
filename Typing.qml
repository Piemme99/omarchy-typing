import Quickshell
import Quickshell.Io
import QtQuick
import qs.Commons

Item {
  id: root

  // Injected by the shell host on load.
  property var shell: null
  property var manifest: null

  property bool opened: false

  // Config — comes from the summon payload: '{"poolSize": 1000}'.
  property int poolSize: 1000

  // Full frequency-ordered word list from words.json; activePool is its top-N slice.
  property var fullPool: []
  property var activePool: []

  // Session state. `stream` is the generated word sequence; each entry keeps
  // what was typed for it once the word is left. Line breaks depend only on
  // word texts (extra keystrokes are never displayed), so they stay stable
  // while typing.
  property var stream: []
  property int currentWord: 0
  property string typedCurrent: ""
  property var lineStarts: [0]
  property int currentLine: 0
  // Bumped on every in-place mutation so the rich-text bindings re-evaluate.
  property int rev: 0

  readonly property int textSize: Math.round(Style.font.display * 1.25)
  readonly property real lineAdvance: metrics.height * 1.7
  readonly property int cardPadding: Style.space(48)

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) {}
    var size = Number(payload.poolSize)
    root.poolSize = (isFinite(size) && size >= 10) ? Math.round(size) : 1000
    root.resetSession()
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "io.github.piemme99.typing")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function resetSession() {
    root.activePool = root.fullPool.length > 0
      ? root.fullPool.slice(0, Math.min(root.poolSize, root.fullPool.length))
      : []
    root.stream = []
    root.currentWord = 0
    root.typedCurrent = ""
    root.lineStarts = [0]
    root.currentLine = 0
    root.ensureLines()
    root.rev++
  }

  function randomWord() {
    var w = root.activePool[Math.floor(Math.random() * root.activePool.length)]
    if (root.stream.length > 0 && w === root.stream[root.stream.length - 1].text
        && root.activePool.length > 1)
      w = root.activePool[Math.floor(Math.random() * root.activePool.length)]
    return w
  }

  function relayout() {
    var maxW = textArea.width
    if (maxW <= 0) return
    var spaceW = metrics.advanceWidth(" ")
    var starts = [0]
    var w = 0
    for (var i = 0; i < root.stream.length; i++) {
      var ww = metrics.advanceWidth(root.stream[i].text)
      if (w > 0 && w + spaceW + ww > maxW) { starts.push(i); w = ww }
      else w = (w === 0) ? ww : w + spaceW + ww
    }
    root.lineStarts = starts
    root.currentLine = root.lineForWord(root.currentWord)
  }

  function lineForWord(idx) {
    for (var li = root.lineStarts.length - 1; li >= 0; li--)
      if (idx >= root.lineStarts[li]) return li
    return 0
  }

  // The next line must be fully laid out (its end known), i.e. lineStarts
  // must reach currentLine + 2. Generates words until it does.
  function ensureLines() {
    if (textArea.width <= 0 || root.activePool.length === 0) return
    var guard = 0
    while (root.lineStarts.length < root.currentLine + 3 && guard < 100) {
      var batch = []
      for (var i = 0; i < 12; i++) batch.push({ text: root.randomWord(), typed: "" })
      root.stream = root.stream.concat(batch)
      root.relayout()
      guard++
    }
  }

  // Keep only the previous line onward once we scroll, so an endless session
  // stays bounded.
  function trimScrolled() {
    if (root.currentLine < 2) return
    var cut = root.lineStarts[root.currentLine - 1]
    root.stream = root.stream.slice(cut)
    root.currentWord -= cut
    root.relayout()
  }

  function advanceWord() {
    root.stream[root.currentWord].typed = root.typedCurrent
    root.currentWord++
    root.typedCurrent = ""
    root.currentLine = root.lineForWord(root.currentWord)
    root.trimScrolled()
    root.ensureLines()
    root.rev++
  }

  // Backspace on an empty word steps back into the previous one, restoring
  // what was typed there so it can be fixed. Limited to what trimScrolled
  // kept (the previous line onward).
  function retreatWord(clear) {
    if (root.currentWord === 0) return
    root.stream[root.currentWord].typed = ""
    root.currentWord--
    root.typedCurrent = clear ? "" : root.stream[root.currentWord].typed
    root.stream[root.currentWord].typed = ""
    root.currentLine = root.lineForWord(root.currentWord)
    root.rev++
  }

  function escapeHtml(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
  }

  function span(ch, color, bg) {
    var style = "color:" + color + (bg ? ";background-color:" + bg : "")
    return "<span style=\"" + style + "\">" + root.escapeHtml(ch) + "</span>"
  }

  function caretSpace(caretBg) {
    return "<span style=\"background-color:" + caretBg + "\">&nbsp;</span>"
  }

  function wordHtml(idx, fg, bad, dim, caretBg, caretFg) {
    var target = root.stream[idx].text
    if (idx > root.currentWord) return root.span(target, dim)
    var isCurrent = idx === root.currentWord
    var typed = isCurrent ? root.typedCurrent : root.stream[idx].typed
    var parts = []
    for (var j = 0; j < target.length; j++) {
      var ch = target.charAt(j)
      if (isCurrent && j === typed.length) parts.push(root.span(ch, caretFg, caretBg))
      else if (j < typed.length) parts.push(root.span(ch, typed.charAt(j) === ch ? fg : bad))
      else parts.push(root.span(ch, dim))
    }
    return parts.join("")
  }

  function lineHtml(li) {
    if (li < 0 || li >= root.lineStarts.length || root.stream.length === 0) return ""
    var start = root.lineStarts[li]
    var end = (li + 1 < root.lineStarts.length) ? root.lineStarts[li + 1] : root.stream.length
    var fg = String(Color.foreground)
    var bad = String(Color.urgent)
    var dim = String(Color.muted)
    var caretBg = String(Color.accent)
    var caretFg = String(Color.menu.background)
    var parts = []
    for (var i = start; i < end; i++) {
      parts.push(root.wordHtml(i, fg, bad, dim, caretBg, caretFg))
      // The caret sits on the inter-word gap once the word is fully typed.
      var caretOnGap = i === root.currentWord && root.typedCurrent.length >= root.stream[i].text.length
      if (i < end - 1) parts.push(caretOnGap ? root.caretSpace(caretBg) : "&nbsp;")
      else if (caretOnGap) parts.push(root.caretSpace(caretBg))
    }
    return parts.join("")
  }

  FileView {
    path: Qt.resolvedUrl("words.json").toString().replace("file://", "")
    onLoaded: {
      try { root.fullPool = JSON.parse(text()) } catch (e) { root.fullPool = [] }
      if (root.opened) root.resetSession()
    }
  }

  FontMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: root.textSize
  }

  // A regular xdg toplevel (class org.quickshell): Hyprland tiles it like any
  // other window, on the focused workspace.
  FloatingWindow {
    id: panel
    visible: root.opened
    title: "Typing"
    color: Color.menu.background
    implicitWidth: Math.round(metrics.advanceWidth("x") * 64 + root.cardPadding * 2)
    implicitHeight: Math.round(root.lineAdvance * 2 + metrics.height + root.cardPadding * 2)

    // Closed by the compositor (SUPER+W…): tell the host so the next summon
    // reopens it instead of toggling a ghost state.
    // Quickshell leaves `visible` true in that case and only emits closed().
    onClosed: {
      if (root.opened) root.dismiss()
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: true

      Keys.priority: Keys.BeforeItem
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          root.dismiss()
          event.accepted = true
          return
        }
        if (event.key === Qt.Key_Tab) {
          root.resetSession()
          event.accepted = true
          return
        }
        if (root.stream.length === 0 || root.currentWord >= root.stream.length) return
        if (event.key === Qt.Key_Backspace) {
          if (root.typedCurrent.length === 0)
            root.retreatWord(event.modifiers & Qt.ControlModifier)
          else if (event.modifiers & Qt.ControlModifier) root.typedCurrent = ""
          else if (root.typedCurrent.length > 0)
            root.typedCurrent = root.typedCurrent.slice(0, -1)
          event.accepted = true
        } else if (event.key === Qt.Key_Space || event.text === " ") {
          if (root.typedCurrent.length > 0) root.advanceWord()
          event.accepted = true
        } else if (event.text && event.text.length === 1
                   && event.text.charCodeAt(0) >= 33 && event.text.charCodeAt(0) !== 127) {
          // Extra keystrokes past the word's end are ignored; space moves on.
          if (root.typedCurrent.length < root.stream[root.currentWord].text.length)
            root.typedCurrent += event.text
          event.accepted = true
        }
      }
    }

    Item {
      id: card
      anchors.centerIn: parent
      width: Math.min(panel.width, metrics.advanceWidth("x") * 64 + root.cardPadding * 2)
      height: root.lineAdvance * 2 + metrics.height + root.cardPadding * 2

      Item {
        id: textArea
        anchors.fill: parent
        anchors.margins: root.cardPadding
        onWidthChanged: {
          root.relayout()
          root.ensureLines()
          root.rev++
        }

        Item {
          id: linesBlock
          width: parent.width
          height: parent.height
          // At session start the previous-line row is empty, which leaves the
          // two visible lines bottom-heavy; shift up half a row to keep the
          // block optically centered until real scrolling starts.
          y: root.currentLine === 0 ? -root.lineAdvance / 2 : 0
          Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

          Repeater {
            model: 3
            Text {
              required property int index
              y: index * root.lineAdvance
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.RichText
              font.family: Style.font.family
              font.pixelSize: root.textSize
              opacity: index === 0 ? 0.55 : 1
              text: {
                root.rev
                return root.lineHtml(root.currentLine - 1 + index)
              }
            }
          }
        }
      }
    }
  }
}
