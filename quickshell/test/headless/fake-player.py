#!/usr/bin/python3 -I
# A media player for the test compositor's private D-Bus: just enough MPRIS for the
# island to see a playing track. Runs until killed.
# fake-player.py [URL TITLE]    a browser tab instead: an address, no artist, no skipping
import sys

from gi.repository import Gio, GLib

XML = """
<node>
  <interface name="org.mpris.MediaPlayer2">
    <property name="Identity" type="s" access="read"/>
    <property name="CanQuit" type="b" access="read"/>
    <property name="CanRaise" type="b" access="read"/>
    <property name="HasTrackList" type="b" access="read"/>
    <property name="DesktopEntry" type="s" access="read"/>
    <property name="SupportedUriSchemes" type="as" access="read"/>
    <property name="SupportedMimeTypes" type="as" access="read"/>
    <method name="Raise"/>
    <method name="Quit"/>
  </interface>
  <interface name="org.mpris.MediaPlayer2.Player">
    <property name="PlaybackStatus" type="s" access="read"/>
    <property name="Metadata" type="a{sv}" access="read"/>
    <property name="Position" type="x" access="read"/>
    <property name="Rate" type="d" access="read"/>
    <property name="Volume" type="d" access="readwrite"/>
    <property name="MinimumRate" type="d" access="read"/>
    <property name="MaximumRate" type="d" access="read"/>
    <property name="LoopStatus" type="s" access="readwrite"/>
    <property name="Shuffle" type="b" access="readwrite"/>
    <property name="CanGoNext" type="b" access="read"/>
    <property name="CanGoPrevious" type="b" access="read"/>
    <property name="CanPlay" type="b" access="read"/>
    <property name="CanPause" type="b" access="read"/>
    <property name="CanSeek" type="b" access="read"/>
    <property name="CanControl" type="b" access="read"/>
    <method name="Play"/>
    <method name="Pause"/>
    <method name="PlayPause"/>
    <method name="Stop"/>
    <method name="Next"/>
    <method name="Previous"/>
    <method name="Seek"><arg name="Offset" type="x" direction="in"/></method>
    <method name="SetPosition">
      <arg name="TrackId" type="o" direction="in"/>
      <arg name="Position" type="x" direction="in"/>
    </method>
    <signal name="Seeked"><arg name="Position" type="x"/></signal>
  </interface>
</node>
"""

PROPS = {
    "Identity": GLib.Variant("s", "Test Player"),
    "CanQuit": GLib.Variant("b", False),
    "CanRaise": GLib.Variant("b", False),
    "HasTrackList": GLib.Variant("b", False),
    "DesktopEntry": GLib.Variant("s", ""),
    "SupportedUriSchemes": GLib.Variant("as", []),
    "SupportedMimeTypes": GLib.Variant("as", []),
    "PlaybackStatus": GLib.Variant("s", "Playing"),
    "Metadata": GLib.Variant("a{sv}", {
        "mpris:trackid": GLib.Variant("o", "/org/mpris/MediaPlayer2/track/1"),
        "mpris:length": GLib.Variant("x", 240_000_000),
        "xesam:title": GLib.Variant("s", "Test Track"),
        "xesam:artist": GLib.Variant("as", ["Test Artist"]),
    }),
    "Position": GLib.Variant("x", 60_000_000),
    "Rate": GLib.Variant("d", 1.0),
    "Volume": GLib.Variant("d", 1.0),
    "MinimumRate": GLib.Variant("d", 1.0),
    "MaximumRate": GLib.Variant("d", 1.0),
    "LoopStatus": GLib.Variant("s", "None"),
    "Shuffle": GLib.Variant("b", False),
    **{name: GLib.Variant("b", True) for name in
       ["CanGoNext", "CanGoPrevious", "CanPlay", "CanPause", "CanSeek", "CanControl"]},
}

if len(sys.argv) > 2:
    PROPS["Metadata"] = GLib.Variant("a{sv}", {
        "mpris:trackid": GLib.Variant("o", "/org/mpris/MediaPlayer2/firefox"),
        "mpris:length": GLib.Variant("x", 1_500_000_000),
        "xesam:title": GLib.Variant("s", sys.argv[2]),
        "xesam:artist": GLib.Variant("as", [""]),
        "xesam:url": GLib.Variant("s", sys.argv[1]),
    })
    PROPS["CanGoNext"] = PROPS["CanGoPrevious"] = GLib.Variant("b", False)


def call(conn, sender, path, iface, method, params, invocation):
    invocation.return_value(None)


def get(conn, sender, path, iface, name):
    return PROPS[name]


def set_(conn, sender, path, iface, name, value):
    return True


def acquired(conn, name):
    for iface in Gio.DBusNodeInfo.new_for_xml(XML).interfaces:
        conn.register_object("/org/mpris/MediaPlayer2", iface, call, get, set_)


Gio.bus_own_name(Gio.BusType.SESSION, "org.mpris.MediaPlayer2.islandtest",
                 Gio.BusNameOwnerFlags.NONE, acquired, None, None)
GLib.MainLoop().run()
