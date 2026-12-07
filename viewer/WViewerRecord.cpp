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

#include "WViewerRecord.h"

// Qt includes
#include <QQuickWindow>
#include <QGuiApplication>
#include <QQuaternion>
#include <QImage>
#include <QDir>

// Splat includes
#include <WSplatView.h>

//-------------------------------------------------------------------------------------------------
// Static variables

// NOTE: A frame that moves the camera too little to sort again is saved after this many frames.
static const int RECORD_WAIT = 8;

//-------------------------------------------------------------------------------------------------
// Ctor / dtor
//-------------------------------------------------------------------------------------------------

WViewerRecord::WViewerRecord(QQuickWindow * window, WSplatView * view, const QJsonObject & config,
                             const QString & folder)
    : QObject(view), window(window), view(view), folder(folder)
{
    keys = config.value("keys").toArray();

    width  = config.value("width") .toInt(1920);
    height = config.value("height").toInt(1080);

    frames = config.value("frames").toInt(1);

    running = false;

    frame  = 0;
    sorts  = 0;
    waited = 0;

    view->setFov(config.value("fov").toDouble(60.0));

    view->setControlsEnabled(false);

    connect(view, SIGNAL(statusChanged()), this, SLOT(onStatusChanged()));

    // NOTE: frameSwapped comes from the render thread.
    connect(window, SIGNAL(frameSwapped()), this, SLOT(onFrameSwapped()), Qt::QueuedConnection);
}

//-------------------------------------------------------------------------------------------------
// Interface
//-------------------------------------------------------------------------------------------------

void WViewerRecord::start()
{
    window->resize(width, height);

    // NOTE: The record requests each frame itself.
    view->setContinuous(false);

    QDir().mkpath(folder);

    onStatusChanged();
}

//-------------------------------------------------------------------------------------------------
// Private functions
//-------------------------------------------------------------------------------------------------

// NOTE: The pose at frame / (frames - 1) along keys evenly spaced in time, each position linear
//       between two keys and each Euler angle (degrees, Qt's order) the short way round.
void WViewerRecord::setPose(int frame)
{
    int count = keys.count();

    double position = (count > 1 && frames > 1) ? double(frame) / (frames - 1) * (count - 1) : 0;

    int index = qMin(int(position), qMax(0, count - 2));

    QJsonObject a = keys.at(index).toObject();
    QJsonObject b = keys.at(qMin(index + 1, count - 1)).toObject();

    double f = position - index;

    float values[6];

    for (int i = 0; i < 3; i++)
    {
        double from = a.value("position").toArray().at(i).toDouble();
        double to   = b.value("position").toArray().at(i).toDouble();

        values[i] = from + (to - from) * f;

        from = a.value("rotation").toArray().at(i).toDouble();
        to   = b.value("rotation").toArray().at(i).toDouble();

        double angle = to - from;

        angle -= 360.0 * qRound(angle / 360.0);

        values[i + 3] = from + angle * f;
    }

    view->setCameraPosition(QVector3D(values[0], values[1], values[2]));

    view->setCameraRotation(QQuaternion::fromEulerAngles(values[3], values[4], values[5]));
}

//-------------------------------------------------------------------------------------------------
// Private slots
//-------------------------------------------------------------------------------------------------

void WViewerRecord::onStatusChanged()
{
    if (view->status() == WSplatView::Error)
    {
        qWarning("Load failed: %s", view->error().toUtf8().constData());

        QCoreApplication::exit(1);

        return;
    }

    if (running || view->status() != WSplatView::Ready) return;

    if (keys.isEmpty())
    {
        qWarning("The path has no keys.");

        QCoreApplication::exit(1);

        return;
    }

    running = true;

    sorts = view->statistics().value("sorts").toInt();

    setPose(0);

    view->update();
}

void WViewerRecord::onFrameSwapped()
{
    if (running == false) return;

    int count = view->statistics().value("sorts").toInt();

    waited++;

    // NOTE: A frame is saved once a sort of its pose has landed, one frame later.
    if (count == sorts && waited < RECORD_WAIT)
    {
        view->update();

        return;
    }

    sorts = count;

    QImage image = window->grabWindow();

    if (image.size() != QSize(width, height))
    {
        image = image.scaled(width, height, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    }

    QString fileName = folder + QString("/frame%1.png").arg(frame, 4, 10, QChar('0'));

    if (image.save(fileName) == false)
    {
        qWarning("Cannot save %s.", fileName.toUtf8().constData());

        QCoreApplication::exit(1);

        return;
    }

    frame++;

    if (frame == frames)
    {
        running = false;

        QCoreApplication::quit();

        return;
    }

    waited = 0;

    setPose(frame);

    view->update();
}
