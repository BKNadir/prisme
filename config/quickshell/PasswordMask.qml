pragma Singleton
import QtQuick
import Quickshell

// Shapes shown instead of password dots: one different shape per character,
// cycling through rounded Material icons (heart, stars, rounded square, rhombus,
// triangle, circle, diamond).
Singleton {
    id: root

    readonly property var shapes: ["󰋑", "󰓎", "󰫢", "󱓻", "󰜋", "󰔶", "󰝥", "󰮊"]

    function mask(text: string): string {
        if (!text) return "";
        let out = "";
        for (let i = 0; i < text.length; i++)
            out += shapes[i % shapes.length];
        return out;
    }
}
