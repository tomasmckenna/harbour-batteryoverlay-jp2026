// Declare the window coordinator once per translation unit.
#ifndef VIEWHELPER_H
#define VIEWHELPER_H

// Qt owns the views and exposes their signals to QML.
#include <QObject>
// Keep the shared file open for the entire lifetime of the drawing window.
#include <QFile>
#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
// Use the platform SDK to construct Sailfish views.
#include "sailfishapp.h"
// Session bus proxies contact other instances, the Store and systemd.
#include <QDBusInterface>
#include <QDBusConnection>

// Use the same unit name in the service file and its login link.
#define SERVICENAME "harbour-batteryoverlay.service"
// The first placeholder is the home directory and the second is the unit name.
#define SYSTEMDNAME "%1/.config/systemd/user/%2"
// A link here asks the user session to start the background overlay.
#define WANTSNAME "%1/.config/systemd/user/user-session.target.wants/%2"

// A process can own settings, the overlay, or both.
class ViewHelper : public QObject
{
    // Qt uses this meta-object for signals, slots and QML calls.
    Q_OBJECT
    // Both D-Bus objects expose this interface name.
    Q_CLASSINFO("D-Bus Interface", "harbour.batteryoverlay")

public:
    // Construction sets up store notifications.
    explicit ViewHelper(QObject *parent = 0);

    // The following methods are available to QML through helper or viewHelper.
    Q_INVOKABLE void closeOverlay();
    // Starting always repeats the duplicate-instance checks.
    Q_INVOKABLE void startOverlay();
    // Open the original application listing from the removal prompt.
    Q_INVOKABLE void openStore();
    // Ask the overlay to report whether it is running.
    Q_INVOKABLE void checkOverlay();
    // Define the region where the overlay is allowed to receive touches.
    Q_INVOKABLE void setMouseRegion(int x, int y, int w, int h);
    // Remove the user unit and its login link.
    Q_INVOKABLE void removeService();

public slots:
    // Route a normal launch to a new or existing settings window.
    void checkActiveSettings();
    // Only the process that owns the bar should create its view.
    void checkActiveOverlay();

    // These exported calls run asynchronously. The caller expects no reply.
    Q_SCRIPTABLE Q_NOREPLY void show();
    // Schedule shutdown when another instance asks the overlay to close.
    Q_SCRIPTABLE Q_NOREPLY void exit();
    // Answer a status request through the overlayRunning signal.
    Q_SCRIPTABLE Q_NOREPLY void pingOverlay();

signals:
    // Settings use this signal to select the appropriate menu action.
    Q_SCRIPTABLE void overlayRunning();

    // The overlay listens for this signal to display the original removal prompt.
    void applicationRemoval();

private:
    // Build a transparent, touch-through window.
    void showOverlay();
    // Build the interactive full-screen settings window.
    void showSettings();


    // Releasing this file descriptor releases the advisory lock.
    QFile overlayLock;
    // Null means this process has no local bar.
    QQuickView *overlayView;
    // The settings view can close independently of the bar.
    QQuickView *settingsView;

private slots:
    // Filter Store events by package and status.
    void onPackageStatusChanged(const QString &package, int status);

    // Clear the pointer after deferred deletion.
    void onSettingsDestroyed();
    // Release the settings bus name while the window is closing.
    void onSettingsClosing(QQuickCloseEvent*);

};

#endif // VIEWHELPER_H
