import Quickshell
import qs.core
import qs.ui
import qs.ui.bar
import qs.ui.launcher
import qs.ui.lock
import qs.ui.notifications
import qs.ui.osd
import qs.ui.popouts

ShellRoot {
    settings.watchFiles: true

    ServiceLoader {}
    Bar {}
    PopoutHost {}
    LauncherOverlay {}
    LockScreen {}
    NotificationPopups {}
    OsdOverlay {}
}
