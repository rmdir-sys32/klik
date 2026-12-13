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
            val packageName = root.packageName?.toString() ?: return false
            // Restrict tree clicks to camera apps and a shutter-specific node.
            if (!packageName.contains("camera", ignoreCase = true)) return false
            val nodes = ArrayDeque<AccessibilityNodeInfo>()
            nodes.add(root)
            while (nodes.isNotEmpty()) {
                val node = nodes.removeFirst()
                val description = node.contentDescription?.toString().orEmpty()
                val resourceId = node.viewIdResourceName.orEmpty()
                val isShutter = description.contains("take photo", ignoreCase = true) ||
                    description.contains("shutter", ignoreCase = true) ||
                    resourceId.substringAfterLast('/').equals("shutter_button", ignoreCase = true)
                if (isShutter && node.isClickable && node.isEnabled) {
                    Log.i("KlikEvents", "Shutter node: $packageName / $resourceId / $description")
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
