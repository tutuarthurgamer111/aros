import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

KCM.SimpleKCM {
    id: root
    property string versao: ""

    P5Support.DataSource {
        id: run
        engine: "executable"
        onNewData: (source, data) => {
            if (source === "cat /etc/aros-version")
                root.versao = data["stdout"].trim()
            disconnectSource(source)
        }
        Component.onCompleted: connectSource("cat /etc/aros-version")
    }

    Kirigami.FormLayout {
        QQC2.Label {
            Kirigami.FormData.label: "Versão:"
            text: root.versao !== "" ? "ArOS build " + root.versao : "ArOS"
        }
        QQC2.Button {
            Kirigami.FormData.label: "Atualizações:"
            text: "Procurar atualização agora"
            icon.name: "system-software-update"
            onClicked: run.connectSource("aros-update")
        }
        QQC2.Button {
            Kirigami.FormData.label: "Automática:"
            text: "Ligar ou desligar..."
            icon.name: "view-refresh"
            onClicked: run.connectSource("aros-atualizacao-auto")
        }
        QQC2.Button {
            Kirigami.FormData.label: "Animações:"
            text: "Ligar ou desligar..."
            icon.name: "preferences-desktop-effects"
            onClicked: run.connectSource("aros-animacoes")
        }
    }
}
