===================================================
Gentoo Wayland Virtual Display over UDP (``siolib``)
===================================================

This guide sets up a virtual Wayland display on **Gentoo Linux** using ``vkms``, negotiates a PipeWire stream with embedded cursor support via XDG Desktop Portal (``portal_launch``), captures screen updates on-demand with **GStreamer**, and transmits dirty horizontal pixel spans (2-pixel / 6-byte aligned, ``<= 1222`` bytes per UDP packet) to remote host ``kit`` (or a custom IP address/hostname) on port ``57001`` using ``siolib``.

.. contents:: Table of Contents
   :depth: 2
   :local:

1. Kernel Configuration (``CONFIG_DRM_VKMS``)
=============================================

Enable the Virtual KMS (``vkms``) driver so the Linux kernel exposes a virtual monitor connector to your Wayland compositor.

1. Open the kernel configuration menu:

   .. code-block:: bash

      cd /usr/src/linux && sudo make menuconfig

2. Navigate to:

   .. code-block:: text

      Device Drivers --->
        Graphics support --->
          <*> Direct Rendering Manager (XFree86 4.1.0 and higher DRI support) --->
            <M> Virtual KMS (EXPERIMENTAL)

   *(Tip: Press ``/``, search for ``DRM_VKMS``, and press ``1`` to jump directly to the option.)*

3. Save your ``.config``, build, and install the module:

   .. code-block:: bash

      sudo make modules_prepare
      sudo make M=drivers/gpu/drm/vkms
      sudo make M=drivers/gpu/drm/vkms modules_install
      sudo depmod -a

4. Load the module and verify ``card1-Virtual-1`` appears:

   .. code-block:: bash

      sudo modprobe vkms
      ls -l /sys/class/drm/

5. *(Optional)* Load ``vkms`` automatically at boot:

   * **OpenRC:**

     .. code-block:: bash

        echo "vkms" | sudo tee -a /etc/conf.d/modules

   * **systemd:**

     .. code-block:: bash

        echo "vkms" | sudo tee /etc/modules-load.d/vkms.conf

2. Portage USE Flags & Packages
===============================

Configure the required USE flags so PipeWire builds its GStreamer plugin (``pipewiresrc``) and XDG Desktop Portal supports screencasting.

1. Create ``/etc/portage/package.use/remote-screen``:

   .. code-block:: bash

      sudo mkdir -p /etc/portage/package.use
      cat << 'EOF' | sudo tee /etc/portage/package.use/remote-screen
      media-video/pipewire gstreamer
      sys-apps/xdg-desktop-portal screencast
      EOF

2. Emerge PipeWire, GStreamer, and the portal packages:

   .. code-block:: bash

      sudo emerge -av media-video/pipewire media-libs/gstreamer media-libs/gst-plugins-base sys-apps/xdg-desktop-portal

   .. note::
      Ensure your Wayland compositor's portal backend is also installed (for example, ``kde-plasma/xdg-desktop-portal-kde``, ``gnome-extra/xdg-desktop-portal-gnome``, or ``gui-libs/xdg-desktop-portal-wlr``).

3. Enable the Virtual Monitor in Wayland
========================================

1. If your compositor does not automatically detect the hotplugged ``Virtual-1`` output, force its connector state on:

   .. code-block:: bash

      echo on | sudo tee /sys/class/drm/card*-Virtual-1/status

   *(On Sway or Hyprland, enable it via ``swaymsg output Virtual-1 enable mode 1600x900@60Hz`` or ``hyprctl keyword monitor "Virtual-1, 1600x900@60, auto, 1"``.)*

2. Open your desktop's **Display Settings**, enable ``Virtual-1``, set its resolution to **1600x900**, and position it next to your primary screen.

4. Compile & Run
================

1. Build ``bin/remote_fb_sender`` and ``bin/portal_launch`` (using ``libelogind`` on OpenRC or ``libsystemd`` on systemd):

   .. code-block:: bash

      gcc -O3 -Wall src/remote_fb_sender.c src/siolib.c src/hdlc.c $(pkg-config --cflags --libs libusb-1.0) -o bin/remote_fb_sender
      gcc -O2 -Wall src/portal_launch.c $(pkg-config --cflags --libs libelogind) -o bin/portal_launch

2. Launch ``bin/portal_launch`` from the project root directory:

   * **Using default host (``kit``):**

     .. code-block:: bash

        ./bin/portal_launch

   * **Specifying a custom IP address or hostname:**

     .. code-block:: bash

        ./bin/portal_launch 192.168.1.50

3. When the Wayland screen-share dialog appears, select **Virtual-1**. ``portal_launch`` will open the PipeWire remote file descriptor with embedded pointer capture, spawn ``gst-launch-1.0`` piped into ``./bin/remote_fb_sender``, and stream screen updates to the target host on port ``57001``.
