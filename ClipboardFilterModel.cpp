#include "ClipboardFilterModel.h"
#include "ClipboardModel.h" // Để lấy TypeRole, ContentRole

ClipboardFilterModel::ClipboardFilterModel(QObject *parent) : QSortFilterProxyModel(parent) {
    // Sắp xếp động mỗi khi dữ liệu thay đổi
    setDynamicSortFilter(true);
}

bool ClipboardFilterModel::isSystemDarkTheme() const {
    QProcess process;

    // 1. Check theo chuẩn mới của GNOME (Ubuntu 22.04 trở lên)
    process.start("gsettings", QStringList() << "get" << "org.gnome.desktop.interface" << "color-scheme");
    process.waitForFinished(500);
    QString output = process.readAllStandardOutput().trimmed();

    if (output.contains("prefer-dark")) return true;
    if (output.contains("default")) return false; // Light theme

    // 2. Fallback check theo chuẩn cũ (Ubuntu 20.04 trở xuống)
    process.start("gsettings", QStringList() << "get" << "org.gnome.desktop.interface" << "gtk-theme");
    process.waitForFinished(500);
    output = process.readAllStandardOutput().trimmed();

    return output.contains("dark", Qt::CaseInsensitive);
}

QPoint ClipboardFilterModel::getOptimalPopupPosition(int appWidth, int appHeight) const {
    QPoint pos = QCursor::pos();

    // 1. Tìm xem chuột đang nằm ở màn hình nào (Monitor 1, 2 hay 3...)
    QScreen *currentScreen = QGuiApplication::screenAt(pos);
    if (!currentScreen) currentScreen = QGuiApplication::primaryScreen();

    // 2. Lấy khung ranh giới (Geometry) của riêng màn hình đó
    QRect screenGeo = currentScreen->geometry();

    // 3. Tính toán chống tràn lề theo ranh giới của màn hình hiện tại
    if (pos.x() + appWidth > screenGeo.right()) {
        pos.setX(screenGeo.right() - appWidth - 10);
    }

    if (pos.y() + appHeight > screenGeo.bottom()) {
        pos.setY(screenGeo.bottom() - appHeight - 40); // 40px trừ hao taskbar
    }

    return pos;
}

QString ClipboardFilterModel::searchQuery() const { return m_searchQuery; }
void ClipboardFilterModel::setSearchQuery(const QString &query) {
    if (m_searchQuery != query) {
        m_searchQuery = query;
        invalidateFilter();
        emit filterChanged();
    }
}

bool ClipboardFilterModel::showText() const { return m_showText; }
void ClipboardFilterModel::setShowText(bool show) {
    if (m_showText != show) { m_showText = show; invalidateFilter(); emit filterChanged(); }
}

bool ClipboardFilterModel::showImage() const { return m_showImage; }
void ClipboardFilterModel::setShowImage(bool show) {
    if (m_showImage != show) { m_showImage = show; invalidateFilter(); emit filterChanged(); }
}

bool ClipboardFilterModel::showHtml() const { return m_showHtml; }
void ClipboardFilterModel::setShowHtml(bool show) {
    if (m_showHtml != show) { m_showHtml = show; invalidateFilter(); emit filterChanged(); }
}

bool ClipboardFilterModel::sortNewestFirst() const { return m_sortNewestFirst; }
void ClipboardFilterModel::setSortNewestFirst(bool newest) {
    if (m_sortNewestFirst != newest) {
        m_sortNewestFirst = newest;
        sort(0, newest ? Qt::AscendingOrder : Qt::DescendingOrder);
        emit filterChanged();
    }
}

int ClipboardFilterModel::currentTab() const { return m_currentTab; }
void ClipboardFilterModel::setCurrentTab(int tab) {
    if (m_currentTab != tab) {
        m_currentTab = tab;
        invalidateFilter();
        emit filterChanged();
    }
}

bool ClipboardFilterModel::filterAcceptsRow(int source_row, const QModelIndex &source_parent) const {
    QModelIndex index = sourceModel()->index(source_row, 0, source_parent);

    bool isStarred = sourceModel()->data(index, ClipboardModel::IsStarredRole).toBool();
    if (m_currentTab == 1 && !isStarred) return false;

    QString type = sourceModel()->data(index, ClipboardModel::TypeRole).toString();
    QString content = sourceModel()->data(index, ClipboardModel::ContentRole).toString();

    // Lọc theo loại (Type)
    if (type == "text" && !m_showText) return false;
    if (type == "image" && !m_showImage) return false;
    if (type == "html" && !m_showHtml) return false;

    // Lọc theo từ khóa (Search)
    if (!m_searchQuery.isEmpty() && type != "image") {
        return content.contains(m_searchQuery, Qt::CaseInsensitive);
    }
    return true;
}

bool ClipboardFilterModel::lessThan(const QModelIndex &source_left, const QModelIndex &source_right) const {
    // Vì C++ model mình luôn prepend (thêm vào đầu), nên index nhỏ = mới nhất
    return source_left.row() < source_right.row();
}