import QtQuick
import QtQuick.Shapes

// Outward (concave) rounded corner added beside an island attached to the screen edge.
Item {
    id: root
    property string corner: "top-right"   // top-right | top-left | bottom-right | bottom-left
    property real size: 16
    property color color: "transparent"
    width: size
    height: size
    readonly property string path: {
        const r = size;
        const q = r * 0.55228475;
        const rq = r - q;
        const n = v => v.toFixed(2);
        switch (corner) {
        case "top-left":
            return "M " + n(r) + " 0 L 0 0 C " + n(q) + " 0 " + n(r) + " " + n(rq) + " " + n(r) + " " + n(r) + " Z";
        case "bottom-right":
            return "M 0 " + n(r) + " L " + n(r) + " " + n(r) + " C " + n(rq) + " " + n(r) + " 0 " + n(q) + " 0 0 Z";
        case "bottom-left":
            return "M " + n(r) + " " + n(r) + " L 0 " + n(r) + " C " + n(q) + " " + n(r) + " " + n(r) + " " + n(q) + " " + n(r) + " 0 Z";
        default:
            return "M 0 0 L " + n(r) + " 0 C " + n(rq) + " 0 0 " + n(rq) + " 0 " + n(r) + " Z";
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            strokeWidth: 0
            PathSvg { path: root.path }
        }
    }
}
