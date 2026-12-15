// The header defines the methods shared with QML and D-Bus.
#include "viewhelper.h"
// Only the settings engine needs to serialize colors.
#include "colorhelper.h"

// The notification category and touch region are private Qt platform properties.
#include <qpa/qplatformnativeinterface.h>
// The QML engine loads the packaged views and reports load errors.
#include <QtQml>
// Use one-shot timers for deferred work.
#include <QTimer>
// Qt routes these diagnostics through the platform logging system.
#include <QDebug>
// A typed reply distinguishes an unavailable bus from an occupied service name.
#include <QDBusReply>
#include <QDBusConnectionInterface>
// Older releases left a user unit under the home directory.
#include <QDir>
#include <QFile>

// flock provides a nonblocking, process-lifetime ownership check.
#include <sys/file.h>
// errno explains why an attempt to take the lock failed.
#include <cerrno>

// Initialize all state before registering for asynchronous notifications.
ViewHelper::ViewHelper(QObject *parent) :
    // Parent ownership lets Qt clean up helper objects on application exit.
    QObject(parent),
    // Sailjail can give each launch a different executable inode. The QML file is shared.
    overlayLock(SailfishApp::pathTo("qml/overlay.qml").toLocalFile()),
    // Neither window exists until the startup checks run.
    overlayView(NULL),
    settingsView(NULL)
{
    // Listen for Store package changes. The slot below filters for this app.
    QDBusConnection::sessionBus().connect("", "", "com.jolla.jollastore", "packageStatusChanged", this, SLOT(onPackageStatusChanged(QString, int)));

}

// The settings menu can close a local bar or ask another process to close its bar.
void ViewHelper::closeOverlay()
{
    // Only the owner can release these local resources.
    if (overlayView) {
        // Stop accepting remote calls before destroying the window.
        QDBusConnection::sessionBus().unregisterObject("/harbour/batteryoverlay/overlay");
        // Free the service name for a later launch.
        QDBusConnection::sessionBus().unregisterService("harbour.batteryoverlay.overlay");
        // Ask the window system to hide the overlay.
        overlayView->close();
        // Release the view and its rendering resources.
        delete overlayView;
        // A subsequent Start action can now create a fresh view.
        overlayView = NULL;
        // Release the lock only after the old renderer has gone away.
        overlayLock.close();
    }
    else {
        // Without a local view, address the owner through the session bus.
        QDBusInterface iface("harbour.batteryoverlay.overlay", "/harbour/batteryoverlay/overlay", "harbour.batteryoverlay");
        // Do not stall the settings interface waiting for the remote process to exit.
        iface.call(QDBus::NoBlock, "exit");
    }
}

// Refresh the menu when the settings app becomes active.
void ViewHelper::checkOverlay()
{
    // A local call still works if Sailjail filters the session bus.
    if (overlayView) {
        // Emit the same status signal as the remote method.
        pingOverlay();
        // Avoid sending a second request to ourselves.
        return;
    }
    // Look for a separate process that owns the bar.
    QDBusInterface iface("harbour.batteryoverlay.overlay", "/harbour/batteryoverlay/overlay", "harbour.batteryoverlay");
    // The result arrives as a signal, not a synchronous return value.
    iface.call(QDBus::NoBlock, "pingOverlay");
}

// The removal prompt is the only overlay content that needs input.
void ViewHelper::setMouseRegion(int x, int y, int w, int h)
{
    // A settings-only process has no native overlay handle.
    if (overlayView) {
        // Obtain the platform interface from the running GUI application.
        QPlatformNativeInterface *native = QGuiApplication::platformNativeInterface();
        // The compositor tests touches against this rectangle.
        native->setWindowProperty(overlayView->handle(), QLatin1String("MOUSE_REGION"), QRegion(x, y, w, h));
    }
}

