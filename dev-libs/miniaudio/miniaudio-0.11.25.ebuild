# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Audio playback and capture library"
HOMEPAGE="https://miniaud.io/ https://github.com/mackron/miniaudio"
SRC_URI="https://github.com/mackron/miniaudio/archive/${PV}.tar.gz -> ${P}.gh.tar.gz"

MINIAUDIO_BACKEND_USE_MAP=(
	"+alsa:ALSA"
	"pulseaudio:PULSEAUDIO"
	"jack:JACK"
)

MINIAUDIO_CODEC_USE_MAP=(
	"vorbis:LIBVORBIS"
	"opus:LIBOPUS"
)

LICENSE="|| ( public-domain MIT )"
SLOT="0"
KEYWORDS="~amd64"
IUSE="
	${MINIAUDIO_BACKEND_USE_MAP[*]%:*}
	${MINIAUDIO_CODEC_USE_MAP[*]%:*}

	examples

	cpu_flags_x86_sse2
	cpu_flags_x86_avx2
	cpu_flags_arm_neon
"
REQUIRED_USE="|| ( alsa jack pulseaudio )"

RDEPEND="
	alsa? ( media-libs/alsa-lib )
	jack? ( virtual/jack )
	opus? ( media-libs/opus )
	pulseaudio? ( media-libs/libpulse )
	vorbis? ( media-libs/libvorbis )
"
DEPEND="${RDEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		"-DMINIAUDIO_BUILD_EXAMPLES=$(usex examples)"
		# tests require access to real hardware
		"-DMINIAUDIO_BUILD_TESTS=false"
		"-DMINIAUDIO_BUILD_TOOLS=false"
		"-DMINIAUDIO_FORCE_C89=true"
		"-DMINIAUDIO_NO_EXTRA_NODES=false"
		"-DMINIAUDIO_NO_DEVICEIO=false"
		"-DMINIAUDIO_NO_RESOURCE_MANAGER=false"
		"-DMINIAUDIO_NO_NODE_GRAPH=false"
		"-DMINIAUDIO_NO_ENGINE=false"
		"-DMINIAUDIO_NO_THREADING=false"
		"-DMINIAUDIO_NO_GENERATION=false"
		"-DMINIAUDIO_NO_DECODING=false"
		"-DMINIAUDIO_NO_ENCODING=false"
		"-DMINIAUDIO_USE_STDINT=true"
		"-DMINIAUDIO_DEBUG_OUTPUT=false"
		"-DMINIAUDIO_NO_RUNTIME_LINKING=false"
		"-DMINIAUDIO_NO_SSE2=$(usex cpu_flags_x86_sse2 false true)"
		"-DMINIAUDIO_NO_AVX2=$(usex cpu_flags_x86_avx2 false true)"
		"-DMINIAUDIO_NO_NEON=$(usex cpu_flags_arm_neon false true)"
	)

	local flag
	for flag in "${MINIAUDIO_CODEC_USE_MAP[@]}"; do
		mycmakeargs+=(
			"-DMINIAUDIO_NO_${flag#*:}=$(usex "${flag%:*}" false true)"
		)
	done

	local uflag
	for flag in "${MINIAUDIO_BACKEND_USE_MAP[@]}"; do
		uflag="${flag%:*}"
		uflag="${uflag#+}"
		mycmakeargs+=(
			"-DMINIAUDIO_NO_${flag#*:}=$(usex "${uflag}" false true)"
			"-DMINIAUDIO_ENABLE_${flag#*:}=$(usex "${uflag}" true false)"
		)
	done

	cmake_src_configure
}
