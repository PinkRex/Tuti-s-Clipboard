#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickImageProvider>
#include <QLocalServer>
#include <QLocalSocket>
#include <QGuiApplication>
#include "ClipboardModel.h"
#include "ClipboardFilterModel.h"

// Image Provider để QML đọc ảnh từ C++
class ClipboardImageProvider : public QQuickImageProvider {
public:
    ClipboardImageProvider(ClipboardModel* model) : QQuickImageProvider(QQuickImageProvider::Image), m_model(model) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override {
        Q_UNUSED(size)
        Q_UNUSED(requestedSize)
        return m_model->getImage(id);
    }
private:
    ClipboardModel* m_model;
};

int main(int argc, char *argv[])
{
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
#endif
    qputenv("QT_QPA_PLATFORMTHEME", "gtk3");
    QGuiApplication app(argc, argv);
    const QString serverName = "ubuntu_clipboard_manager_socket";

    // Kích hoạt qua socket nếu app đã chạy
    QLocalSocket socket;
    socket.connectToServer(serverName);
    if (socket.waitForConnected(500)) {
        // App đã chạy ngầm, gửi lệnh báo nó show UI lên
        socket.write("SHOW");
        socket.waitForBytesWritten(500);
        return 0; // Instance này đóng ngay lập tức
    }

    QLocalServer server;
    server.removeServer(serverName); // Xóa socket cũ nếu crash
    server.listen(serverName);

    ClipboardModel baseModel;
    ClipboardFilterModel filterModel;
    filterModel.setSourceModel(&baseModel);
    filterModel.sort(0, Qt::AscendingOrder);
    QQmlApplicationEngine engine;

    engine.rootContext()->setContextProperty("clipboardModel", &filterModel);
    engine.addImageProvider("clipboard", new ClipboardImageProvider(&baseModel));
    const QUrl url(QStringLiteral("qrc:/main.qml"));
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreated,
        &app,
        [url](QObject *obj, const QUrl &objUrl) {
            if (!obj && url == objUrl)
                QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection);
    engine.load(url);

    QObject::connect(&server, &QLocalServer::newConnection, [&]() {
        QLocalSocket *clientSocket = server.nextPendingConnection();
        QObject::connect(clientSocket, &QLocalSocket::readyRead, [&engine, clientSocket]() {
            if (clientSocket->readAll() == "SHOW") {
                // Lấy Window gốc và gọi hàm showWindow() bên QML
                QObject *rootObject = engine.rootObjects().first();
                QMetaObject::invokeMethod(rootObject, "showWindow");
            }
        });
    });

    return QCoreApplication::exec();
}