// Undo the autostart setup when the removal prompt is dismissed.
void ViewHelper::removeService()
{
    // Resolve both paths using the same service name.
    QString service(SERVICENAME);
    QString systemd(SYSTEMDNAME);
    QString wants(WANTSNAME);

    // Remove the login link before its target to avoid a dangling link.
    QFile wantsFile(wants.arg(QDir::homePath()).arg(service));
    if (wantsFile.exists()) {
        wantsFile.remove();
    }
    // The unit file itself lives one directory above the wants folder.
    QFile systemdFile(systemd.arg(QDir::homePath()).arg(service));
    if (systemdFile.exists()) {
        systemdFile.remove();
    }
    // The middle argument is systemd’s escaped object path for this unit.
    QDBusInterface iface("org.freedesktop.systemd1",
                         "/org/freedesktop/systemd1/unit/harbour_2dbatteryoverlay_2eservice",
                         "org.freedesktop.systemd1.Unit");
    // Queue the stop job without waiting for a service that might be this process.
    iface.call(QDBus::NoBlock, "Stop", "replace");
}

// Keep the menu action on the same path as application startup.
void ViewHelper::startOverlay()
{
    checkActiveOverlay();
}

// The removal prompt offers the original Store feedback route.
void ViewHelper::openStore()
{
    // Address the Store client in the current user session.
    QDBusInterface iface("com.jolla.jollastore", "/StoreClient", "com.jolla.jollastore");
    // Pass the package identifier expected by the Store.
    iface.call(QDBus::NoBlock, "showApp", "harbour-batteryoverlay");
}

// A sandbox denial does not mean another instance owns the name.
static bool useLocalView(const QString &name)
{
    // Use the current user’s bus, separate from system services.
    QDBusConnection bus = QDBusConnection::sessionBus();
    // A missing interface prevents even attempting registration.
    if (!bus.interface()) {
        // Record the service and transport error for diagnosis.
        qWarning() << "Session bus unavailable for" << name << bus.lastError();
        // Allow the local view to open when the bus cannot arbitrate.
        return true;
    }
    // Request this view’s well-known name without taking it from another owner.
    const QDBusReply<QDBusConnectionInterface::RegisterServiceReply> reply = bus.interface()->registerService(name);
    // An invalid reply can mean a sandbox restriction.
    if (!reply.isValid()) {
        // Keep the reason visible in the device logs.
        qWarning() << "Using local view for" << name << reply.error();
        // The overlay also has a file lock to guard this fallback.
        return true;
    }
    // For a valid reply only the new owner should create a view.
    return reply.value() == QDBusConnectionInterface::ServiceRegistered;
}

// Settings and the background service have different bus names.
void ViewHelper::checkActiveSettings()
{
    // Either registration succeeded or local operation is required.
    if (useLocalView("harbour.batteryoverlay.settings")) {
        // Construct the settings page in this process.
        showSettings();
        return;
    }
    // An existing settings owner can raise its window.
    QDBusInterface iface("harbour.batteryoverlay.settings", "/harbour/batteryoverlay/settings", "harbour.batteryoverlay");
    // Queue the request before ending this redundant launch.
    iface.call(QDBus::NoBlock, "show");
    // A forwarded launch is a successful exit.
    qGuiApp->exit(0);
}

// A launcher and the daemon can arrive here at almost the same time.
void ViewHelper::checkActiveOverlay()
{
    // The current process already owns a window. Do not lock it twice.
    if (overlayView)
        return;

    // The launcher and the autostart service share the overlay QML file
    // even when Sailjail hides one instance's D-Bus name from the other.
    // Read-only access is enough for flock on the phone’s local filesystem.
    if (overlayLock.open(QIODevice::ReadOnly)) {
        // An exclusive nonblocking lock lets a second launch proceed to settings immediately.
        if (flock(overlayLock.handle(), LOCK_EX | LOCK_NB) != 0) {
            // Save the failure code before close can overwrite it.
            const int error = errno;
            // A failed lock does not need an open descriptor.
            overlayLock.close();
            // Contention is positive evidence that another process holds the lock.
            if (error == EWOULDBLOCK) {
                qDebug() << "Overlay already running";
                // A redundant daemon has no settings window to keep alive.
                if (qGuiApp->arguments().mid(1).contains(QStringLiteral("daemon")))
                    qGuiApp->quit();
                // A normal launcher can still handle its pending settings timer.
                return;
            }
            // For other filesystem errors, keep the D-Bus check available.
            qWarning() << "Overlay lock unavailable" << error;
        }
    } else {
        // Report the open failure and try the bus as a fallback.
        qWarning() << "Cannot open overlay lock" << overlayLock.errorString();
    }

    // Preserve interoperability with other instances that registered on D-Bus.
    if (useLocalView("harbour.batteryoverlay.overlay")) {
        // Keep the lock open while this view is drawing.
        showOverlay();
    } else {
        // A different bus owner is responsible for drawing.
        overlayLock.close();
    }
}

