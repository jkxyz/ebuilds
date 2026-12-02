# WSL OpenGL for Steam Flatpak

This prototype builds Mesa’s D3D12 OpenGL driver for x86-64 applications on the Freedesktop 26.08 runtime. Portage installs it under `/var/lib/flatpak/extension/org.freedesktop.Platform.GL.wsl/x86_64/26.08/`. The paired `GL32.wsl` extension delegates 32-bit EGL and GLX to the runtime’s `GL32.default` driver. The host supplies the 64-bit Windows graphics libraries and drivers at launch.

Enable `sys-apps/flatpak wsl` in `/etc/portage/package.use`. Accept `~amd64` for `media-libs/flatpak-wsl-graphics` in `/etc/portage/package.accept_keywords` if you use stable keywords. With both packages available in the overlay, install the extension and its Flatpak dependency:

```sh
emerge --ask media-libs/flatpak-wsl-graphics::jkxyz-ebuilds
```

Fully exit Steam before the first launch. Give Steam the per-user GPU permission and start it normally:

```sh
flatpak override --user --nodevice=all --device=dri com.valvesoftware.Steam
flatpak run com.valvesoftware.Steam
```

The patched Flatpak detects WSL and adds `wsl` to `flatpak --gl-drivers`. With GPU permission, it loads the extension and mounts the WSL driver directory and three loader libraries read-only. The Mesa libraries have a search path for `/usr/lib/wsl/lib`, including when Steam creates a game container.

For LOTRO, set `PROTON_USE_WINED3D=1 %command%` under **Properties → General → Launch Options** to select OpenGL for Direct3D. The extension covers OpenGL. Vulkan uses the drivers already supplied by the runtime.

To repeat a software-rendering comparison for a single launch, fully exit Steam and run `flatpak run --nodevice=all --nodevice=dri com.valvesoftware.Steam`. The WSL OpenGL driver applies again on the next ordinary launch.
