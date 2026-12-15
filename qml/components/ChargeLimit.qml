// Use the same Qt Quick version as the settings and overlay views.
import QtQuick 2.1
// This plugin supplies the same BatteryStatus type as Sailfish battery settings.
import org.nemomobile.systemsettings 1.0

// Read system policy without changing how the phone charges.
BatteryStatus {
    // Recognize the normal upper and lower threshold mode.
    readonly property bool limited: chargingMode === BatteryStatus.ApplyChargingThresholds
                                     // Also recognize the mode that starts applying limits after a full charge.
                                     || chargingMode === BatteryStatus.ApplyChargingThresholdsAfterFull
    // Charging must resume below the level where it stops.
    readonly property int maximum: limited && chargeEnableLimit < chargeDisableLimit
                                   // Ignore unavailable, zero and full-scale limits.
                                   && chargeDisableLimit > 0 && chargeDisableLimit < 100
                                   // Use a conventional bar when the phone reports no usable limit.
                                   ? chargeDisableLimit : 100
}
