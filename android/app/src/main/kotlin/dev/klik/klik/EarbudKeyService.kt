package dev.klik.klik

import android.accessibilityservice.AccessibilityService
import android.util.Log
import android.view.KeyEvent
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class EarbudKeyService : AccessibilityService() {
    companion object {
        private var active: EarbudKeyService? = null

        fun pressShutter(): Boolean {
            val service = active ?: return false
            val root = service.rootInActiveWindow ?: return false
            if (root.packageName?.toString() != "com.google.android.GoogleCamera") return false
            val nodes = ArrayDeque<AccessibilityNodeInfo>()
            nodes.add(root)
            while (nodes.isNotEmpty()) {
                val node = nodes.removeFirst()
                if (node.contentDescription?.toString() == "Take photo") {
                    return node.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                }
                for (index in 0 until node.childCount) {
                    node.getChild(index)?.let(nodes::add)
                }
            }
            return false
        }
    }

    override fun onServiceConnected() {
        active = this
    }

    override fun onDestroy() {
        if (active === this) active = null
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit
    override fun onInterrupt() = Unit

    override fun onKeyEvent(event: KeyEvent): Boolean {
        if (event.action == KeyEvent.ACTION_DOWN) {
            Log.i("KlikEvents", "Accessibility key: ${KeyEvent.keyCodeToString(event.keyCode)}")
        }
        return false // Diagnostic only: leave normal media controls working.
    }
}
