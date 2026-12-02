package io.github.ccch1mneyyy.dsh_app.phone.background

import android.os.Bundle
import io.github.ccch1mneyyy.dsh_app.phone.ActionResult
import io.github.ccch1mneyyy.dsh_app.phone.Availability
import io.github.ccch1mneyyy.dsh_app.phone.CollectResult
import io.github.ccch1mneyyy.dsh_app.phone.PhoneAction
import io.github.ccch1mneyyy.dsh_app.phone.PhoneAppIdentity
import io.github.ccch1mneyyy.dsh_app.phone.PhoneDriver
import io.github.ccch1mneyyy.dsh_app.phone.PhoneScreen
import io.github.ccch1mneyyy.dsh_app.phone.ScreenSnapshot
import io.github.ccch1mneyyy.dsh_app.phone.TargetInfo

/** Maps a point on the returned screenshot into display-0 pixels. */
internal fun rootImagePoint(
    imageX: Int,
    imageY: Int,
    imageW: Int,
    imageH: Int,
    screenW: Int,
    screenH: Int,
): Pair<Int, Int>? {
    if (imageW <= 0 || imageH <= 0 || screenW <= 0 || screenH <= 0) return null
    if (imageX !in 0 until imageW || imageY !in 0 until imageH) return null
    return imageX * screenW / imageW to imageY * screenH / imageH
}

/**
 * Main-screen phone control for a root build. Observation and input both go through the
 * already-connected root process. It does not attach the accessibility service.
 */
internal class RootMainDriver(private val execute: (Bundle) -> Bundle?) : PhoneDriver {
    override val screen = PhoneScreen.MAIN

    private var counter = 0
    private var lastId: String? = null
    private var lastElements: List<Element> = emptyList()
    private var lastPkg: String? = null
    private var lastLabel: String? = null
    private var screenW = 0
    private var screenH = 0
    private var imageW = 0
    private var imageH = 0

    override fun availability(): Availability {
        val probe = execute(Bundle().apply { putString(Proto.OP, Proto.OP_PROBE) })
        return if (probe?.getBoolean(Proto.OK) == true) Availability(true)
        else Availability(false, "Root 主屏通道没有连上。请先在手机操控里授权 Root，再重新读取屏幕。")
    }

    override fun observe(detail: Boolean, image: Boolean): ScreenSnapshot {
        val response = execute(Bundle().apply {
            putString(Proto.OP, Proto.OP_MAIN_OBSERVE)
            putBoolean(Proto.DETAIL, detail)
            putBoolean("image", image)
        }) ?: return unavailableSnapshot()
        if (response.getBoolean(Proto.OK) != true) {
            return ScreenSnapshot(
                id = "s${++counter}",
                text = "屏幕读取失败：" + (response.getString(Proto.ERROR) ?: "root"),
                appLabel = null,
                packageName = null,
                poorTree = true,
            )
        }
        return publish(response)
    }

    override fun perform(action: PhoneAction): ActionResult {
        if (action.screenId != lastId) {
            return ActionResult(false, "屏幕编号 ${action.screenId} 已过期，请先看新屏幕再操作。", observe(detail = false, image = false))
        }
        return when (action) {
            is PhoneAction.Tap -> tapElement(action.elementId, action.long)
            is PhoneAction.Scroll -> scroll(action)
            is PhoneAction.Key -> key(action.key)
            is PhoneAction.TapXY -> tapXY(action)
            is PhoneAction.Type -> type(action)
        }
    }

    override fun open(target: PhoneAppIdentity): ActionResult {
        val response = execute(Bundle().apply {
            putString(Proto.OP, Proto.OP_MAIN_LAUNCH)
            putString(Proto.PKG, target.packageName)
        })
        val ok = response?.getBoolean(Proto.OK) == true
        return ActionResult(ok, if (ok) "已在主屏打开 ${target.packageName}。" else "Root 没有打开 ${target.packageName}。")
    }

    override fun foregroundPackage(): String? = lastPkg

    override fun target(screenId: String, elementId: Int): TargetInfo? {
        if (screenId != lastId) return null
        val element = lastElements.firstOrNull { it.id == elementId } ?: return null
        return TargetInfo(
            screenId = screenId,
            elementId = elementId,
            role = element.role,
            label = element.label,
            packageName = lastPkg,
            appLabel = lastLabel,
            isPassword = element.isPassword,
            isSecretField = element.isSecretField,
            isEditable = element.isEditable,
            viewId = element.viewId,
            inputLabel = element.inputLabel,
        )
    }

    override fun collect(screenId: String, listElementId: Int, maxPages: Int, until: String?): CollectResult {
        if (screenId != lastId) return CollectResult(emptyList(), 0, "屏幕已过期", null, rejection = io.github.ccch1mneyyy.dsh_app.phone.CollectRejection.INVALID_TARGET)
        val items = lastElements.map { it.label }.filter { it.isNotEmpty() }
        return CollectResult(items, 1, "end", observe(detail = false, image = false))
    }

