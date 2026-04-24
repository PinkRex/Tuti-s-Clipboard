#include "ClipboardModel.h"

ClipboardModel::ClipboardModel(QObject *parent) : QAbstractListModel(parent)
{
    QString dataDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir dir(dataDir);

    if (!dir.exists()) dir.mkpath(".");
    m_starsFilePath = dir.filePath("stars.json");

    loadStars();

    QClipboard *clipboard = QGuiApplication::clipboard();
    connect(clipboard, &QClipboard::dataChanged, this, &ClipboardModel::onClipboardChanged);
}

int ClipboardModel::rowCount(const QModelIndex &parent) const {
    if (parent.isValid()) return 0;
    return m_items.count();
}

QVariant ClipboardModel::data(const QModelIndex &index, int role) const {
    if (!index.isValid() || index.row() >= m_items.count()) return QVariant();

    const ClipItem &item = m_items[index.row()];
    if (role == TypeRole) return item.type;
    if (role == ContentRole) return item.content;
    if (role == ImageIdRole) return item.imageId;
    if (role == TimestampRole) return item.timestamp;
    if (role == IsStarredRole) return item.isStarred;
    return QVariant();
}

QHash<int, QByteArray> ClipboardModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[TypeRole] = "clipType";
    roles[ContentRole] = "clipContent";
    roles[ImageIdRole] = "clipImageId";
    roles[TimestampRole] = "clipTimestamp";
    roles[IsStarredRole] = "clipIsStarred";
    return roles;
}

QImage ClipboardModel::getImage(const QString &id) const {
    for (const auto &item : m_items) {
        if (item.imageId == id) return item.image;
    }
    return QImage();
}

bool ClipboardModel::toggleStar(int index) {
    if (index < 0 || index >= m_items.count()) return false;

    if (!m_items[index].isStarred) {
        // Kiểm tra giới hạn 50
        int starCount = 0;
        for (const auto& item : m_items) { if (item.isStarred) starCount++; }
        if (starCount >= 50) return false; // Từ chối

        m_items[index].isStarred = true;
    } else {
        m_items[index].isStarred = false;
    }

    saveStars(); // Ghi đè file

    // Nếu gỡ star mà item này cũng không nằm trong lịch sử 30 cái gần nhất -> Xóa luôn khỏi RAM
    if (!m_items[index].isStarred && !m_items[index].isRecent) {
        beginRemoveRows(QModelIndex(), index, index);
        m_items.removeAt(index);
        endRemoveRows();
    } else {
        QModelIndex idx = this->index(index, 0);
        emit dataChanged(idx, idx, {IsStarredRole});
    }
    return true;
}

void ClipboardModel::setAsCurrent(int index) {
    if (index < 0 || index >= m_items.count()) return;

    m_isInternalChange = true; // Chặn event changed để khỏi add lại chính nó
    const ClipItem &item = m_items[index];
    QMimeData *mimeData = new QMimeData;

    if (item.type == "text") mimeData->setText(item.content);
    else if (item.type == "html") mimeData->setHtml(item.content);
    else if (item.type == "image") mimeData->setImageData(item.image);

    QGuiApplication::clipboard()->setMimeData(mimeData);
    QTimer::singleShot(100, [this]() { m_isInternalChange = false; });
}

