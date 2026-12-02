# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
inherit flag-o-matic meson python-any-r1

DESCRIPTION="WSL D3D12 OpenGL driver for the 64-bit Freedesktop Flatpak runtime"
HOMEPAGE="https://mesa3d.org/ https://github.com/microsoft/wslg"
SRC_URI="https://archive.mesa3d.org/mesa-${PV}.tar.xz"
S="${WORKDIR}/mesa-${PV}"

LICENSE="MIT SGI-B-2.0"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="sys-apps/flatpak[wsl]"
DEPEND="
	app-arch/zstd
	dev-libs/expat
	dev-libs/wayland
	>=dev-libs/wayland-protocols-1.41
	>=dev-util/directx-headers-1.619.1
	media-libs/libglvnd[X]
	virtual/libudev
	virtual/zlib
	>=x11-libs/libdrm-2.4.133
	x11-base/xorg-proto
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libXxf86vm
	>=x11-libs/libxcb-1.17
	x11-libs/libxshmfence
	x11-libs/xcb-util-keysyms
"
BDEPEND="
	${PYTHON_DEPS}
	$(python_gen_any_dep '
		dev-python/mako[${PYTHON_USEDEP}]
		dev-python/packaging[${PYTHON_USEDEP}]
		dev-python/pyyaml[${PYTHON_USEDEP}]
	')
	app-alternatives/yacc
	dev-util/wayland-scanner
	sys-devel/flex
	virtual/pkgconfig
"

# Mesa discovers drivers at these paths *inside* the Flatpak runtime.
GL_PREFIX=/usr/lib/x86_64-linux-gnu/GL/wsl
GL_BRANCH=26.08
GL_EXTENSION=/var/lib/flatpak/extension/org.freedesktop.Platform.GL.wsl/x86_64/${GL_BRANCH}
GL32_EXTENSION=/var/lib/flatpak/extension/org.freedesktop.Platform.GL32.wsl/x86_64/${GL_BRANCH}

python_check_deps() {
	python_has_version -b "dev-python/mako[${PYTHON_USEDEP}]" &&
		python_has_version -b "dev-python/packaging[${PYTHON_USEDEP}]" &&
		python_has_version -b "dev-python/pyyaml[${PYTHON_USEDEP}]"
}

src_configure() {
	filter-lto
	# Steam rebuilds its loader cache when starting a game container. Mesa
	# must still be able to dlopen the host DXCore and D3D12 libraries.
	append-ldflags -Wl,-rpath,/usr/lib/wsl/lib
	local emesonargs=(
		--prefix="${GL_PREFIX}" --libdir=lib
		-Dplatforms=x11,wayland -Dgallium-drivers=d3d12,softpipe
		-Dvulkan-drivers= -Dllvm=disabled -Dglvnd=enabled
		-Degl=enabled -Dglx=dri -Dgbm=enabled
		-Dgallium-va=disabled -Dgallium-d3d12-video=disabled
		-Dlibunwind=disabled -Dlmsensors=disabled -Dvalgrind=disabled
		-Dzstd=enabled -Ddisplay-info=disabled -Dspirv-tools=disabled
	)
	meson_src_configure
}

src_install() {
	meson_install --destdir "${T}/mesa"
	local mesa="${T}/mesa${GL_PREFIX}"
	local gl="${ED}${GL_EXTENSION}"
	dodir "${GL_EXTENSION}"/{lib,glvnd/egl_vendor.d}
	cp -a "${mesa}/lib/"{dri,gbm,lib*.so.*,libgallium-"${PV}".so} "${gl}/lib/" || die
	insinto "${GL_EXTENSION}/glvnd/egl_vendor.d"
	doins "${mesa}/share/glvnd/egl_vendor.d/50_mesa.json"
	# WSL supplies 64-bit D3D12 libraries. Steam also checks for a matching
	# i386 provider: delegate its EGL and GLX entry points to GL32.default.
	insinto "${GL32_EXTENSION}/glvnd/egl_vendor.d"
	doins "${mesa}/share/glvnd/egl_vendor.d/50_mesa.json"
	local lib
	for lib in libEGL_mesa.so.0 libGLX_mesa.so.0; do
		dosym "../../default/lib/${lib}" "${GL32_EXTENSION}/lib/${lib}"
	done
}
