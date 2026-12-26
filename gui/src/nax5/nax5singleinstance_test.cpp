#include "nax5/nax5singleinstance.h"
#include <QGuiApplication>
#include <QCryptographicHash>
#include <unistd.h>

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "offscreen");
    QGuiApplication app(argc, argv);
    const auto digest = QCryptographicHash::hash(QByteArray::number(geteuid()), QCryptographicHash::Sha256);
    const QString name = nax5SingleInstanceName();
    if (name != QStringLiteral("NAX5-client-") + QString::fromLatin1(digest.toHex().left(16)))
        return 1;
    qputenv("USERNAME", "another-user");
    if (nax5SingleInstanceName() != name)
        return 2;
    const QString test = name + QStringLiteral("-test-") + QString::number(app.applicationPid());
    return nax5AcquireSingleInstance(test) && !nax5AcquireSingleInstance(test) ? 0 : 3;
}
