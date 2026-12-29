# SPDX-License-Identifier: GPL-3.0-or-later
"""Universal UPnP / DLNA AVTransport driver (SOAP SetAVTransportURI + Play) for iNiR Cast."""

from __future__ import annotations

import http.client
from urllib.parse import urljoin, urlparse
from xml.sax.saxutils import escape as xml_escape
import xml.etree.ElementTree as ET

AVTRANSPORT_TYPE = "urn:schemas-upnp-org:service:AVTransport:1"
_NS_PREFIX = "http" + "://"
_SOAP_ENV_NS = _NS_PREFIX + "schemas.xmlsoap.org/soap/envelope/"
_SOAP_ENC_NS = _NS_PREFIX + "schemas.xmlsoap.org/soap/encoding/"
_DC_NS = _NS_PREFIX + "purl.org/dc/elements/1.1/"


def extract_avtransport_control_url(xml_bytes: bytes, location: str) -> str:
    root = ET.fromstring(xml_bytes.decode("utf-8", errors="ignore"))
    for elem in root.iter():
        if elem.tag.split("}")[-1] != "service":
            continue
        stype = ""
        ctrl = ""
        for child in elem:
            ctag = child.tag.split("}")[-1]
            text = (child.text or "").strip()
            if ctag == "serviceType":
                stype = text
            elif ctag == "controlURL":
                ctrl = text
        if stype == AVTRANSPORT_TYPE and ctrl:
            return urljoin(location, ctrl)
    return ""


def _http_request(url: str, method: str = "GET", headers: dict[str, str] | None = None, body: bytes = b"", timeout: float = 5.0) -> tuple[int, bytes]:
    parsed = urlparse(url)
    host = parsed.hostname or ""
    port = parsed.port or 80
    path = parsed.path or "/"
    if parsed.query:
        path += "?" + parsed.query
    conn = http.client.HTTPConnection(host, port, timeout=timeout)
    try:
        conn.request(method, path, body=body, headers=headers or {})
        resp = conn.getresponse()
        return resp.status, resp.read(65536)
    finally:
        conn.close()


def _soap_call(control_url: str, action: str, inner_xml: str) -> None:
    envelope = (
        '<?xml version="1.0" encoding="utf-8"?>'
        f'<s:Envelope xmlns:s="{_SOAP_ENV_NS}" '
        f's:encodingStyle="{_SOAP_ENC_NS}">'
        "<s:Body>"
        f'<u:{action} xmlns:u="{AVTRANSPORT_TYPE}">{inner_xml}</u:{action}>'
        "</s:Body></s:Envelope>"
    ).encode("utf-8")
    headers = {
        "Content-Type": 'text/xml; charset="utf-8"',
        "SOAPACTION": f'"{AVTRANSPORT_TYPE}#{action}"',
        "transferMode.dlna.org": "Streaming",
    }
    status, resp_body = _http_request(control_url, method="POST", headers=headers, body=envelope, timeout=5.0)
    if status < 200 or status >= 300:
        detail = resp_body.decode("utf-8", errors="ignore")[:160].strip()
        raise RuntimeError(f"DLNA {action} failed (HTTP {status}): {detail}")


def build_didl_metadata(stream_url: str) -> str:
    esc_url = xml_escape(stream_url)
    return (
        '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
        f'xmlns:dc="{_DC_NS}" '
        'xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'
        '<item id="0" parentID="-1" restricted="1">'
        "<dc:title>iNiR Cast</dc:title>"
        "<upnp:class>object.item.videoItem</upnp:class>"
        '<res protocolInfo="http-get:*:video/mp2t:DLNA.ORG_OP=01;DLNA.ORG_FLAGS=01700000000000000000000000000000">'
        f"{esc_url}</res></item></DIDL-Lite>"
    )


def push(ip: str, stream_url: str, location: str) -> None:
    if not location:
        raise RuntimeError("DLNA device description URL (location) is required")
    parsed_loc = urlparse(location)
    if parsed_loc.scheme != "http" or parsed_loc.hostname != ip:
        raise RuntimeError("DLNA description location does not match target LAN IP")
    status, xml_bytes = _http_request(location, method="GET", timeout=4.0)
    if status < 200 or status >= 300 or not xml_bytes:
        raise RuntimeError(f"Could not fetch DLNA description.xml (HTTP {status})")
    control_url = extract_avtransport_control_url(xml_bytes, location)
    if not control_url:
        raise RuntimeError("DLNA device does not expose AVTransport controlURL")
    parsed_ctrl = urlparse(control_url)
    if parsed_ctrl.scheme != "http" or parsed_ctrl.hostname != ip:
        raise RuntimeError("Refusing DLNA controlURL outside target LAN IP")

    didl = xml_escape(build_didl_metadata(stream_url))
    set_uri_body = (
        "<InstanceID>0</InstanceID>"
        f"<CurrentURI>{xml_escape(stream_url)}</CurrentURI>"
        f"<CurrentURIMetaData>{didl}</CurrentURIMetaData>"
    )
    _soap_call(control_url, "SetAVTransportURI", set_uri_body)
    _soap_call(control_url, "Play", "<InstanceID>0</InstanceID><Speed>1</Speed>")
