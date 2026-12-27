#!/usr/bin/python3
"""Join a Wi-Fi network: wifi-connect.py <device object path> <name> [hidden]

The passphrase is read from $WIFI_PASSPHRASE. iwctl only takes one as an
argument, where every user can see it in `ps`; this answers iwd's question for
it over D-Bus instead. "hidden": one that doesn't show its name; no passphrase
means it's open. On a failure the reason is printed and the exit code is 1.
"""
import os
import sys

import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

IWD = "net.connman.iwd"
AGENT = "/quickshell/wifi"
XML = """<node><interface name="net.connman.iwd.Agent">
  <method name="Release"/>
  <method name="RequestPassphrase">
    <arg type="o" direction="in"/><arg type="s" direction="out"/>
  </method>
  <method name="Cancel"><arg type="s" direction="in"/></method>
</interface></node>"""
WORDS = {
    "Failed": "couldn't connect, wrong password?",
    "InvalidFormat": "that can't be the password (8 to 63 characters)",
    "Aborted": "cancelled",
    "Busy": "busy, try again",
    "InProgress": "already connecting",
    "NotFound": "network not found",
    "AlreadyProvisioned": "already saved, it connects by itself in range",
    "ServiceSetOverlap": "two networks have this name",
    "InvalidArguments": "that name is too long",
    "NotSupported": "this kind of network isn't supported",
}


def main():
    device, name = sys.argv[1:3]
    hidden = sys.argv[3:] == ["hidden"]
    passphrase = os.environ.pop("WIFI_PASSPHRASE", "")
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    loop = GLib.MainLoop()
    result = ["timed out"]
    missing = []                        # iwd asked for a passphrase we don't have

    def call(path, interface, method, args=None, timeout=5000):
        return bus.call_sync(IWD, path, f"{IWD}.{interface}", method, args, None,
                             Gio.DBusCallFlags.NONE, timeout, None).unpack()

    def network():
        for path, _signal in call(device, "Station", "GetOrderedNetworks")[0]:
            get = lambda p: bus.call_sync(  # noqa: E731
                IWD, path, "org.freedesktop.DBus.Properties", "Get",
                GLib.Variant("(ss)", (f"{IWD}.Network", p)), None,
                Gio.DBusCallFlags.NONE, 5000, None).unpack()[0]
            if get("Name") == name and (hidden or get("Type") != "open"):
                return path
        return None

    def asked(_bus, _sender, _path, _interface, method, _args, answer):
        if method != "RequestPassphrase":
            answer.return_value(None)
        elif passphrase:
            answer.return_value(GLib.Variant("(s)", (passphrase,)))
        else:
            missing.append(True)
            answer.return_dbus_error(f"{IWD}.Agent.Error.Canceled", "no passphrase")

    def join(path):
        bus.call(IWD, path, f"{IWD}.Network", "Connect", None, None,
                 Gio.DBusCallFlags.NONE, 30000, None, done)

    def done(source, res):
        try:
            source.call_finish(res)
            result[0] = ""
        except GLib.Error as e:
            result[0] = "it needs a password" if missing else reason(e)
            # it does show its name, or iwd knows it: join it like any other
            if (Gio.DBusError.get_remote_error(e) or "") in (f"{IWD}.NotHidden", f"{IWD}.AlreadyProvisioned"):
                path = network()
                if path:
                    join(path)
                    return
        loop.quit()

    target = None if hidden else network()
    if target is None and not hidden:
        return WORDS["NotFound"]
    info = Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0]
    bus.register_object(AGENT, info, asked, None, None)
    call("/net/connman/iwd", "AgentManager", "RegisterAgent", GLib.Variant("(o)", (AGENT,)))
    try:
        if hidden:
            bus.call(IWD, device, f"{IWD}.Station", "ConnectHiddenNetwork",
                     GLib.Variant("(s)", (name,)), None, Gio.DBusCallFlags.NONE, 30000, None, done)
        else:
            join(target)
        GLib.timeout_add(31000, loop.quit)
        loop.run()
    finally:
        try:
            call("/net/connman/iwd", "AgentManager", "UnregisterAgent", GLib.Variant("(o)", (AGENT,)))
        except GLib.Error:
            pass
    return result[0]


def reason(e):
    remote = Gio.DBusError.get_remote_error(e) or ""
    if remote.startswith(IWD):
        short = remote.rsplit(".", 1)[-1]
        return WORDS.get(short, short)
    if e.matches(Gio.io_error_quark(), Gio.IOErrorEnum.TIMED_OUT):
        return "timed out"
    return "iwd didn't answer"


if __name__ == "__main__":
    try:
        problem = main()
    except GLib.Error as e:
        problem = reason(e)
    if problem:
        print(problem)
        sys.exit(1)
