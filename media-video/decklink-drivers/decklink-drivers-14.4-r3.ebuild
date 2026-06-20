# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop edo systemd linux-mod-r1 udev

DESCRIPTION="Desktop Video drivers & tools for products by Blackmagic Design (e.g. DeckLink)"
HOMEPAGE="https://www.blackmagicdesign.com/"

# Desktop Video Revision
REV="a6"

# SDK Package Version
SDK_VERSION="$(ver_cut 1-2)"

SRC_URI="
	Blackmagic_Desktop_Video_Linux_${PV}.tar.gz
	headers? ( Blackmagic_DeckLink_SDK_${SDK_VERSION}.zip )
"
UNPACKED_DIR="desktopvideo-${PV}${REV}-x86_64"

S="${WORKDIR}"

LICENSE="BlackmagicDesktopVideo"
# artifical SONAME is subslot
SLOT="0/${PV}"
# Some files are precompiled binaries for amd64 only
KEYWORDS="-* ~amd64"
IUSE="autostart +headers system-qt X"
# xdg autostart is used, so it won't work on a machine without desktop
REQUIRED_USE="autostart? ( X )"
RESTRICT="fetch"

# libcxx version constrained due to dynamic linking issues with precompiled binaries
RDEPEND="
	<llvm-runtimes/libcxx-21
	<llvm-runtimes/libcxxabi-21
	virtual/libusb
	virtual/udev

	X? (
		system-qt?  (
			dev-qt/qtcore:5
			dev-qt/qtnetwork:5
			dev-qt/qtgui:5
			dev-qt/qtdbus:5
			dev-qt/qtwidgets:5
		)
	)
"
BDEPEND="
	app-arch/unzip
	dev-util/patchelf
"

CONFIG_CHECK="
	SOUND
	SND
	SND_PCM
"

PATCHES=(
	"${FILESDIR}/${P}-r2-fix-c-prototypes.patch"
	"${FILESDIR}/${P}-r2-fix-kernel-6.15-compat.patch"
	"${FILESDIR}/${P}-r2-fix-shipped-build.patch"
)

QA_PREBUILT="usr/*"

pkg_nofetch() {
	einfo "Please visit ${HOMEPAGE} and download \"Desktop Video ${PV} for Linux\""
	if use headers; then
		einfo "and \"Desktop Video ${SDK_VERSION} SDK for Linux\""
	fi
	einfo "for your product from the support section and move it to DISTDIR"
	einfo ""
	einfo "  expected filenames: ${SRC_URI}"
	einfo ""
	einfo "The license should be shown and has to be accepted before the download"
	einfo "starts."
}

src_unpack() {
	# shellcheck disable=SC2086
	unpack ${A}

	cd "${WORKDIR}" || die
	tar -xf "Blackmagic_Desktop_Video_Linux_${PV}/other/x86_64/${UNPACKED_DIR}.tar.gz" \
		|| die "Failed to unpack driver sources"
	mv -v "${UNPACKED_DIR}" "desktopvideo" || die
	local d
	for d in "blackmagic" "blackmagic-io"; do
		mv -v "desktopvideo/usr/src/${d}-${PV}${REV}" "desktopvideo/usr/src/${d}" || die
	done
}

