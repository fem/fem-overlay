# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8
GST_ORG_MODULE=gst-plugins-bad

inherit gstreamer-meson

DESCRIPTION="Fraunhofer AAC encoder plugin for GStreamer"
KEYWORDS="~amd64 ~arm64 ~x86"

RDEPEND="media-libs/fdk-aac:=[${MULTILIB_USEDEP}]"
DEPEND="${RDEPEND}"
