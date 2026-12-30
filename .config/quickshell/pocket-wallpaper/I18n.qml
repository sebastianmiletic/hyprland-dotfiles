pragma Singleton
import QtQuick

QtObject {
    function tr(text, arg0) {
        return String(text).replace("{0}", arg0 === undefined ? "" : String(arg0))
    }
}