    private fun tapElement(elementId: Int, long: Boolean): ActionResult {
        val element = lastElements.firstOrNull { it.id == elementId }
            ?: return ActionResult(false, "元素 $elementId 不在这一屏。请重新读取屏幕。")
        if (element.isPassword || element.isSecretField) {
            return ActionResult(false, "这是密码或验证码输入，Root 不代填。请 handoff 交给用户。")
        }
        val bounds = element.bounds ?: return ActionResult(false, "这个元素没有坐标，Root 没有点击。")
        val x = (bounds.left + bounds.right) / 2
        val y = (bounds.top + bounds.bottom) / 2
        val result = mainInput(Bundle().apply {
            putString(Proto.MAIN_ACTION, "tapXY")
            putInt(Proto.X, x)
            putInt(Proto.Y, y)
            if (long) putBoolean(Proto.LONG, true)
        })
        return ActionResult(result.ok, result.message, if (result.ok) observe(detail = false, image = false) else null)
    }

    private fun type(action: PhoneAction.Type): ActionResult {
        val element = lastElements.firstOrNull { it.id == action.elementId }
            ?: return ActionResult(false, "元素 ${action.elementId} 不在这一屏。请重新读取屏幕。")
        if (element.isPassword || element.isSecretField) {
            return ActionResult(false, "这是密码或验证码输入，Root 不代填。请 handoff 交给用户。")
        }
        val bounds = element.bounds ?: return ActionResult(false, "这个输入框没有坐标，Root 没有输入。")
        val response = execute(Bundle().apply {
            putString(Proto.OP, Proto.OP_MAIN_TEXT)
            putString(Proto.TEXT, action.text)
            putInt(Proto.X, (bounds.left + bounds.right) / 2)
            putInt(Proto.Y, (bounds.top + bounds.bottom) / 2)
        })
        val ok = response?.getBoolean(Proto.OK) == true
        return ActionResult(ok, if (ok) "已用 Root 写入文本。" else "Root 没有写入这段文本。", if (ok) observe(detail = false, image = false) else null)
    }

    private fun scroll(action: PhoneAction.Scroll): ActionResult {
        val element = action.elementId?.let { id -> lastElements.firstOrNull { it.id == id } }
        val bounds = element?.bounds
        val cx = if (bounds != null) (bounds.left + bounds.right) / 2 else screenW / 2
        val cy = if (bounds != null) (bounds.top + bounds.bottom) / 2 else screenH / 2
        val dx = (if (bounds != null) bounds.right - bounds.left else screenW) / 3
        val dy = (if (bounds != null) bounds.bottom - bounds.top else screenH) / 3
        val (ex, ey) = when (action.direction) {
            PhoneAction.Direction.UP -> cx to (cy - dy)
            PhoneAction.Direction.DOWN -> cx to (cy + dy)
            PhoneAction.Direction.LEFT -> (cx - dx) to cy
            PhoneAction.Direction.RIGHT -> (cx + dx) to cy
        }
        val response = execute(Bundle().apply {
            putString(Proto.OP, Proto.OP_MAIN_INPUT)
            putString(Proto.MAIN_ACTION, "swipe")
            putInt(Proto.SX, cx)
            putInt(Proto.SY, cy)
            putInt(Proto.EX, ex)
            putInt(Proto.EY, ey)
        })
        val ok = response?.getBoolean(Proto.OK) == true
        return ActionResult(ok, if (ok) "已用 Root 滑动主屏。" else "Root 没有接受这次滑动。", if (ok) observe(detail = false, image = false) else null)
    }

    private fun key(key: PhoneAction.GlobalKey): ActionResult {
        val result = mainInput(Bundle().apply {
            putString(Proto.MAIN_ACTION, "key")
            putString(Proto.KEY, key.name.lowercase())
        })
        return ActionResult(result.ok, result.message, if (result.ok) observe(detail = false, image = false) else null)
    }

