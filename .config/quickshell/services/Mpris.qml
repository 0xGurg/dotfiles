pragma Singleton
import QtQuick
import Quickshell.Services.Mpris

Item {
    id: root

    readonly property var player: Mpris.defaultPlayer
    readonly property bool active: player !== null && player !== undefined && player.playing
    readonly property string title: player ? player.title || "" : ""
    readonly property string artist: player ? player.artist || "" : ""
    readonly property string album: player ? player.album || "" : ""

    readonly property string label: {
        if (!active) return ""
        if (artist && title) return title + " — " + artist
        return title || ""
    }

    readonly property string icon: active ? "󰎈 " : ""

    function playPause() {
        if (player) player.togglePlaying()
    }

    function next() {
        if (player) player.next()
    }

    function previous() {
        if (player) player.previous()
    }
}
