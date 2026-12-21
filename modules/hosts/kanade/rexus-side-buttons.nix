# Rexus Arka II: its HID descriptor declares 3 buttons (Usage Maximum 3) but
# reports 5 button bits, so the kernel drops both side buttons. Read the raw
# reports and re-emit them as BTN_SIDE/BTN_EXTRA on a virtual device.
# Non-motion reports are logged: journalctl -u rexus-side-buttons
{ pkgs, ... }:

let
  rexus-side-buttons = pkgs.writers.writePython3Bin "rexus-side-buttons" {
    libraries = [ pkgs.python3Packages.evdev ];
  } ''
    import glob
    import os
    import select
    import time
    from evdev import UInput, ecodes as e

    # cable (fb01) and 2.4G receiver (fa02)
    IDS = ("0000248A:0000FB01", "0000248A:0000FA02")
    # Usage Page Generic Desktop, Usage Mouse, Collection, Report ID 1
    MOUSE_DESC = bytes.fromhex("05010902a1018501")
    BITS = ((0x08, e.BTN_SIDE), (0x10, e.BTN_EXTRA))
    # consumer report (id 2): AC Back / AC Forward
    CONSUMER = {0x224: e.BTN_SIDE, 0x225: e.BTN_EXTRA}

    ui = UInput(
        {
            e.EV_KEY: [e.BTN_LEFT, e.BTN_SIDE, e.BTN_EXTRA],
            e.EV_REL: [e.REL_X, e.REL_Y],
        },
        name="Rexus Arka side buttons",
    )

    # fd -> {dev, mouse: is mouse interface, btn: last button byte, held}
    nodes = {}


    def scan():
        open_devs = [n["dev"] for n in nodes.values()]
        for path in glob.glob("/sys/class/hidraw/hidraw*"):
            dev = "/dev/" + os.path.basename(path)
            if dev in open_devs:
                continue
            try:
                with open(path + "/device/uevent") as f:
                    uevent = f.read()
                if not any(i in uevent for i in IDS):
                    continue
                with open(path + "/device/report_descriptor", "rb") as f:
                    mouse = f.read().startswith(MOUSE_DESC)
                fd = os.open(dev, os.O_RDONLY)
                nodes[fd] = {"dev": dev, "mouse": mouse, "btn": 0,
                             "held": None}
                print("opened", dev, "mouse" if mouse else "other",
                      flush=True)
            except OSError:
                pass


    def emit(code, value):
        ui.write(e.EV_KEY, code, value)
        ui.syn()


    def handle(n, r):
        if not n["mouse"] or len(r) < 2:
            print(n["dev"], r.hex(" "), flush=True)
            return
        if r[0] == 1:
            changed = r[1] ^ n["btn"]
            n["btn"] = r[1]
            if r[1]:
                print(n["dev"], r.hex(" "), flush=True)
            for bit, code in BITS:
                if changed & bit:
                    emit(code, 1 if r[1] & bit else 0)
        elif r[0] == 2 and len(r) >= 3:
            print(n["dev"], r.hex(" "), flush=True)
            usage = r[1] | r[2] << 8
            if n["held"] is not None:
                emit(n["held"], 0)
                n["held"] = None
            if usage in CONSUMER:
                n["held"] = CONSUMER[usage]
                emit(n["held"], 1)
        else:
            print(n["dev"], r.hex(" "), flush=True)


    last_scan = 0.0
    while True:
        # pick up replugs and cable/wireless switches
        if time.monotonic() - last_scan > 2:
            scan()
            last_scan = time.monotonic()
        ready, _, _ = select.select(list(nodes), [], [], 2)
        for fd in ready:
            try:
                r = os.read(fd, 64)
            except OSError:
                r = b""
            if not r:
                print("closed", nodes[fd]["dev"], flush=True)
                os.close(fd)
                del nodes[fd]
                continue
            handle(nodes[fd], r)
  '';
in
{
  boot.kernelModules = [ "uinput" ];

  systemd.services.rexus-side-buttons = {
    description = "Rexus Arka II side buttons";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${rexus-side-buttons}/bin/rexus-side-buttons";
      Restart = "always";
      RestartSec = 1;
    };
  };
}
