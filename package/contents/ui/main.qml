/*
    SPDX-FileCopyrightText: 2025 Modified for Todo App
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: main
    Plasmoid.icon: "view-pim-tasks"

    property string currentDate: new Date().toDateString()

    ListModel {
        id: todoModel

        Component.onCompleted: {
            loadTodos()
            checkDailyReset()
        }

        function loadTodos() {
            clear()
            let data = Plasmoid.configuration.todos
            if (data) {
                let todos = JSON.parse(data)
                for (let i = 0; i < todos.length; i++) {
                    append(todos[i])
                }
            }
        }

        function saveTodos() {
            let todos = []
            for (let i = 0; i < count; i++) {
                todos.push(get(i))
            }
            Plasmoid.configuration.todos = JSON.stringify(todos)
        }

        function checkDailyReset() {
            let lastDate = Plasmoid.configuration.lastDate
            let today = new Date().toDateString()

            if (lastDate !== today) {
                // New day - restore repeat tasks
                for (let i = 0; i < count; i++) {
                    let task = get(i)
                    if (task.repeat && task.completed) {
                        setProperty(i, "completed", false)
                    }
                }
                Plasmoid.configuration.lastDate = today
                saveTodos()
            }
        }

        onCountChanged: saveTodos()
        onDataChanged: saveTodos()
    }

    Timer {
        interval: 60000 // Check every minute
        running: true
        repeat: true
        onTriggered: todoModel.checkDailyReset()
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.preferredHeight: Kirigami.Units.gridUnit * 25
        spacing: 0

        // Input area
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.TextField {
                id: inputField
                Layout.fillWidth: true
                placeholderText: i18n("Add Task...")

                onAccepted: {
                    if (text.trim()) {
                        todoModel.append({
                            taskText: text,
                            repeat: false,
                            completed: false,
                            created_at: Date.now()
                        })
                        text = ""
                        inputField.focus = true
                    }
                }

                Keys.onEscapePressed: text = ""
            }

            PlasmaComponents.Button {
                text: i18n("Add")

                onClicked: {
                    if (inputField.text.trim()) {
                        todoModel.append({
                            taskText: inputField.text,
                            repeat: false,
                            completed: false
                        })
                        inputField.text = ""
                        inputField.focus = true
                    }
                }
            }
        }

        // Task list
        PlasmaComponents.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: todoListView
                model: todoModel
                spacing: 0

                // Filter to show only non-completed tasks
                delegate: PlasmaComponents.ItemDelegate {
                    width: ListView.view.width
                    height: model.completed ? 0 : implicitHeight
                    visible: !model.completed

                    contentItem: RowLayout {
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents.CheckBox {
                            checked: false
                            onClicked: {
                                if (model.repeat) {
                                    // Mark as completed but keep in list
                                    todoModel.setProperty(model.index, "completed", true)
                                } else {
                                    // Remove immediately
                                    todoModel.remove(model.index)
                                }
                            }
                        }

                        PlasmaComponents.Label {
                            Layout.fillWidth: true
                            text: model.taskText
                            elide: Text.ElideRight
                        }

                        PlasmaComponents.ToolButton {
                            icon.name: model.repeat ? "view-refresh" : "appointment-new"
                            display: PlasmaComponents.ToolButton.IconOnly
                            opacity: model.repeat ? 1.0 : 0.5

                            PlasmaComponents.ToolTip {
                                text: model.repeat ? i18n("Repeats daily") : i18n("Make repeat daily")
                            }

                            onClicked: {
                                todoModel.setProperty(model.index, "repeat", !model.repeat)
                            }
                        }
                    }
                }

                PlasmaExtras.PlaceholderMessage {
                    anchors.centerIn: parent
                    width: parent.width - (Kirigami.Units.largeSpacing * 4)
                    visible: {
                        let activeCount = 0
                        for (let i = 0; i < todoListView.count; i++) {
                            if (!todoModel.get(i).completed) activeCount++
                        }
                        return activeCount === 0
                    }
                    iconName: "checkmark"
                    text: i18n("Nothing to show")
                }
            }
        }
    }
}