// Handle a second launch forwarded through D-Bus.
void ViewHelper::show()
{
    if (settingsView) {
        // Bring existing settings to the foreground.
        settingsView->raise();
        // The user may have closed the bar since the last launch.
        checkActiveOverlay();
    }
}

// Allow the current D-Bus call to unwind before quitting.
void ViewHelper::exit()
{
    QTimer::singleShot(100, qGuiApp, SLOT(quit()));
}

// Only a process with a live view can answer a ping.
void ViewHelper::pingOverlay()
{
    if (overlayView) {
        Q_EMIT overlayRunning();
    }
}

// Create a transparent top-level surface for the battery graphic.
void ViewHelper::showOverlay()
{
    qDebug() << "show overlay";
    // Export only slots and signals explicitly marked scriptable in the header.
    QDBusConnection::sessionBus().registerObject("/harbour/batteryoverlay/overlay", this, QDBusConnection::ExportScriptableSlots | QDBusConnection::ExportScriptableSignals);

    // Set application metadata before constructing the view.
    qGuiApp->setApplicationName("Battery Overlay");
    qGuiApp->setApplicationDisplayName("Battery Overlay");

    // Use the SDK factory for the Sailfish rendering environment.
    overlayView = SailfishApp::createView();
    // A removal action in QML can end the application.
    QObject::connect(overlayView->engine(), SIGNAL(quit()), qGuiApp, SLOT(quit()));
    // Give the compositor a stable window title.
    overlayView->setTitle("BatteryOverlay");
    // overlay.qml uses this context name for input and removal actions.
    overlayView->rootContext()->setContextProperty("viewHelper", this);

    // Clear to transparent black so other apps remain visible.
    QColor color;
    color.setRedF(0.0);
    color.setGreenF(0.0);
    color.setBlueF(0.0);
    // Zero alpha makes the background fully transparent.
    color.setAlphaF(0.0);
    // Use the transparent color for the window clear operation.
    overlayView->setColor(color);
    // Clear each rendered frame to remove pixels left by the old battery level.
    overlayView->setClearBeforeRendering(true);

    // Resolve QML relative to the application install directory.
    overlayView->setSource(SailfishApp::pathTo("qml/overlay.qml"));
    // Do not show an empty window if a required QML import failed.
    if (overlayView->status() == QQuickView::Error) {
        // Include file names and line numbers from the QML engine.
        qWarning() << "Overlay QML failed" << overlayView->errors();
        // Release both the failed view and its ownership lock.
        closeOverlay();
        // Avoid restarting the autostart service endlessly on a missing QML module.
        if (qGuiApp->arguments().mid(1).contains(QStringLiteral("daemon")))
            qGuiApp->quit();
        // A normal launch may still be able to display settings.
        return;
    }
    // Create the platform handle before assigning native properties.
    overlayView->create();
    // Use the compositor-specific interface supplied by Qt.
    QPlatformNativeInterface *native = QGuiApplication::platformNativeInterface();
    // Ask Sailfish to stack the bar in the notification category.
    native->setWindowProperty(overlayView->handle(), QLatin1String("CATEGORY"), "notification");
    // An empty input region passes ordinary touches to the underlying app.
    native->setWindowProperty(overlayView->handle(), QLatin1String("MOUSE_REGION"), QRegion(0, 0, 0, 0));
    // Map the window only after its input behavior has been set.
    overlayView->show();

    // Stop forwarding remote status now that this process owns the bar.
    QDBusConnection::sessionBus().disconnect("", "/harbour/batteryoverlay/overlay", "harbour.batteryoverlay",
                                          "overlayRunning", this, SIGNAL(overlayRunning()));

    // Tell any local listeners that the bar is available.
    Q_EMIT overlayRunning();
}

