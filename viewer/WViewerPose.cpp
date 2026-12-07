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

#include "WViewerPose.h"

// Qt includes
#include <QQuickWindow>
#include <QQuaternion>
#include <QKeyEvent>
#include <QJsonArray>

// Splat includes
#include <WSplatView.h>

//-------------------------------------------------------------------------------------------------
// Ctor / dtor
//-------------------------------------------------------------------------------------------------

WViewerPose::WViewerPose(QQuickWindow * window, WSplatView * view, const QJsonObject & config)
    : QObject(view), window(window), view(view)
{
    key = config.value("keys").toArray().first().toObject();

    width  = config.value("width") .toInt(1920);
    height = config.value("height").toInt(1080);

    view->setFov(config.value("fov").toDouble(60.0));

    connect(view, SIGNAL(statusChanged()), this, SLOT(onStatusChanged()));

    view->installEventFilter(this);
}

//-------------------------------------------------------------------------------------------------
// Interface
//-------------------------------------------------------------------------------------------------

void WViewerPose::start()
{
    window->resize(width, height);
}

//-------------------------------------------------------------------------------------------------
// Private functions
//-------------------------------------------------------------------------------------------------

void WViewerPose::reset()
{
    QJsonArray position = key.value("position").toArray();
    QJsonArray rotation = key.value("rotation").toArray();

    view->resetCamera();

    view->setCameraPosition(QVector3D(position.at(0).toDouble(), position.at(1).toDouble(),
                                      position.at(2).toDouble()));

    view->setCameraRotation(QQuaternion::fromEulerAngles(rotation.at(0).toDouble(),
                                                         rotation.at(1).toDouble(),
                                                         rotation.at(2).toDouble()));
}

//-------------------------------------------------------------------------------------------------
// Protected QObject reimplementation
//-------------------------------------------------------------------------------------------------

// NOTE: R goes back to the first key, instead of the start pose (Main.qml).
/* virtual */ bool WViewerPose::eventFilter(QObject * watched, QEvent * event)
{
    if (event->type() == QEvent::KeyPress
        &&
        static_cast<QKeyEvent *> (event)->key() == Qt::Key_R)
    {
        reset();

        return true;
    }

    return QObject::eventFilter(watched, event);
}

//-------------------------------------------------------------------------------------------------
// Private slots
//-------------------------------------------------------------------------------------------------

// NOTE: A load puts the camera at its start pose, the first key replaces it.
void WViewerPose::onStatusChanged()
{
    if (view->status() == WSplatView::Ready) reset();
}
