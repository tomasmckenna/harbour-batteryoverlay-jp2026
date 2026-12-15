// Guard against repeated inclusion through different Qt headers.
#ifndef COLORHELPER_H
#define COLORHELPER_H

// QObject supplies the meta-object that QML uses to call C++.
#include <QObject>
// QColor holds alpha as well as red, green and blue.
#include <QColor>

// Expose the color conversion as a small QML helper.
class ColorHelper : public QObject
{
    // Enable Qt method discovery through the meta-object compiler.
    Q_OBJECT
public:
    // The owner can delete this object along with its other children.
    explicit ColorHelper(QObject *parent = 0);
    // QML calls this method when the selected color or opacity changes.
    Q_INVOKABLE QString colorString(const QColor &color);

};

#endif // COLORHELPER_H
