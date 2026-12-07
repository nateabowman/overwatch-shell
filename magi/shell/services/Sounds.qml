import QtQuick
import QtMultimedia
import qs.services
Item {
    SoundEffect { id:tone;source:Qt.resolvedUrl("../assets/control.wav");volume:Preferences.values.sound.volume;muted:!Preferences.values.sound.enabled || Magi.quiet || Magi.locked }
    Connections { target:Magi;function onPageChanged(){if(Magi.page!=="" && !Magi.fixture && !tone.muted)tone.play()} }
}
