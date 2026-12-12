pragma Singleton
import QtQuick
import QtQuick.LocalStorage 2.0

// Persistencia del hub superior: eventos del calendario y texto del bloc de
// notas. SQLite via QtQuick.LocalStorage: no hay archivos que editar a mano.
Item {
    id: root

    property var events: []
    property string notes: ""

    function db() {
        return LocalStorage.openDatabaseSync("nueva-era-hub", "1.0", "Top hub data", 100000)
    }

    function init() {
        const d = root.db()
        d.transaction(function(tx) {
            tx.executeSql('CREATE TABLE IF NOT EXISTS events (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT, title TEXT)')
            tx.executeSql('CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)')
        })
        root.load()
    }

    function load() {
        const d = root.db()
        d.transaction(function(tx) {
            const r = tx.executeSql('SELECT day, title FROM events ORDER BY day, id')
            const a = []
            for (var i = 0; i < r.rows.length; i++) {
                a.push({ day: r.rows.item(i).day, title: r.rows.item(i).title })
            }
            root.events = a

            const s = tx.executeSql("SELECT value FROM settings WHERE key = 'notes'")
            root.notes = s.rows.length > 0 ? s.rows.item(0).value : ""
        })
    }

    function keyOf(d) {
        const m = ("0" + (d.getMonth() + 1)).slice(-2)
        const day = ("0" + d.getDate()).slice(-2)
        return d.getFullYear() + "-" + m + "-" + day
    }

    function addEvent(day, title) {
        if (!title || title.trim() === "") return
        const t = title.trim()
        const d = root.db()
        d.transaction(function(tx) {
            tx.executeSql('INSERT INTO events (day, title) VALUES (?, ?)', [day, t])
        })
        root.load()
    }

    function removeEvent(day, title) {
        const d = root.db()
        d.transaction(function(tx) {
            tx.executeSql('DELETE FROM events WHERE day = ? AND title = ?', [day, title])
        })
        root.load()
    }

    function titlesFor(day) {
        const out = []
        for (var i = 0; i < root.events.length; i++) {
            if (root.events[i].day === day) out.push(root.events[i].title)
        }
        return out
    }

    function saveNotes(text) {
        root.notes = text
        const d = root.db()
        d.transaction(function(tx) {
            tx.executeSql("INSERT OR REPLACE INTO settings (key, value) VALUES ('notes', ?)", [text])
        })
    }

    // 0 = sin avisos, 1 = esta semana, 2 = mañana, 3 = hoy.
    function alertLevel() {
        const base = new Date()
        base.setHours(0, 0, 0, 0)
        let level = 0
        for (var i = 0; i < root.events.length; i++) {
            const parts = root.events[i].day.split("-").map(Number)
            if (parts.length !== 3) continue
            const day = new Date(parts[0], parts[1] - 1, parts[2])
            const diff = Math.round((day - base) / 86400000)
            if (diff === 0) return 3
            if (diff === 1) level = Math.max(level, 2)
            else if (diff > 1 && diff <= 7) level = Math.max(level, 1)
        }
        return level
    }

    Component.onCompleted: root.init()
}
