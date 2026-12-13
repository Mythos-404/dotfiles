import Quickshell
import qs.core
import qs.ui
import qs.ui.bar
import qs.ui.notifications
import qs.ui.osd

ShellRoot {
    settings.watchFiles: true

    ServiceLoader {}
    Bar {}
    NotificationPopups {}
    OsdOverlay {}
}
