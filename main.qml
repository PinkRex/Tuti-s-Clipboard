import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import Qt.labs.qmlmodels 1.0

Window {
    id: root
    width: 480
    height: 650
    visible: false
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    property bool isDarkTheme: true

    property color bgMain: isDarkTheme ? "#1e1e1e" : "#f0f0f0"
    property color bgPanel: isDarkTheme ? "#252526" : "#ffffff"
    property color bgHover: isDarkTheme ? "#333333" : "#e4e4e4"
    property color textMain: isDarkTheme ? "#d4d4d4" : "#222222"
    property color textHeader: isDarkTheme ? "#ffffff" : "#000000"
    property color borderColor: isDarkTheme ? "#3e3e3e" : "#cccccc"
    property color accentColor: isDarkTheme ? "#007acc" : "#005999"

    color: bgMain

    function showWindow() {
        isDarkTheme = clipboardModel.isSystemDarkTheme();

        var optimalPos = clipboardModel.getOptimalPopupPosition(root.width, root.height);
        root.x = optimalPos.x;
        root.y = optimalPos.y;

        root.visible = true;
        root.requestActivate();
        searchField.forceActiveFocus();
    }

    onActiveFocusItemChanged: {
        if (!activeFocusItem) root.visible = false;
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: borderColor
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                height: 40
                color: bgPanel
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 5

                    Text {
                        text: "Clipboard Manager"
                        color: textHeader
                        font.bold: true
                        font.pixelSize: 14
                        Layout.fillWidth: true
                    }

                    ToolButton {
                        text: "⏻" // Biểu tượng Power
                        contentItem: Text {
                            text: parent.text
                            color: parent.hovered ? "#ff4d4d" : textMain
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 16
                        }
                        onClicked: {
                            Qt.quit() // Lệnh này sẽ đóng app, giải phóng RAM và xóa Socket
                        }
                    }

                    ToolButton {
                        text: "✕"
                        contentItem: Text {
                            text: parent.text
                            color: parent.hovered ? "#ff4d4d" : textMain
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 14
                        }
                        onClicked: root.visible = false
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 50
                color: bgMain
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Tìm kiếm nội dung..."
                        color: textHeader
                        background: Rectangle { color: bgPanel; border.color: borderColor; radius: 4; border.width: 1 }
                        onTextChanged: clipboardModel.searchQuery = text
                    }

                    ComboBox {
                        model: ["Mới nhất", "Cũ nhất"]
                        background: Rectangle { color: bgPanel; border.color: borderColor; radius: 4; border.width: 1 }
                        contentItem: Text {
                            text: parent.displayText
                            color: textHeader
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 10
                        }
                        onCurrentIndexChanged: clipboardModel.sortNewestFirst = (currentIndex === 0)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.bottomMargin: 5

                CheckBox {
                    text: "Text"
                    checked: true
                    contentItem: Text {
                        text: parent.text
                        font: parent.font
                        color: textHeader
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: parent.indicator.width + parent.spacing
                    }
                    onCheckedChanged: clipboardModel.showText = checked
                }

                CheckBox {
                    text: "Hình ảnh"
                    checked: true
                    contentItem: Text {
                        text: parent.text
                        font: parent.font
                        color: textHeader
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: parent.indicator.width + parent.spacing
                    }
                    onCheckedChanged: clipboardModel.showImage = checked
                }

                CheckBox {
                    text: "Bảng/HTML"
                    checked: true
                    contentItem: Text {
                        text: parent.text
                        font: parent.font
                        color: textHeader
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: parent.indicator.width + parent.spacing
                    }
                    onCheckedChanged: clipboardModel.showHtml = checked
                }
            }

            // ================= TABS =================
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    color: clipboardModel.currentTab === 0 ? bgMain : bgPanel
                    Text { anchors.centerIn: parent; text: "LỊCH SỬ (30)"; color: textHeader; font.bold: clipboardModel.currentTab === 0 }
                    MouseArea { anchors.fill: parent; onClicked: clipboardModel.currentTab = 0 }
                    Rectangle { width: parent.width; height: 2; color: accentColor; anchors.bottom: parent.bottom; visible: clipboardModel.currentTab === 0 }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    color: clipboardModel.currentTab === 1 ? bgMain : bgPanel
                    Text { anchors.centerIn: parent; text: "YÊU THÍCH (50)"; color: textHeader; font.bold: clipboardModel.currentTab === 1 }
                    MouseArea { anchors.fill: parent; onClicked: clipboardModel.currentTab = 1 }
                    Rectangle { width: parent.width; height: 2; color: accentColor; anchors.bottom: parent.bottom; visible: clipboardModel.currentTab === 1 }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: borderColor }

            ListView {
                id: listView
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: clipboardModel
                spacing: 5
                boundsBehavior: Flickable.StopAtBounds

                delegate: DelegateChooser {
                    role: "clipType"

                    DelegateChoice {
                        roleValue: "text"
                        Rectangle {
                            width: listView.width - 20
                            x: (listView.width - width) / 2
                            height: Math.max(80, textContentColumn.implicitHeight + 25)
                            color: hoverAreaText.containsMouse ? bgHover : bgPanel
                            border.color: borderColor
                            border.width: 1
                            radius: 6

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Text {
                                    text: index + 1
                                    font.bold: true
                                    font.pixelSize: 14
                                    color: accentColor
                                    Layout.alignment: Qt.AlignTop
                                }

                                ColumnLayout {
                                    id: textContentColumn
                                    Layout.fillWidth: true
                                    spacing: 5

                                    Text {
                                        Layout.fillWidth: true
                                        text: clipContent
                                        color: textMain
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 3
                                        elide: Text.ElideRight
                                        font.pixelSize: 13
                                        lineHeight: 1.2
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // 1. Hiển thị thời gian
                                        Text {
                                            text: clipTimestamp
                                            color: isDarkTheme ? "#777777" : "#999999"
                                            font.pixelSize: 11
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        // 2. Thẻ Tag (Badge) hiển thị Type
                                        Rectangle {
                                            Layout.alignment: Qt.AlignVCenter
                                            width: textTypeLabel.implicitWidth + 10
                                            height: textTypeLabel.implicitHeight + 4
                                            color: isDarkTheme ? "#333333" : "#e0e0e0" // Nền tag xám nhẹ
                                            radius: 4

                                            Text {
                                                id: textTypeLabel
                                                anchors.centerIn: parent
                                                // Tự động viết hoa và đổi tên cho đẹp
                                                text: clipType === "html" ? "HTML/TABLE" : clipType.toUpperCase()
                                                color: isDarkTheme ? "#aaaaaa" : "#666666"
                                                font.pixelSize: 9
                                                font.bold: true
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.alignment: Qt.AlignTop
                                    spacing: 0

                                    // 1. Nút Xóa (như cũ)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text { text: "✕"; font.pixelSize: 12; color: parent.hovered ? "#ff4d4d" : borderColor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        onClicked: { var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row; clipboardModel.sourceModel.deleteItem(sourceIdx); }
                                    }

                                    // 2. Nút Star (mới)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text {
                                            text: clipIsStarred ? "★" : "☆"
                                            font.pixelSize: 16
                                            color: clipIsStarred ? "#ffc107" : borderColor
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                        onClicked: {
                                            var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row;
                                            var success = clipboardModel.sourceModel.toggleStar(sourceIdx);
                                            if (!success) { toastAnim.restart(); } // Chạy hoạt ảnh Toast báo lỗi
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: hoverAreaText
                                anchors.fill: parent
                                hoverEnabled: true
                                z: -1
                                onClicked: {
                                    clipboardModel.sourceModel.setAsCurrent(clipboardModel.mapToSource(clipboardModel.index(index, 0)).row)
                                    root.visible = false
                                }
                            }
                        }
                    }

                    DelegateChoice {
                        roleValue: "image"
                        Rectangle {
                            width: listView.width - 20
                            x: (listView.width - width) / 2
                            height: 140
                            color: hoverAreaImg.containsMouse ? bgHover : bgPanel
                            border.color: borderColor
                            border.width: 1
                            radius: 6

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Text { text: index + 1; font.bold: true; font.pixelSize: 14; color: accentColor; Layout.alignment: Qt.AlignTop }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 5

                                    Image {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        source: "image://clipboard/" + clipImageId
                                        fillMode: Image.PreserveAspectFit
                                        horizontalAlignment: Image.AlignLeft
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // 1. Hiển thị thời gian
                                        Text {
                                            text: clipTimestamp
                                            color: isDarkTheme ? "#777777" : "#999999"
                                            font.pixelSize: 11
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        // 2. Thẻ Tag (Badge) hiển thị Type
                                        Rectangle {
                                            Layout.alignment: Qt.AlignVCenter
                                            width: imageTypeLabel.implicitWidth + 10
                                            height: imageTypeLabel.implicitHeight + 4
                                            color: isDarkTheme ? "#333333" : "#e0e0e0" // Nền tag xám nhẹ
                                            radius: 4

                                            Text {
                                                id: imageTypeLabel
                                                anchors.centerIn: parent
                                                // Tự động viết hoa và đổi tên cho đẹp
                                                text: clipType === "html" ? "HTML/TABLE" : clipType.toUpperCase()
                                                color: isDarkTheme ? "#aaaaaa" : "#666666"
                                                font.pixelSize: 9
                                                font.bold: true
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.alignment: Qt.AlignTop
                                    spacing: 0

                                    // 1. Nút Xóa (như cũ)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text { text: "✕"; font.pixelSize: 12; color: parent.hovered ? "#ff4d4d" : borderColor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        onClicked: { var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row; clipboardModel.sourceModel.deleteItem(sourceIdx); }
                                    }

                                    // 2. Nút Star (mới)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text {
                                            text: clipIsStarred ? "★" : "☆"
                                            font.pixelSize: 16
                                            color: clipIsStarred ? "#ffc107" : borderColor
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                        onClicked: {
                                            var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row;
                                            var success = clipboardModel.sourceModel.toggleStar(sourceIdx);
                                            if (!success) { toastAnim.restart(); } // Chạy hoạt ảnh Toast báo lỗi
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: hoverAreaImg
                                anchors.fill: parent; hoverEnabled: true; z: -1
                                onClicked: { clipboardModel.sourceModel.setAsCurrent(clipboardModel.mapToSource(clipboardModel.index(index, 0)).row); root.visible = false }
                            }
                        }
                    }

                    DelegateChoice {
                        roleValue: "html"
                        Rectangle {
                            width: listView.width - 20
                            x: (listView.width - width) / 2
                            height: 140
                            color: hoverAreaHtml.containsMouse ? bgHover : bgPanel
                            border.color: borderColor
                            border.width: 1
                            radius: 6

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Text { text: index + 1; font.bold: true; font.pixelSize: 14; color: accentColor; Layout.alignment: Qt.AlignTop }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: 5

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        color: "#ffffff"
                                        border.color: "#cccccc"
                                        border.width: 1
                                        clip: true

                                        ScrollView {
                                            anchors.fill: parent
                                            anchors.margins: 5
                                            contentWidth: htmlPreviewText.implicitWidth
                                            contentHeight: htmlPreviewText.implicitHeight

                                            Text {
                                                id: htmlPreviewText
                                                text: clipContent
                                                textFormat: Text.RichText
                                                color: "#000000"
                                                wrapMode: Text.NoWrap
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // 1. Hiển thị thời gian
                                        Text {
                                            text: clipTimestamp
                                            color: isDarkTheme ? "#777777" : "#999999"
                                            font.pixelSize: 11
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        // 2. Thẻ Tag (Badge) hiển thị Type
                                        Rectangle {
                                            Layout.alignment: Qt.AlignVCenter
                                            width: tableTypeLabel.implicitWidth + 10
                                            height: tableTypeLabel.implicitHeight + 4
                                            color: isDarkTheme ? "#333333" : "#e0e0e0" // Nền tag xám nhẹ
                                            radius: 4

                                            Text {
                                                id: tableTypeLabel
                                                anchors.centerIn: parent
                                                // Tự động viết hoa và đổi tên cho đẹp
                                                text: clipType === "html" ? "HTML/TABLE" : clipType.toUpperCase()
                                                color: isDarkTheme ? "#aaaaaa" : "#666666"
                                                font.pixelSize: 9
                                                font.bold: true
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.alignment: Qt.AlignTop
                                    spacing: 0

                                    // 1. Nút Xóa (như cũ)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text { text: "✕"; font.pixelSize: 12; color: parent.hovered ? "#ff4d4d" : borderColor; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        onClicked: { var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row; clipboardModel.sourceModel.deleteItem(sourceIdx); }
                                    }

                                    // 2. Nút Star (mới)
                                    ToolButton {
                                        width: 28; height: 28
                                        contentItem: Text {
                                            text: clipIsStarred ? "★" : "☆"
                                            font.pixelSize: 16
                                            color: clipIsStarred ? "#ffc107" : borderColor
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                        onClicked: {
                                            var sourceIdx = clipboardModel.mapToSource(clipboardModel.index(index, 0)).row;
                                            var success = clipboardModel.sourceModel.toggleStar(sourceIdx);
                                            if (!success) { toastAnim.restart(); } // Chạy hoạt ảnh Toast báo lỗi
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: hoverAreaHtml
                                anchors.fill: parent; hoverEnabled: true; z: -1
                                onClicked: { clipboardModel.sourceModel.setAsCurrent(clipboardModel.mapToSource(clipboardModel.index(index, 0)).row); root.visible = false }
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: borderColor }

            Rectangle {
                Layout.fillWidth: true
                height: 30
                color: accentColor
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    Text { text: "© Duc Nguyen"; color: "#ffffff"; font.pixelSize: 11 }
                    Item { Layout.fillWidth: true }
                    Text { text: "v1.0.0"; color: "#ffffff"; font.pixelSize: 11 }
                }
            }
        }
    }

    Rectangle {
        id: toastMsg
        width: 250; height: 40
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 50
        color: "#ff4d4d"
        radius: 20
        opacity: 0
        visible: opacity > 0

        Text {
            anchors.centerIn: parent
            text: "Đã đạt giới hạn 50 mục Yêu thích!"
            color: "white"
            font.bold: true
            font.pixelSize: 12
        }

        SequentialAnimation {
            id: toastAnim
            NumberAnimation { target: toastMsg; property: "opacity"; to: 1.0; duration: 200 }
            PauseAnimation { duration: 2000 }
            NumberAnimation { target: toastMsg; property: "opacity"; to: 0.0; duration: 500 }
        }
    }
}