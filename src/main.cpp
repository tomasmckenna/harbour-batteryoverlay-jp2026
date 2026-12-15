// Sailfish creates a Qt GUI application for both launch modes.
#include <QtGui/QGuiApplication>
#include <QtQml>
#include <QQuickView>
#include <QQmlEngine>
#include <QQmlContext>
#include <qpa/qplatformnativeinterface.h>
// Scoped pointers destroy the helper before the application on exit.
#include <QScopedPointer>
#include <QTimer>
#include <QProcess>
// The Sailfish SDK supplies the application factory and the paths to packaged QML.
#include <sailfishapp.h>
#include "viewhelper.h"

// The desktop launcher starts settings. The user service adds the daemon argument.
int main(int argc, char *argv[])
{
    // Let Sailfish initialize Qt and consume any platform arguments.
    QScopedPointer<QGuiApplication> application(SailfishApp::application(argc, argv));
    // qmake passes the upstream version through APP_VERSION for the About page.
    application->setApplicationVersion(QString(APP_VERSION));
    // Only the login service consults the switch. Manual launches always work.
    const bool daemon = application->arguments().mid(1).contains(QStringLiteral("daemon"));
    if (daemon) {
        // Read the same key as the settings ConfigurationGroup once per login.
        QProcess reader;
        reader.start(QStringLiteral("/usr/bin/dconf"), QStringList()
                     << QStringLiteral("read")
                     << QStringLiteral("/apps/harbour-battery-overlay/autostart"));
        // An unset key preserves the original automatic startup behavior.
        if (!reader.waitForFinished(3000) || reader.exitStatus() != QProcess::NormalExit || reader.exitCode() != 0) {
            qWarning() << "Cannot read Battery Overlay startup preference";
            return 1;
        }
        // A successful exit tells systemd to leave the bar off until next login.
        if (reader.readAllStandardOutput().trimmed() == "false")
            return 0;
    }
    // One helper coordinates both views for the lifetime of this process.
    QScopedPointer<ViewHelper> helper(new ViewHelper(application.data()));

    // Defer the ownership check until the event loop can dispatch D-Bus messages.
    QTimer::singleShot(1, helper.data(), SLOT(checkActiveOverlay()));
    // Skip the program name. Extra launcher arguments must not suppress settings.
    if (!daemon) {
        // Queue settings separately so they can open even if the daemon owns the bar.
        QTimer::singleShot(2, helper.data(), SLOT(checkActiveSettings()));
    }

    // Wait for events instead of polling the battery or refreshing on a timer.
    return application->exec();
}
