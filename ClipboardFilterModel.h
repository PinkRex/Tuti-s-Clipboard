#ifndef CLIPBOARDFILTERMODEL_H
#define CLIPBOARDFILTERMODEL_H

#pragma once
#include <QSortFilterProxyModel>
#include <QProcess>
#include <QPoint>
#include <QCursor>
#include <QScreen>           // THÊM DÒNG NÀY
#include <QGuiApplication>

class ClipboardFilterModel : public QSortFilterProxyModel {
    Q_OBJECT
    Q_PROPERTY(QString searchQuery READ searchQuery WRITE setSearchQuery NOTIFY filterChanged)
    Q_PROPERTY(int currentTab READ currentTab WRITE setCurrentTab NOTIFY filterChanged)
    Q_PROPERTY(bool showText READ showText WRITE setShowText NOTIFY filterChanged)
    Q_PROPERTY(bool showImage READ showImage WRITE setShowImage NOTIFY filterChanged)
    Q_PROPERTY(bool showHtml READ showHtml WRITE setShowHtml NOTIFY filterChanged)
    Q_PROPERTY(bool sortNewestFirst READ sortNewestFirst WRITE setSortNewestFirst NOTIFY filterChanged)

public:
    explicit ClipboardFilterModel(QObject *parent = nullptr);

    Q_INVOKABLE bool isSystemDarkTheme() const;
    Q_INVOKABLE QPoint getOptimalPopupPosition(int appWidth, int appHeight) const;

    QString searchQuery() const;
    void setSearchQuery(const QString &query);

    bool showText() const;
    void setShowText(bool show);

    bool showImage() const;
    void setShowImage(bool show);

    bool showHtml() const;
    void setShowHtml(bool show);

    bool sortNewestFirst() const;
    void setSortNewestFirst(bool newest);

    int currentTab() const;
    void setCurrentTab(int tab);

signals:
    void filterChanged();

protected:
    bool filterAcceptsRow(int source_row, const QModelIndex &source_parent) const override;
    bool lessThan(const QModelIndex &source_left, const QModelIndex &source_right) const override;

private:
    QString m_searchQuery;
    bool m_showText = true;
    bool m_showImage = true;
    bool m_showHtml = true;
    bool m_sortNewestFirst = true;
    int m_currentTab = 0;
};

#endif // CLIPBOARDFILTERMODEL_H
