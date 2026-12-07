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

#ifndef WVIEWERRECORD_H
#define WVIEWERRECORD_H

// Qt includes
#include <QObject>
#include <QJsonObject>
#include <QJsonArray>
#include <QPointer>

// Forward declarations
class QQuickWindow;
class WSplatView;

// NOTE: The record: moves the camera of a SplatView along the keys of a path file (MANUAL,
//       Recording) and saves each frame in a folder, once its sort has landed.
class WViewerRecord : public QObject
{
    Q_OBJECT

public:
    WViewerRecord(QQuickWindow * window, WSplatView * view, const QJsonObject & config,
                  const QString & folder);

public: // Interface
    void start();

private: // Functions
    void setPose(int frame);

private slots:
    void onStatusChanged();

    void onFrameSwapped();

private: // Variables
    QPointer<QQuickWindow> window;
    QPointer<WSplatView>   view;

    QJsonArray keys;

    QString folder;

    int width;
    int height;

    int frames;

    bool running;

    int frame;
    int sorts;
    int waited;
};

#endif // WVIEWERRECORD_H