// The settings window is independent of the notification surface.
void ViewHelper::showSettings()
{
    qDebug() << "show settings";
    // Expose the settings object so another launch can request show().
    QDBusConnection::sessionBus().registerObject("/harbour/batteryoverlay/settings", this, QDBusConnection::ExportScriptableSlots | QDBusConnection::ExportScriptableSignals);

    // Identify the interactive view separately from the background window.
    qGuiApp->setApplicationName("Battery Overlay Settings");
    qGuiApp->setApplicationDisplayName("Battery Overlay Settings");

    // Create a normal interactive Sailfish view.
    settingsView = SailfishApp::createView();
    // This title distinguishes it from the overlay in diagnostics.
    settingsView->setTitle("BatteryOverlay Settings");
    // MainPage calls the window coordinator through helper.
    settingsView->rootContext()->setContextProperty("helper", this);
    // ColorSelector uses colorHelper to save opacity with the color.
    settingsView->rootContext()->setContextProperty("colorHelper", new ColorHelper(this));
    // Load the application window and its initial page.
    settingsView->setSource(SailfishApp::pathTo("qml/settings.qml"));
    // Catch missing controls and syntax errors before showing the window.
    if (settingsView->status() == QQuickView::Error) {
        // Preserve the engine’s full error list.
        qWarning() << "Settings QML failed" << settingsView->errors();
        // Report a failed interactive launch to the caller.
        qGuiApp->exit(1);
        return;
    }
    // Use the available screen for the settings page.
    settingsView->showFullScreen();

    // A separate owner reports its status over D-Bus when permitted.
    if (!overlayView) {
        // Forward that signal to the same local listeners as a direct ping.
        QDBusConnection::sessionBus().connect("", "/harbour/batteryoverlay/overlay", "harbour.batteryoverlay",
                                              "overlayRunning", this, SIGNAL(overlayRunning()));
    }

    // Clear the pointer when Qt finishes deleting the view.
    QObject::connect(settingsView, SIGNAL(destroyed()), this, SLOT(onSettingsDestroyed()));
    // Start teardown as soon as the user closes settings.
    QObject::connect(settingsView, SIGNAL(closing(QQuickCloseEvent*)), this, SLOT(onSettingsClosing(QQuickCloseEvent*)));
}

// Handle the Store’s package event in whichever view is still open.
void ViewHelper::onPackageStatusChanged(const QString &package, int status)
{
    // Keep the original Store status filter and ignore other packages.
    if (package == "harbour-batteryoverlay" && status != 1) {
        // An overlay can display the removal prompt itself.
        if (overlayView) {
            // QML owns the prompt and asks C++ to remove the service.
            Q_EMIT applicationRemoval();
        }
        // A settings-only instance has no removal prompt.
        else if (settingsView) {
            qGuiApp->quit();
        }
    }
}

// Qt invokes this after the settings view is destroyed.
void ViewHelper::onSettingsDestroyed()
{
    // Disconnect remaining connections involving the settings view.
    QObject::disconnect(settingsView, 0, 0, 0);
    // Prevent later calls from using a stale pointer.
    settingsView = NULL;
}

// Closing settings should release its name even when the overlay stays alive.
void ViewHelper::onSettingsClosing(QQuickCloseEvent *)
{
    // Release the native settings surface first.
    settingsView->destroy();
    // Defer object deletion until the close event has returned.
    settingsView->deleteLater();

    // Withdraw the object path before allowing another process to register.
    QDBusConnection::sessionBus().unregisterObject("/harbour/batteryoverlay/settings");
    // A later launcher can claim the settings name again.
    QDBusConnection::sessionBus().unregisterService("harbour.batteryoverlay.settings");

    //QDBusConnection::sessionBus().disconnect("", "/harbour/batteryoverlay/overlay", "harbour.batteryoverlay",
    //                                      "overlayRunning", 0, 0);
}
