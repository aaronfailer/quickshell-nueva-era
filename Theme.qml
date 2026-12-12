pragma Singleton
import QtQuick

QtObject {
    property bool isDark: true

    property var darkOverrides: ({})
    property var lightOverrides: ({})
    property var overrides: ({})

    // --- Paleta espacial / astronauta -------------------------------------
    // Negros azulados, grises y blancos. Los acentos son tenues y se usan como
    // si fueran brillo de estrellas: azul de casco, amarillo de sol lejano y
    // verde de horizonte. Ningun otro archivo define colores de UI.
    property color background: isDark ? (overrides.background || "#05070b") : (overrides.background || "#f5f7fb")
    property color backgroundAlt: isDark ? (overrides.backgroundAlt || "#0a0e15") : (overrides.backgroundAlt || "#e8edf5")
    property color surface: isDark ? (overrides.surface || "#111720") : (overrides.surface || "#dde5f0")
    property color surfaceHover: isDark ? (overrides.surfaceHover || "#1b2430") : (overrides.surfaceHover || "#c9d5e5")
    property color surfaceHighlight: isDark ? (overrides.surfaceHighlight || "#26313f") : (overrides.surfaceHighlight || "#b9c8dc")

    // Contornos neutros: el acento sigue vivo en texto e iconos, pero las
    // lineas y bordes son blancos (negros en modo claro).
    property color border: isDark ? (overrides.border || Qt.rgba(1, 1, 1, 0.14))
                                  : (overrides.border || Qt.rgba(0, 0, 0, 0.14))
    property color borderFocus: isDark ? (overrides.borderFocus || Qt.rgba(1, 1, 1, 0.9))
                                       : (overrides.borderFocus || Qt.rgba(0, 0, 0, 0.9))

    property color textPrimary: isDark ? (overrides.textPrimary || "#eef3fb") : (overrides.textPrimary || "#111826")
    property color textSecondary: isDark ? (overrides.textSecondary || "#b9c4d4") : (overrides.textSecondary || "#35425a")
    property color textMuted: isDark ? (overrides.textMuted || "#8794a7") : (overrides.textMuted || "#5b6a80")
    property color textDim: isDark ? (overrides.textDim || "#5d6a7b") : (overrides.textDim || "#7c8ba0")
    property color textInactive: isDark ? (overrides.textInactive || "#465364") : (overrides.textInactive || "#96a3b5")
    property color textTertiary: isDark ? (overrides.textTertiary || "#d7e2f2") : (overrides.textTertiary || "#22304a")
    property color textDisabled: isDark ? (overrides.textDisabled || "#3b4656") : (overrides.textDisabled || "#b3bfcd")

    property color accent: isDark ? (overrides.accent || "#8ab4ff") : (overrides.accent || "#3f74d0")
    // Acentos estelares: se mantiene la semantica, dentro de la misma gama.
    property color accentGreen: isDark ? (overrides.accentGreen || "#9ce6b4") : (overrides.accentGreen || "#2f9c68")
    property color accentYellow: isDark ? (overrides.accentYellow || "#ffe08a") : (overrides.accentYellow || "#b98a1f")
    property color accentOrange: isDark ? (overrides.accentOrange || "#ffc98a") : (overrides.accentOrange || "#c98a4b")
    property color accentRed: isDark ? (overrides.accentRed || "#ff9b9b") : (overrides.accentRed || "#c65f5f")
    property color accentRedBright: isDark ? (overrides.accentRedBright || "#ffc0c0") : (overrides.accentRedBright || "#e08484")
    property color accentBlue: isDark ? (overrides.accentBlue || "#8ab4ff") : (overrides.accentBlue || "#3f74d0")
    property color accentBlueBright: isDark ? (overrides.accentBlueBright || "#b8d4ff") : (overrides.accentBlueBright || "#6a9bea")

    // Color propio del boton de maximizar/restaurar de la pildora de controles.
    // El resto de los botones reutiliza tokens existentes (rojo, azul, naranja).
    property color controlPurple: Qt.rgba(0.70, 0.45, 1.0, 0.96)

    property color iconWidget: isDark ? (overrides.iconWidget || "#cfd8e6") : (overrides.iconWidget || "#3c4a61")
    property color iconWidgetOpen: isDark ? (overrides.iconWidgetOpen || "#b8d4ff") : (overrides.iconWidgetOpen || "#2f6ccc")

    property string fontFamily: "Pixelify Sans"
    property int fontSize8: 8
    property int fontSize9: 9
    property int fontSize10: 10
    property int fontSize11: 11
    property int fontSize12: 12
    property int fontSize13: 13
    property int fontSize14: 14
    property int fontSize16: 16
    property int fontSize48: 48

    property int fontWeightNormal: Font.Normal
    property int fontWeightMedium: Font.Medium
    property int fontWeightDemiBold: Font.DemiBold
    property int fontWeightBold: Font.Bold

    property int radius3: 3
    property int radius4: 4
    property int radius6: 6
    property int radius8: 8
    property int radius10: 10
    property int radius16: 16

    property real opacityHigh: 0.9
    property real opacityDim: 0.7
    property real opacityMedium: 0.6
    property real opacityDisabled: 0.4
    property real opacityFaint: 0.15
    property real opacitySubtle: 0.35

    // --- Superficies "glass" -------------------------------------------
    // Vidrio casi negro con un leve tinte azul, como visor de casco. Los
    // contornos son blancos con los mismos alfas de siempre.
    property color glassFill: Qt.rgba(0.027, 0.035, 0.055, 0.94)
    property color glassFillSoft: Qt.rgba(0.020, 0.028, 0.045, 0.88)
    property int glassBorderWidth: 2
    property int glassHairlineWidth: 1
    property color glassBorder: Qt.rgba(1, 1, 1, 0.55)
    property color glassBorderActive: Qt.rgba(1, 1, 1, 0.9)
    property color glassBorderSoft: Qt.rgba(1, 1, 1, 0.42)
    property color glassRipple: Qt.rgba(1, 1, 1, 0.85)
    property color glassInnerLine: Qt.rgba(1, 1, 1, 0.07)

    // Meteoritos de la orbita del Sol: relleno oscuro sutil para que el glifo
    // y la etiqueta se lean sobre el wallpaper, con el acento en el estado activo.
    property color meteorFill: Qt.rgba(0.020, 0.028, 0.045, 0.88)
    property color meteorFillHover: Qt.rgba(1, 1, 1, 0.12)
    property color meteorFillActive: Qt.rgba(accent.r, accent.g, accent.b, 0.30)

    // --- Sol y Luna de las esquinas --------------------------------------
    // Todos los colores del dibujo de PlanetBody y PlanetGlow viven aca. Se
    // usan alfas suaves para que el esferismo no compita con el wallpaper.
    property color sunCore: "#fff3b0"
    property color sunMid: "#ffd45e"
    property color sunEdge: "#f2a12f"
    property color sunGranule: Qt.rgba(1, 0.86, 0.45, 0.28)
    property color sunSpot: Qt.rgba(0.78, 0.36, 0.10, 0.30)
    property color sunLimb: Qt.rgba(0.92, 0.52, 0.12, 0.20)
    property color sunCorona: Qt.rgba(1, 1, 1, 0.55)
    property color sunGlow: Qt.rgba(1, 0.72, 0.28, 0.42)

    property color moonLight: "#d2d8de"
    property color moonBase: "#9aa3ab"
    property color moonMaria: "#5f6872"
    property color moonCrater: "#737c86"
    property color moonCraterRim: "#e0e6ec"
    property color moonShadeClear: Qt.rgba(0.02, 0.03, 0.05, 0.0)
    property color moonShade: Qt.rgba(0.02, 0.03, 0.05, 0.62)
    property color moonAtmosphere: Qt.rgba(1, 1, 1, 0.30)
    property color moonGlow: Qt.rgba(1, 1, 1, 0.38)

    // --- Agujero negro del menu principal --------------------------------
    // Horizonte negro puro, anillo de fotones casi blanco y disco de acrecion
    // con degradado termico hacia afuera. El halo se apaga antes del borde
    // del area de 420 px del menu.
    property color menuHorizon: Qt.rgba(0, 0, 0, 1)
    property color menuDiskInner: Qt.rgba(1.0, 0.80, 0.46, 1)
    property color menuDiskOuter: Qt.rgba(0.62, 0.24, 0.06, 1)
    property color menuPhoton: Qt.rgba(1.0, 0.94, 0.80, 0.92)
    property color menuHalo: Qt.rgba(1.0, 0.60, 0.20, 0.20)

    // --- Transiciones del live wallpaper ---------------------------------
    // Colores opacos: el shader recibe QColor premultiplicado, asi que aqui se
    // fija el tono y la intensidad se controla dentro del efecto. Ningun otro
    // archivo define colores para la quema, el eclipse o la singularidad.
    property color fxBurn: Qt.rgba(1.0, 0.58, 0.16, 1)
    property color fxChar: Qt.rgba(0.06, 0.03, 0.02, 1)
    property color fxEclipse: Qt.rgba(0.32, 0.58, 0.90, 1)
    property color fxFrost: Qt.rgba(0.82, 0.95, 1.0, 1)
    property color fxVoid: Qt.rgba(0.28, 0.10, 0.52, 1)
    property color fxRim: Qt.rgba(0.86, 0.72, 1.0, 1)

    // --- HUD de nave (reloj y buscador del menu) -------------------------
    // Pantalla verde fósforo sobre negro de instrumento, con scanlines
    // casi invisibles. El blanco sigue viniendo de los tokens de vidrio.
    property color hudBackground: Qt.rgba(0.008, 0.018, 0.014, 0.94)
    property color hudGreen: Qt.rgba(0.48, 1.0, 0.62, 0.94)
    property color hudGreenDim: Qt.rgba(0.30, 0.70, 0.42, 0.60)
    property color hudScanline: Qt.rgba(0.48, 1.0, 0.62, 0.045)

    // --- Panel de nave: aluminio plateado y bus luminoso -----------------
    // El chasis es aluminio cepillado en escala de grises, como el metal de
    // un avion. El canal y las juntas son grafito; los trazos y LEDs conservan
    // su codigo de colores, pero desaturados para integrarse al plateado.
    // Misma paleta para reloj y dock; el verde fosforo sigue en la pantalla.
    property color bezelBody: Qt.rgba(0.52, 0.54, 0.57, 1)
    property color bezelEdge: Qt.rgba(0.16, 0.18, 0.21, 0.95)
    property color bezelHighlight: Qt.rgba(0.92, 0.94, 0.96, 0.92)
    property color bezelGasket: Qt.rgba(0.04, 0.05, 0.06, 0.96)
    property color bezelShadow: Qt.rgba(0, 0, 0, 0.62)

    property color panelSteelHi: Qt.rgba(0.78, 0.80, 0.83, 1)
    property color panelSteelLo: Qt.rgba(0.30, 0.33, 0.37, 1)
    property color panelSlot: Qt.rgba(0.03, 0.04, 0.05, 0.96)
    property color panelTrace: Qt.rgba(0.45, 0.78, 0.92, 0.96)
    property color panelTraceDim: Qt.rgba(0.35, 0.50, 0.60, 0.85)
    property color panelAmber: Qt.rgba(0.95, 0.72, 0.35, 0.96)
    property color panelAlert: Qt.rgba(0.90, 0.42, 0.42, 0.88)

    // --- Proyeccion holografica del panel del reloj ----------------------
    // Pantalla verde fosforo translucida sobre el fondo, con rejilla, haces,
    // scanlines y codigo de colores para estados (ambar/rojo/cian). Todo lo
    // que dibuja el panel sale de aca; ningun archivo define colores nuevos.
    property color holoBackground: Qt.rgba(0.01, 0.06, 0.04, 0.72)
    property color holoFill: Qt.rgba(0.02, 0.10, 0.06, 0.62)
    property color holoFillHover: Qt.rgba(0.06, 0.22, 0.13, 0.82)
    property color holoGreen: Qt.rgba(0.48, 1.0, 0.62, 0.96)
    property color holoDim: Qt.rgba(0.30, 0.70, 0.42, 0.62)
    property color holoLine: Qt.rgba(0.48, 1.0, 0.62, 0.34)
    property color holoGrid: Qt.rgba(0.48, 1.0, 0.62, 0.09)
    property color holoScan: Qt.rgba(0.48, 1.0, 0.62, 0.05)
    property color holoBeam: Qt.rgba(0.48, 1.0, 0.62, 0.12)
    property color holoAmber: Qt.rgba(1.0, 0.74, 0.30, 0.96)
    property color holoRed: Qt.rgba(1.0, 0.36, 0.38, 0.94)
    property color holoCyan: Qt.rgba(0.42, 0.88, 1.0, 0.94)

    // --- Fuentes del proyecto -------------------------------------------
    property string fontDisplay: "Pixelify Sans"
    property string fontData: "Silkscreen"
    property string fontIcons: "Noto Sans"
    // Monoespaciada solo para el HUD y el buscador; el resto no se toca.
    property string fontHud: "JetBrainsMono Nerd Font Mono"

    // Geometria compartida del riel superior. TopClock y TopWidgetRail derivan
    // de aca el ancho de la barra, el hueco del reloj y el tamano de los
    // botones, asi los angulos de union se mueven con la barra y no los tapan.
    readonly property int topBarWidth: 640
    readonly property int topRailHeight: 40
    readonly property int topInstrumentHeight: 7
    readonly property int topClockWidth: 150
    readonly property int topWidgetSize: 30
    readonly property int topWidgetSpacing: 36
    // Foco circular que cuelga debajo de cada botón del riel. Queda fuera de la
    // banda metálica y sirve de origen visual para la proyección del widget.
    readonly property int topWidgetFocusSize: 14
    readonly property int topWidgetFocusGap: 2
    // Separación entre el centro del foco y el borde superior del panel abierto.
    readonly property int topWidgetPanelGap: 30
    readonly property int topClockGap: 60
    // Alcance horizontal de los filetes que unen el riel con el reloj. Mas
    // corto que el hueco disponible: asi el codo es cerrado y se ve curvo.
    readonly property int topGussetReach: 24
    // Altura donde el filete sale del reloj: en la union alta, antes de que
    // el arco del marco se abra hacia afuera. Asi la pata puede subir casi
    // vertical y doblar arriba.
    readonly property int topGussetAnchorY: 56
    // Bajada del conjunto superior: botones, reloj, domo/agujero y paneles
    // derivados comparten la misma altura de anclaje.
    readonly property int topWidgetDrop: 4
    readonly property int topClockScreenY: 20
    // Cuanto sube la linea recta de la pantalla por encima del centro del arco.
    // El arco, el marco y el fondo no cambian: solo crece la franja superior.
    readonly property int topClockScreenRise: 8
    readonly property int topClockBottom: 76

    // Mezcla dos tokens: se usa para los biseles y el relieve de los botones
    // macizos sin escribir colores nuevos fuera de Theme.qml.
    function mix(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t)
    }

    // Color del widget del riel: unico mapeo para boton, foco y panel.
    function widgetColor(id) {
        switch (id) {
        case "bluetooth": return holoCyan
        case "volume": return accentGreen
        case "stream": return panelAmber
        case "keyboard": return controlPurple
        case "update": return accentBlue
        case "workspace": return accentBlueBright
        default: return holoGreen
        }
    }

    // Derivaciones del acento para el chassis del holograma, sin colores nuevos.
    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function widgetBackground(c) {
        return Qt.rgba(c.r * 0.03, c.g * 0.07, c.b * 0.07, 0.72)
    }
    function widgetFill(c) {
        return Qt.rgba(c.r * 0.05, c.g * 0.11, c.b * 0.11, 0.62)
    }
    function widgetFillHover(c) {
        return Qt.rgba(c.r * 0.12, c.g * 0.26, c.b * 0.26, 0.82)
    }

    function setOverride(key, value) {
        var target = isDark ? darkOverrides : lightOverrides
        var o = {}
        for (var k in target) o[k] = target[k]
        o[key] = value
        if (isDark) darkOverrides = o; else lightOverrides = o
        overrides = isDark ? darkOverrides : lightOverrides
    }

    function removeOverride(key) {
        var target = isDark ? darkOverrides : lightOverrides
        var o = {}
        for (var k in target) o[k] = target[k]
        delete o[key]
        if (isDark) darkOverrides = o; else lightOverrides = o
        overrides = isDark ? darkOverrides : lightOverrides
    }

    function loadOverrides(dark, light) {
        darkOverrides = dark || {}
        lightOverrides = light || {}
        overrides = isDark ? darkOverrides : lightOverrides
    }

    function toggle() {
        isDark = !isDark
        overrides = isDark ? darkOverrides : lightOverrides
    }
}
