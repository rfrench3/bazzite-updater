// SPDX-FileCopyrightText: 2026 Robert French <frenchrobertm@outlook.com>
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as KG
import org.kde.kirigamiaddons.formcard as FC
import io.github.rfrench3.bazzite_updater

FC.FormCard {
    id: root

    required property osImage image

    readonly property string url: image.url
    readonly property string name: image.name
    readonly property string ref: `${url}/${name}`
    readonly property list<string> features: image.features
    readonly property list<string> tags: image.tags
    readonly property var currentTag: image.currentTag

    property bool fetching: false
    property bool hasFetched: false
    property real maxListHeight: KG.Units.gridUnit * 16

    property string fetchTagsButtonText: i18n("Fetch all tags")

    // Entry one: the "fetch tags" button, all other entries are actual tags.
    // Start with the pre-defined tags, use skopeo to add list entries for each tag afterwards
    property list<var> tagsSorted: {
        let sort = [
            {
                "fetch": true,
                "tag": "",
                "list": []
            }
        ];
        for (let tag of tags) {
            sort.push({
                "tag": tag,
                "list": []
            });
        }
        return sort;
    }

    signal tagClicked(string tag)

    function fetchAllTags(): void {
        fetching = true;
        root.fetchTagsButtonText = i18n("Fetching tags");
        RebaseModel.getAllTags(ref, result => {
            fetching = false;
            hasFetched = true;
            if (result === 1) {
                console.log("skopeo error");
                root.fetchTagsButtonText = i18n("Failed to fetch tags.");
                return;
            }
            let allTags = JSON.parse(result);

            // [{tag: stable, list: [stable*, ...]}, {tag: testing, list: [testing*, ...]}]
            let newSorted = [];
            for (let tag of tags) {
                newSorted.push({
                    "tag": tag,
                    "list": filterSortTags(allTags, tag)
                });
            }

            newSorted.push({
                "tag": i18nc("all tags, used in 'List of {tag} tags' string.", "all"),
                "list": filterSortTags(allTags, "")
            });

            // pass an empty string as tag to only sort elements
            function filterSortTags(list: list<string>, tag: string): list<string> {
                let result = list.filter(x => x.startsWith(tag) && x !== tag);

                // non-dated tags should be listed first
                const dateRe = /\d{4}-?\d{2}-?\d{2}/;
                const undated = result.filter(x => !dateRe.test(x)).sort().reverse();
                const dated = result.filter(x => dateRe.test(x)).sort().reverse();

                if (tag !== "")
                    result = [tag].concat(undated, dated);
                else
                    result = undated.concat(dated);

                return result;
            }

            tagsSorted = newSorted;
        });
    }

    GPCollapsible {
        id: collapsible
        text: (root.features.length === 0) ? root.ref : root.features.join(", ")
        description: (root.features.length === 0) ? "" : root.ref

        Repeater {
            id: collapsibleRepeater
            model: root.tagsSorted

            delegate: Loader {
                id: delegateRoot

                /* { tag: string, list: list<string>, fetch?: true } */
                required property var modelData

                readonly property bool isFetch: modelData.fetch === true
                readonly property string groupTag: modelData.tag
                readonly property list<string> groupList: modelData.list

                Layout.fillWidth: true

                sourceComponent: {
                    if (isFetch)
                        return fetchTagsButton;
                    if (groupList.length === 0)
                        return groupTagButton;
                    return tagsCollapsible;
                }

                Component {
                    id: fetchTagsButton
                    FC.FormButtonDelegate {
                        text: root.fetchTagsButtonText
                        enabled: !root.hasFetched && !root.fetching && !AppState.isGamescopeSession
                        onClicked: root.fetchAllTags()
                        description: i18n("Tags marked with a date or version will not receive security or feature updates. You should only use them temporarily if you are waiting for a critical bug to be fixed in the latest version.")
                    }
                }

                Component {
                    id: groupTagButton
                    FC.FormButtonDelegate {
                        readonly property bool isCurrent: delegateRoot.groupTag === root.currentTag
                        text: isCurrent ? i18n("%1 (Current Tag)", delegateRoot.groupTag) : delegateRoot.groupTag
                        enabled: AppState.allowCommands && !isCurrent && !AppState.isGamescopeSession
                        onClicked: root.tagClicked(delegateRoot.groupTag)
                    }
                }

                Component {
                    id: tagsCollapsible
                    GPCollapsible {
                        id: formcollapsible
                        text: i18nc("List of tags classified as stable, testing, etc", "List of %1 tags", delegateRoot.groupTag)

                        button.leading: KG.Icon {
                            source: "application-menu"
                            implicitHeight: 24
                            implicitWidth: 24
                        }

                        property alias listView: tagsView
                        FormListView {
                            id: tagsView
                            maxListHeight: root.maxListHeight
                            model: delegateRoot.groupList

                            delegate: FC.FormButtonDelegate {
                                required property string modelData
                                readonly property bool isCurrent: modelData === root.currentTag

                                width: tagsView.width - tagsView.scrollbarWidth
                                text: isCurrent ? i18n("%1 (Current Tag)", modelData) : modelData
                                enabled: AppState.allowCommands && !isCurrent && !AppState.isGamescopeSession

                                // The ListView owns focus
                                focusPolicy: Qt.NoFocus

                                onClicked: root.tagClicked(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
