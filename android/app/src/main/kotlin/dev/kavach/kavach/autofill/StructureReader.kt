package dev.kavach.kavach.autofill

import android.app.assist.AssistStructure
import android.os.Build
import android.view.View
import android.view.autofill.AutofillId
import androidx.annotation.RequiresApi

/** Flattens an [AssistStructure] into [Field]s in traversal order. */
@RequiresApi(Build.VERSION_CODES.O)
object StructureReader {
    fun fields(structure: AssistStructure): List<Field<AutofillId>> {
        val out = mutableListOf<Field<AutofillId>>()
        for (i in 0 until structure.windowNodeCount) {
            walk(structure.getWindowNodeAt(i).rootViewNode, null, out)
        }
        return out
    }

    fun parse(structure: AssistStructure): LoginForm<AutofillId> = FieldParser.parse(fields(structure))

    private fun walk(node: AssistStructure.ViewNode, domain: String?, out: MutableList<Field<AutofillId>>) {
        val d = node.webDomain?.takeIf { it.isNotBlank() } ?: domain
        val id = node.autofillId
        if (id != null && node.autofillType == View.AUTOFILL_TYPE_TEXT && node.visibility == View.VISIBLE) {
            val html = node.htmlInfo
            fun attr(name: String) = html?.attributes?.firstOrNull { it.first.equals(name, true) }?.second
            out += Field(
                id = id,
                autofillHints = node.autofillHints?.toList() ?: emptyList(),
                inputType = node.inputType,
                htmlType = if (html?.tag.equals("input", true)) attr("type") ?: "text" else null,
                htmlName = listOfNotNull(attr("name"), attr("id"), attr("autocomplete")).joinToString(" ").ifBlank { null },
                resourceId = node.idEntry,
                hint = node.hint ?: node.contentDescription?.toString(),
                isEditable = node.isEnabled,
                value = node.autofillValue?.takeIf { it.isText }?.textValue?.toString(),
                webDomain = d,
            )
        }
        for (i in 0 until node.childCount) walk(node.getChildAt(i), d, out)
    }
}
