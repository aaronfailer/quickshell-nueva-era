import QtQuick
import "."

// Tambor de seis camaras dentro del cuarto de circulo. El eje es el propio
// handle/gota desplegado: con radio 130 y angulo de frente 15° entran en la
// ventana 180x180 dos camaras simetricas respecto de la diagonal y=x (la de
// frente y la siguiente), a igual distancia de sus bordes mas cercanos. Quedan
// fuera del disco solar (radio 150) y dentro de la mascara (radio 180).
// La rueda gira
// 360/N grados por notch (60°, como un revolver de seis balas).
//
// El estado del giro se llama `spin` a proposito: `rotation` es una propiedad
// de Item y usarla como estado hace que el contenedor se rote como transform
// ademas del calculo de posiciones. Aca el contenedor NUNCA se rota, asi que
// las camaras no necesitan contrarrotar: glifos y letras quedan derechos.
Item {
    id: root

    property var entries: []
    property bool expanded: false
    // El hub lo enciende con un pequeno retardo para que las camaras no
    // aparezcan flotando sobre el planeta todavia chico.
    property bool visibleNow: true
    property string activePanelId: ""

    // Eje = el handle/gota desplegado. TopHub lo liga a handleCenterX/Y.
    property real axisX: 28
    property real axisY: 28

    // Estado del giro. No se usa Item.rotation y su valor se deriva siempre
    // del indice activo, asi que puede crecer sin problema: cos/sin son
    // periodicos y la orientacion siempre es congruente con activeIndex.
    property real spin: 0
    property int activeIndex: 0

    readonly property int count: root.entries.length
    readonly property real stepAngle: root.count > 0 ? 360 / root.count : 90
    readonly property real orbit: 130
    readonly property real frontAngle: 15

    signal chamberClicked(int index)

    function mod(n, m) { return ((n % m) + m) % m }
    function valueOf(v) { return typeof v === "function" ? v() : v }

    function chamberAngle(i) {
        return root.frontAngle + i * root.stepAngle + root.spin
    }

    function chamberX(i) {
        return root.axisX + Math.cos(root.chamberAngle(i) * Math.PI / 180) * root.orbit
    }

    function chamberY(i) {
        return root.axisY + Math.sin(root.chamberAngle(i) * Math.PI / 180) * root.orbit
    }

    // Diferencia firmada respecto al angulo de frente, en (-180, 180].
    function signedDelta(i) {
        return root.mod(root.chamberAngle(i) - root.frontAngle + 180, 360) - 180
    }

    // Tope explicito: solo la camara de frente y la siguiente. El rango
    // (-step, step] incluye a ambas durante toda la animacion y descarta al
    // resto, incluso si por un instante quedaran dentro del area visible.
    function isVisible(i) {
        if (!root.expanded || root.count === 0) return false
        const d = root.signedDelta(i)
        return d > -root.stepAngle && d <= root.stepAngle
    }

    // Angulo objetivo de una camara. Se deriva del INDICE, nunca del valor
    // animado: si se restara del spin actual, una rueda rapida desincronizaria
    // activeIndex y spin y las camaras quedarian mal ubicadas.
    function targetSpin(i) { return -i * root.stepAngle }

    // Misma orientacion, pero elige el equivalente mas cercano al spin
    // actual para que la animacion siempre recorra 60°, nunca 300°.
    function nearestEquivalent(target) {
        return target + Math.round((root.spin - target) / 360) * 360
    }

    // Un paso de rueda = una recamara. El objetivo depende solo del indice,
    // asi que incluso con muchos pasos rapidos la camara activa termina en el
    // angulo de frente.
    function step(dir) {
        if (root.count === 0) return
        const next = root.mod(root.activeIndex + dir, root.count)
        root.activeIndex = next
        root.spin = root.nearestEquivalent(root.targetSpin(next))
    }

    opacity: root.expanded && root.visibleNow ? 1 : 0

    Behavior on opacity {
        NumberAnimation { duration: 260 }
    }

    Behavior on spin {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }

    // MouseArea sin botones: solo captura la rueda, no roba los clics de las
    // camaras. WheelHandler no exponia anchors en esta version de Qt.
    MouseArea {
        id: wheel
        anchors.fill: parent
        enabled: root.expanded
        acceptedButtons: Qt.NoButton
        onWheel: function(event) {
            const dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y
            if (Math.abs(dy) < 1) return
            root.step(dy > 0 ? 1 : -1)
            event.accepted = true
        }
    }

    Repeater {
        model: root.entries

        HubButton {
            id: chamber
            width: 30
            height: 30

            x: root.chamberX(index) - width / 2
            y: root.chamberY(index) - height / 2

            // Sin rotacion: el contenedor no gira como transform, asi que
            // cualquier rotacion aca si que haria girar el glifo y la letra.
            visible: root.isVisible(index)

            glyph: root.valueOf(modelData.glyph)
            label: root.valueOf(modelData.label)
            tipFont: root.valueOf(modelData.font)
            glyphColor: root.valueOf(modelData.color)
            current: index === root.activeIndex
            active: root.activePanelId === modelData.id
            alert: false

            onClicked: root.chamberClicked(index)
        }
    }
}
