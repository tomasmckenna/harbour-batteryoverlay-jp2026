// Use the declaration registered with the settings view.
#include "colorhelper.h"

// Pass the parent to Qt so it owns the converter.
ColorHelper::ColorHelper(QObject *parent): QObject(parent)
{

}

// Serialize the color in the format consumed by the configuration group.
QString ColorHelper::colorString(const QColor &color)
{
    // HexArgb includes the leading alpha byte. Plain RGB would lose transparency.
    return color.name(QColor::HexArgb);
}
