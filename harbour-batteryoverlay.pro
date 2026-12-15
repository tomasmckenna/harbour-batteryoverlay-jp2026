TARGET = harbour-batteryoverlay

# Access D-Bus and Qt’s private compositor properties.
QT += dbus gui-private
# The Sailfish build feature installs the application, icon, desktop entry and QML.
CONFIG += link_pkgconfig sailfishapp

# Pass the spec version to main.cpp as a quoted C++ string.
DEFINES += APP_VERSION=\\\"$$VERSION\\\"

SOURCES += \
    src/main.cpp \
    src/viewhelper.cpp \
    src/colorhelper.cpp

HEADERS += \
    src/viewhelper.h \
    src/colorhelper.h

# List the noncompiled files for Qt Creator. The Sailfish feature handles installation.
OTHER_FILES += \
    rpm/harbour-batteryoverlay.spec \
    harbour-batteryoverlay.desktop \
    harbour-batteryoverlay.png \
    qml/overlay.qml \
    qml/settings.qml \
    qml/pages/MainPage.qml \
    qml/cover/CoverPage.qml \
    qml/pages/ColorDialog.qml \
    qml/components/ChargeLimit.qml \
    qml/components/NotchBar.qml \
    qml/components/ColorSelector.qml \
    qml/components/ColorItem.qml \
    qml/pages/AboutPage.qml