    private fun tapXY(action: PhoneAction.TapXY): ActionResult {
        val start = rootImagePoint(action.x, action.y, imageW, imageH, screenW, screenH)
            ?: return ActionResult(false, "坐标 (${action.x}, ${action.y}) 不在这张截图里。")
        val end = if (action.gesture == PhoneAction.CoordinateGesture.SWIPE) {
            rootImagePoint(action.x2 ?: -1, action.y2 ?: -1, imageW, imageH, screenW, screenH)
                ?: return ActionResult(false, "滑动终点不在截图内。")
        } else null
        val request = Bundle().apply { putString(Proto.OP, Proto.OP_MAIN_INPUT) }
        when (action.gesture) {
            PhoneAction.CoordinateGesture.SWIPE -> {
                request.putString(Proto.MAIN_ACTION, "swipe")
                request.putInt(Proto.SX, start.first)
                request.putInt(Proto.SY, start.second)
                request.putInt(Proto.EX, end!!.first)
                request.putInt(Proto.EY, end.second)
            }
            else -> {
                request.putString(Proto.MAIN_ACTION, "tapXY")
                request.putInt(Proto.X, start.first)
                request.putInt(Proto.Y, start.second)
                if (action.gesture == PhoneAction.CoordinateGesture.LONG) request.putBoolean(Proto.LONG, true)
            }
        }
        val response = execute(request)
        val ok = response?.getBoolean(Proto.OK) == true
        return ActionResult(ok, if (ok) "已用 Root 点在主屏上。" else "Root 没有接受这次输入。")
    }

    private fun mainInput(body: Bundle): ActionResult {
        body.putString(Proto.OP, Proto.OP_MAIN_INPUT)
        val response = execute(body)
        val ok = response?.getBoolean(Proto.OK) == true
        return ActionResult(ok, if (ok) "已在主屏执行" else "Root 输入通道没有执行这次操作。")
    }

    private fun publish(response: Bundle): ScreenSnapshot {
        val id = "s${++counter}"
        val elements = elementsOf(response)
        lastId = id
        lastElements = elements
        lastPkg = response.getString(Proto.PKG)
        lastLabel = response.getString(Proto.APP_LABEL)
        screenW = response.getInt(Proto.SCREEN_W)
        screenH = response.getInt(Proto.SCREEN_H)
        imageW = response.getInt(Proto.IMAGE_W)
        imageH = response.getInt(Proto.IMAGE_H)
        val text = BackgroundTree.render(
            id, lastLabel, response.getBoolean(Proto.PORTRAIT, true), null, elements,
            background = false, poorTree = response.getBoolean(Proto.POOR),
            overflow = response.getInt(Proto.ELEMENT_OVERFLOW, 0),
            detailed = response.containsKey(Proto.A_BOUNDS),
            treeComplete = if (response.containsKey(Proto.TREE_COMPLETE)) response.getBoolean(Proto.TREE_COMPLETE) else null,
        )
        return ScreenSnapshot(
            id = id,
            text = text,
            appLabel = lastLabel,
            packageName = lastPkg,
            secure = response.getBoolean(Proto.SECURE),
            poorTree = response.getBoolean(Proto.POOR),
            image = response.getByteArray("imageBytes"),
            imageMime = response.getString("imageMime"),
            readPackages = setOfNotNull(lastPkg),
        )
    }

    private fun elementsOf(response: Bundle): List<Element> {
        val n = response.getInt(Proto.COUNT, 0)
        val role = response.getStringArray(Proto.A_ROLE) ?: return emptyList()
        val label = response.getStringArray(Proto.A_LABEL) ?: return emptyList()
        val viewIds = response.getStringArray(Proto.A_VIEW_ID)
        val inputLabels = response.getStringArray(Proto.A_INPUT_LABEL)
        val states = response.getStringArray(Proto.A_STATES) ?: arrayOfNulls(n)
        val flags = response.getIntArray(Proto.A_FLAGS) ?: IntArray(n)
        val region = response.getIntArray(Proto.A_REGION) ?: IntArray(n)
        val indent = response.getIntArray(Proto.A_INDENT) ?: IntArray(n)
        val bounds = response.getIntArray(Proto.A_BOUNDS)?.takeIf { it.size == n * 4 }
        return List(n) { i ->
            val f = flags.getOrElse(i) { 0 }
            Element(
                id = i + 1,
                role = role[i].orEmpty(),
                label = label[i].orEmpty(),
                region = when (region.getOrElse(i) { 1 }) {
                    0 -> Region.TOP
                    2 -> Region.BOTTOM
                    else -> Region.MIDDLE
                },
                indent = indent.getOrElse(i) { 0 },
                states = states[i]?.split('\u0001')?.filter { it.isNotEmpty() } ?: emptyList(),
                sensitive = f and Proto.FLAG_SENSITIVE != 0,
                isPassword = f and Proto.FLAG_PASSWORD != 0,
                isSecretField = f and Proto.FLAG_SECRET != 0,
                isEditable = f and Proto.FLAG_EDITABLE != 0,
                viewId = viewIds?.getOrNull(i),
                bounds = bounds?.let { ElementBounds(it[i * 4], it[i * 4 + 1], it[i * 4 + 2], it[i * 4 + 3]) },
                inputLabel = inputLabels?.getOrNull(i),
            )
        }
    }

    private fun unavailableSnapshot() = ScreenSnapshot(
        id = "s${++counter}",
        text = "Root 主屏通道没有连上。",
        appLabel = null,
        packageName = null,
        poorTree = true,
    )
}