src_prepare() {
	default
	sed -i "s:usr/lib:usr/$(get_libdir):g" \
		desktopvideo/usr/lib/systemd/system/* \
		desktopvideo/etc/udev/rules.d/* \
		|| die "Failed to correct lib paths in config files"
}

src_compile() {
	# library/tools are binary but kernel module requires compilation
	local modlist=(
		blackmagic="misc:${S}/desktopvideo/usr/src/blackmagic"
		blackmagic-io="misc:${S}/desktopvideo/usr/src/blackmagic-io"
	)
	local modargs=(
		KERNELRELEASE="${KV_FULL}"
	)
	linux-mod-r1_src_compile

	# DeckLink ignores ABI compatiblity but doesn't set SONAME,
	# so we cautiously set SONAME to the full version manually
	pushd "desktopvideo/usr/lib" || die
	local lib
	for lib in lib*.so; do
		edo patchelf --set-soname "${lib}.${PV}" "${lib}"
		mv -v "${lib}" "${lib}.${PV}" || die "Failed to rename library"
		ln -sv "${lib}.${PV}" "${lib}"
	done
}

src_install() {
	linux-mod-r1_src_install

	pushd desktopvideo || die
	udev_dorules etc/udev/rules.d/*.rules

	insinto /etc/dracut.conf.d
	doins etc/dracut.conf.d/*.conf

	dolib.so usr/lib/lib*.so usr/lib/lib*.so."${PV}"
	dodir "/usr/$(get_libdir)/blackmagic/DesktopVideo"
	cp -vR usr/lib/blackmagic/DesktopVideo/* \
		"${ED}/usr/$(get_libdir)/blackmagic/DesktopVideo" \
		|| die "Failed to copy libs and firmware"

	dosym \
		"../$(get_libdir)/blackmagic/DesktopVideo/DesktopVideoUpdateTool" \
		/usr/bin/DesktopVideoUpdateTool
	dosym \
		"../$(get_libdir)/blackmagic/DesktopVideo/DesktopVideoHelper" \
		/usr/sbin/DesktopVideoHelper
	use X && dosym \
		"../$(get_libdir)/blackmagic/DesktopVideo/BlackmagicDesktopVideoSetup" \
		/usr/bin/BlackmagicDesktopVideoSetup

	if use X; then
		domenu usr/share/applications/*.desktop
		dodoc -r usr/share/doc/*

		local icon_size
		for icon_size in 256 128 48 32 16; do
			doicon -s ${icon_size} usr/share/icons/hicolor/${icon_size}x${icon_size}/*
		done
	fi

	doman usr/share/man/man1/*

	newinitd "${FILESDIR}/DesktopVideoHelper.initd" blackmagic-DesktopVideoHelper
	systemd_dounit usr/lib/systemd/system/*

	if use headers; then
		insinto /usr/include/blackmagic
		# The .cpp files are needed as well
		doins "${WORKDIR}/Blackmagic DeckLink SDK ${SDK_VERSION}/Linux/include"/*.{h,cpp}
	fi

	if use autostart; then
		insinto /etc/xdg/autostart
		doins etc/xdg/autostart/*
	fi

	find "${ED}" -iname "*License*.*" -delete || die
	find "${ED}" \( \
		-iname "libc++*.so*" -o \
		-iname "libgcc*.so*" -o \
		-iname "libusb*.so*" \
		\) -delete || die "Failed to remove vendored libs"
	if use system-qt; then
		find "${ED}" \
			-iname "libqt*.so*" \
			-delete || die "Failed to remove vendored Qt"
	fi
}

pkg_postinst() {
	linux-mod-r1_pkg_postinst
	udev_reload

	einfo ""
	einfo "Please do *NOT* report any QA errors to Gentoo or Blackmagic!"
	einfo ""
	einfo "The kernel module is simply called blackmagic or blackmagic-io "
	einfo "depends on your BMD device. You may want to modprobe it now to see "
	einfo "if it works (it should print your devices to kernel log)."
	einfo ""
	einfo "Installed tools are DesktopVideoUpdateTool.  !!!! Notice rename. !!!!"
	einfo "maybe you need to add blackmagic-DesktopVideoHelper to autostart, to be able to list devices"
	einfo ""
	if use autostart; then
		einfo "Automated update check has been installed."
	else
		einfo "Automated update check has *not* been installed this time. (set USE flag"
		einfo "autostart if you want that)"
	fi
	einfo ""
	einfo "If your product is not being recognized, you may need to increase the vmalloc"
	einfo "limit in your kernel. You can do that by adding e.g. vmalloc=256M to your kernel"
	einfo "boot line. You can see current usage by running"
	einfo ""
	einfo " # grep VmallocUsed /proc/meminfo"
	einfo ""

	if use system-qt; then
		ewarn "This package depends on Qt5 libraries for the desktp app."
		ewarn "With the upcoming removal of Qt5 from ::gentoo, this will break."
		ewarn "Rebuild the package with USE=-system-qt to enable vendored libraries."
	fi
}

pkg_postrm() {
	udev_reload
}
