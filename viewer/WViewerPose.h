//=================================================================================================
/*
    Copyright (C) 2026 Splat authors.

    Author: Benjamin Arnaud. <http://bunjee.me> <bunjee@omega.gg>

    This file is part of Splat.

    - GNU Lesser General Public License Usage:
    This file may be used under the terms of the GNU Lesser General Public License version 3 as
    published by the Free Software Foundation and appearing in the LICENSE.md file included in the
    packaging of this file. Please review the following information to ensure the GNU Lesser
    General Public License requirements will be met: https://www.gnu.org/licenses/lgpl.html.

    - Private License Usage:
    Splat licensees holding valid private licenses may use this file in accordance with the
    private license agreement provided with the Software or, alternatively, in accordance with the
    terms contained in written agreement between you and Splat authors. For further information
    contact us at contact@omega.gg.
*/
//=================================================================================================

#ifndef WVIEWERPOSE_H
#define WVIEWERPOSE_H

// Qt includes
#include <QObject>
#include <QJsonObject>
#include <QPointer>

// Forward declarations
class QQuickWindow;
class WSplatView;

// NOTE: The pose: opens a SplatView at the size, the field of view and the first key of a path
//       file (MANUAL, Recording), R goes back to that key. Main.qml shows the camera pose.
class WViewerPose : public QObject
{
    Q_OBJECT

public:
    WViewerPose(QQuickWindow * window, WSplatView * view, const QJsonObject & config);

public: // Interface
    void start();

private: // Functions
    void reset();

protected: // QObject reimplementation
    /* virtual */ bool eventFilter(QObject * watched, QEvent * event);

private slots:
    void onStatusChanged();

private: // Variables
    QPointer<QQuickWindow> window;
    QPointer<WSplatView>   view;

    QJsonObject key;

    int width;
    int height;
};

#endif // WVIEWERPOSE_H
