#include "kwalletbackend.h"
#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QFile>

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    const QString name = QStringLiteral("kdewallet");
    const QString data = qEnvironmentVariable("XDG_DATA_HOME");
    const auto dir = data + "/kwalletd";
    if (!QDir::isAbsolutePath(data)) return 1;
    if (app.arguments().mid(1) == QStringList{"--generate"}) {
        // Public, intentionally passwordless fixture only. Never edit a live wallet.
        if (!QDir().mkdir(dir)) return 1;
        QFile salt(dir + "/kdewallet.salt");
        if (!salt.open(QIODevice::WriteOnly | QIODevice::NewOnly)
            || salt.write(QByteArray(PBKDF2_SHA512_SALTSIZE, '\0')) != PBKDF2_SHA512_SALTSIZE
            || !salt.flush()) return 1;
        salt.close();
        KWallet::Backend wallet(name);
        wallet.setCipherType(KWallet::BACKEND_CIPHER_BLOWFISH);
        if (wallet.open(QByteArray()) != 0 || !wallet.isOpen()) return 2;
        wallet.createFolder(QStringLiteral("Passwords"));
        wallet.createFolder(QStringLiteral("Form Data"));
        if (wallet.close(true) != 0) return 3;
    } else if (app.arguments().mid(1) != QStringList{"--verify"}) return 1;
    if (!KWallet::Backend::exists(name)) return 1;
    QFile salt(dir + "/kdewallet.salt");
    if (!salt.open(QIODevice::ReadOnly) || salt.readAll() != QByteArray(PBKDF2_SHA512_SALTSIZE, '\0')) return 1;
    KWallet::Backend check(name);
    if (check.open(QByteArray()) != 0 || !check.isOpen()) return 4;
    if (check.folderList().size() != 2) return 5;
    for (const auto &folder : {QStringLiteral("Passwords"), QStringLiteral("Form Data")}) {
        if (!check.hasFolder(folder)) return 5;
        check.setFolder(folder);
        if (!check.entryList().isEmpty()) return 6;
    }
    return check.close(false);
}
