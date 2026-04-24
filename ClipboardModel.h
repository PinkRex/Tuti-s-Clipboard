#ifndef CLIPBOARDMODEL_H
#define CLIPBOARDMODEL_H

#pragma once
#include <QAbstractListModel>
#include <QGuiApplication>
#include <QTimer>
#include <QClipboard>
#include <QMimeData>
#include <QDateTime>
#include <QImage>
#include <QUuid>
#include <QStandardPaths>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QBuffer>

struct ClipItem {
    QString type;
    QString content;
    QImage image;
    QString imageId;
    QString timestamp;
    bool isRecent = true;
    bool isStarred = false;
};

class ClipboardModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum ClipRoles {
        TypeRole = Qt::UserRole + 1,
        ContentRole,
        ImageIdRole,
        TimestampRole,
        IsStarredRole
    };

    explicit ClipboardModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    QImage getImage(const QString &id) const;

    Q_INVOKABLE void setAsCurrent(int index);
    Q_INVOKABLE void deleteItem(int index);
    Q_INVOKABLE bool toggleStar(int index);

private slots:
    void onClipboardChanged();

private:
    void loadStars();
    void saveStars();
    void enforceLimits();

    QList<ClipItem> m_items;
    bool m_isInternalChange = false;
    QString m_starsFilePath;
};

#endif // CLIPBOARDMODEL_H
