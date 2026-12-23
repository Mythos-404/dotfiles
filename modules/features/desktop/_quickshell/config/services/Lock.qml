pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.ui

Singleton {
    id: root

    property bool locked: false
    property bool authenticating: false
    property string errorMessage: ""
    property string pendingPassword: ""

    readonly property string currentUser: Quickshell.env("USER") || "mythos_404"
    readonly property string pamService: "swaylock"

    signal authFailed()
    signal unlocked()

    function lock(): bool {
        if (locked)
            return true;

        ShellState.closePopout();
        ShellState.closeLauncher();
        errorMessage = "";
        authenticating = false;
        pendingPassword = "";

        if (pam.active)
            pam.abort();

        if (!pam.start()) {
            errorMessage = "无法初始化 PAM 认证服务 (" + pamService + ")";
            return false;
        }

        locked = true;
        return true;
    }

    function authenticate(password: string): void {
        if (!locked || authenticating)
            return;
        if (!password || password.length === 0) {
            errorMessage = "请输入解锁密码";
            authFailed();
            return;
        }

        errorMessage = "";
        authenticating = true;
        pendingPassword = password;

        if (pam.active && pam.responseRequired) {
            const secret = pendingPassword;
            pendingPassword = "";
            pam.respond(secret);
        } else if (!pam.active) {
            if (!pam.start()) {
                authenticating = false;
                pendingPassword = "";
                errorMessage = "PAM 启动失败";
                authFailed();
            }
        }
    }

    PamContext {
        id: pam
        config: root.pamService
        user: root.currentUser

        onResponseRequiredChanged: {
            if (responseRequired && root.authenticating && root.pendingPassword.length > 0) {
                const secret = root.pendingPassword;
                root.pendingPassword = "";
                pam.respond(secret);
            }
        }

        onCompleted: result => {
            root.authenticating = false;
            root.pendingPassword = "";

            if (result === PamResult.Success) {
                root.errorMessage = "";
                root.locked = false;
                root.unlocked();
                return;
            }

            root.errorMessage = "密码错误，请重试";
            root.authFailed();
            Qt.callLater(() => {
                if (root.locked && !pam.active)
                    pam.start();
            });
        }

        onError: err => {
            root.authenticating = false;
            root.pendingPassword = "";

            if (err === PamError.StartFailed) {
                // Fail-safe: never leave session trapped if PAM service fails to start
                root.errorMessage = "PAM 服务启动失败";
                root.locked = false;
                return;
            }

            root.errorMessage = "认证出错，请重新输入";
            root.authFailed();
            Qt.callLater(() => {
                if (root.locked && !pam.active)
                    pam.start();
            });
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): bool {
            return root.lock();
        }

        function status(): string {
            return JSON.stringify({
                locked: root.locked,
                authenticating: root.authenticating,
                user: root.currentUser,
                pamService: root.pamService,
                error: root.errorMessage
            });
        }

        // Headless non-locking PAM readiness self-test
        function checkPam(): string {
            if (root.locked) {
                return JSON.stringify({
                    ready: true,
                    locked: true,
                    pamService: root.pamService,
                    user: root.currentUser
                });
            }
            const ok = pam.start();
            if (ok && pam.active)
                pam.abort();
            return JSON.stringify({
                ready: ok,
                locked: false,
                pamService: root.pamService,
                user: root.currentUser
            });
        }
    }
}