void ClipboardModel::onClipboardChanged() {
    if (m_isInternalChange) return;

    const QMimeData *mimeData = QGuiApplication::clipboard()->mimeData();
    if (!mimeData) return;

    ClipItem newItem;
    // Gán timestamp ngay từ đầu
    newItem.timestamp = QDateTime::currentDateTime().toString("HH:mm:ss dd/MM");
    newItem.isRecent = true;
    newItem.isStarred = false;

    // Bóc tách dữ liệu dựa trên định dạng
    if (mimeData->hasImage()) {
        newItem.type = "image";
        newItem.image = qvariant_cast<QImage>(mimeData->imageData());
        newItem.imageId = QUuid::createUuid().toString(QUuid::WithoutBraces);
    }
    else if (mimeData->hasHtml()) {
        newItem.type = "html";
        newItem.content = mimeData->html();
    }
    else if (mimeData->hasText()) {
        newItem.type = "text";
        newItem.content = mimeData->text();
    } else {
        return;
    }

    // ================= LOGIC CHECK TRÙNG =================
    for (int i = 0; i < m_items.count(); ++i) {
        bool isDuplicate = false;

        if (newItem.type == m_items[i].type) {
            if (newItem.type == "image") {
                // So sánh ảnh (Qt so sánh pixel-by-pixel rất nhanh với operator==)
                if (newItem.image == m_items[i].image) isDuplicate = true;
            } else {
                // So sánh chuỗi văn bản hoặc mã HTML
                if (newItem.content == m_items[i].content) isDuplicate = true;
            }
        }

        if (isDuplicate) {
            // Nếu trùng, xóa cái cũ ở vị trí i
            newItem.isStarred = m_items[i].isStarred;
            beginRemoveRows(QModelIndex(), i, i);
            m_items.removeAt(i);
            endRemoveRows();
            break; // Vì chỉ có tối đa 1 bản trùng (do ta check mỗi lần copy)
        }
    }

    // Luôn thêm bản mới nhất lên đầu danh sách
    beginInsertRows(QModelIndex(), 0, 0);
    m_items.prepend(newItem);
    endInsertRows();

    enforceLimits();
}

void ClipboardModel::enforceLimits() {
    int recentCount = 0;
    for (int i = 0; i < m_items.count(); ++i) {
        if (m_items[i].isRecent) {
            recentCount++;
            // Nếu vượt quá 30 cái lịch sử
            if (recentCount > 30) {
                m_items[i].isRecent = false;

                // Nếu nó không được gắn sao -> Xóa hoàn toàn
                if (!m_items[i].isStarred) {
                    beginRemoveRows(QModelIndex(), i, i);
                    m_items.removeAt(i);
                    endRemoveRows();
                    i--; // Lùi index lại vì vừa xóa
                } else {
                    // Nếu có sao -> Giữ lại trong RAM (nhưng bị loại khỏi tab Lịch sử)
                    QModelIndex idx = index(i, 0);
                    emit dataChanged(idx, idx);
                }
            }
        }
    }
}

void ClipboardModel::deleteItem(int index) {
    if (index < 0 || index >= m_items.count()) return;
    beginRemoveRows(QModelIndex(), index, index);
    m_items.removeAt(index);
    endRemoveRows();
    saveStars();
}

void ClipboardModel::saveStars() {
    QJsonArray array;
    for (const auto& item : m_items) {
        if (item.isStarred) {
            QJsonObject obj;
            obj["type"] = item.type;
            obj["content"] = item.content;
            obj["timestamp"] = item.timestamp;

            // Xử lý ảnh: Chuyển thành chuỗi Base64
            if (item.type == "image" && !item.image.isNull()) {
                QByteArray ba;
                QBuffer buffer(&ba);
                buffer.open(QIODevice::WriteOnly);
                item.image.save(&buffer, "PNG");
                obj["imageData"] = QString(ba.toBase64());
            }
            array.append(obj);
        }
    }
    QJsonDocument doc(array);
    QFile file(m_starsFilePath);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(doc.toJson());
        file.close();
    }
}

void ClipboardModel::loadStars() {
    QFile file(m_starsFilePath);
    if (!file.open(QIODevice::ReadOnly)) return;

    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    file.close();

    QJsonArray array = doc.array();
    for (int i = 0; i < array.size(); ++i) {
        QJsonObject obj = array[i].toObject();
        ClipItem item;
        item.type = obj["type"].toString();
        item.content = obj["content"].toString();
        item.timestamp = obj["timestamp"].toString();
        item.isStarred = true;
        item.isRecent = false; // Mặc định load từ file lên sẽ không nằm trong Clip mới

        if (item.type == "image") {
            QByteArray ba = QByteArray::fromBase64(obj["imageData"].toString().toUtf8());
            item.image.loadFromData(ba, "PNG");
            item.imageId = QUuid::createUuid().toString(QUuid::WithoutBraces);
        }
        m_items.append(item);
    }
}