# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake desktop edo systemd xdg

DESCRIPTION="Cue-based audio playback system for live sound"
HOMEPAGE="https://tdoukinitsas.github.io/liveplay/ https://github.com/tdoukinitsas/liveplay"
SRC_URI="
	https://github.com/tdoukinitsas/liveplay/archive/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/tdoukinitsas/liveplay/releases/download/v${PV}/${PN}_${PV}_amd64.deb
"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="-* ~amd64"

RDEPEND="
	dev-cpp/cpp-httplib:=
	dev-libs/libsodium:=
	>=dev-libs/miniaudio-0.11.25
	dev-libs/miniz:=
	media-libs/taglib:=
	media-libs/rtmidi:=
	net-libs/crow
	virtual/zlib:=
"
DEPEND="
	${RDEPEND}
	dev-cpp/nlohmann_json
"
BDEPEND="
	virtual/pkgconfig
"

PATCHES=(
	"${FILESDIR}/${PN}-2.6.0-system-miniaudio.patch"
	"${FILESDIR}/${PN}-2.6.0-libsodium.patch"
)

CMAKE_USE_DIR="${WORKDIR}/${P}/server"

QA_PREBUILT="/opt/LivePlay/*"

src_unpack() {
	default

	unpack "${WORKDIR}"/data.tar.xz
	edo mv -v opt usr "${S}"/
}

src_install() {
	cmake_src_install

	systemd_newuserunit "${FILESDIR}/liveplay-server-user.service" "liveplay-server.service"

	insinto /opt/LivePlay
	doins -r opt/LivePlay/{chrome_100_percent.pak,chrome_200_percent.pak,icudtl.dat,resources.pak,snapshot_blob.bin,v8_context_snapshot.bin,vk_swiftshader_icd.json,locales}

	insinto /opt/LivePlay/resources
	doins -r opt/LivePlay/resources/{apparmor-profile,app.asar,app.asar.unpacked,app-update.yml,package-type}

	exeinto /opt/LivePlay
	doexe opt/LivePlay/{chrome_crashpad_handler,chrome-sandbox,libEGL.so,libffmpeg.so,libGLESv2.so,libvk_swiftshader.so,libvulkan.so.1,liveplay}

	domenu usr/share/applications/*.desktop
	local sz
	local size
	for sz in usr/share/icons/hicolor/*; do
		size="$(basename "${sz}")"
		local ctx
		local context
		for ctx in usr/share/icons/hicolor/"${size}"/*; do
			context="$(basename "${ctx}")"
			doicon -s "${size%x*}" -c "${context}" usr/share/icons/hicolor/"${size}"/"${context}"/*
		done
	done

	insinto /usr/share/mime/packages
	doins usr/share/mime/packages/*.xml
}
