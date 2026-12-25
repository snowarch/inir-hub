import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// A line in the active family's letters.
StyledText {
    property bool quiet: false
    color: quiet ? FamilyStyle.textSecondary : FamilyStyle.text
    font.family: FamilyStyle.fontMain
    font.pixelSize: quiet ? FamilyStyle.typeMeta : FamilyStyle.typeLabel
}
