pragma Singleton
import QtQuick
import Quickshell.Services.Pipewire

Item {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property int volume: {
        var s = sink
        if (!s || !s.audio) return 0
        return Math.round(s.audio.volume * 100)
    }

    readonly property bool muted: {
        var s = sink
        return s && s.audio ? s.audio.muted : false
    }

    readonly property string icon: muted ? " " : volume >= 66 ? " " : volume >= 33 ? " " : " "
    readonly property string label: muted ? "muted" : volume + "%"

    function setVolume(v) {
        var s = sink
        if (s && s.audio) s.audio.volume = v
    }

    function toggleMute() {
        var s = sink
        if (s && s.audio && s.audio.muted !== undefined) {
            s.audio.muted = !s.audio.muted
        }
    }

    function incrementVolume() {
        var s = sink
        if (s && s.audio && s.audio.volume !== undefined) {
            s.audio.volume = Math.min(1.0, s.audio.volume + 0.05)
        }
    }

    function decrementVolume() {
        var s = sink
        if (s && s.audio && s.audio.volume !== undefined) {
            s.audio.volume = Math.max(0.0, s.audio.volume - 0.05)
        }
    }
}
