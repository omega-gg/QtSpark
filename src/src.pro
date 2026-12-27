include(../splat.pri)

TARGET = Splat$$SPLAT_SUFFIX

DESTDIR = $$SPLAT_LIB

TEMPLATE = lib

QT += quick concurrent gui-private

# NOTE: zlib for SPZ: the copy bundled with Qt when the kit ships one, as on Windows, the system
#       zlib otherwise. The Linux kit has none.
qtHaveModule(zlib-private) {
    QT += zlib-private
} else {
    LIBS += -lz
}

win32:CONFIG += dll

DEFINES += SPLAT_LIBRARY

include(shaders.pri)

HEADERS += Splat.h \
           WSplatReceiver.h \
           WSplatMath.h \
           WPackedSplats.h \
           WSplatPly.h \
           WSplatSpz.h \
           WSplatLoader.h \
           WSplatSort.h \
           WSplatAccumulator.h \
           WSplatRenderer.h \
           WSplatRenderer_p.h \
           WSplatControls.h \
           WSplatOrbitControls.h \
           WSplatView.h \
           WSplatView_p.h

SOURCES += WSplatMath.cpp \
           WPackedSplats.cpp \
           WSplatPly.cpp \
           WSplatSpz.cpp \
           WSplatLoader.cpp \
           WSplatSort.cpp \
           WSplatAccumulator.cpp \
           WSplatRenderer.cpp \
           WSplatRendererCapture.cpp \
           WSplatReadbackD3D11.cpp \
           WSplatReadbackGL.cpp \
           WSplatControls.cpp \
           WSplatOrbitControls.cpp \
           WSplatView.cpp \
           3rdparty/zstd/zstddeclib.c

# NOTE: The DLL lands next to the executables so they run without a deploy step.
win32:DLLDESTDIR = $$SPLAT_BIN
