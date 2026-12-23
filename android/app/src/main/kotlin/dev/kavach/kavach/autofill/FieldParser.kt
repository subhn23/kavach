package dev.kavach.kavach.autofill

/** One view from the screen being filled, reduced to what matters. */
data class Field<T>(
    val id: T,
    val autofillHints: List<String> = emptyList(),
    val inputType: Int = 0,
    val htmlType: String? = null,
    val htmlName: String? = null,
    val resourceId: String? = null,
    val hint: String? = null,
    val isEditable: Boolean = true,
    val value: String? = null,
    val webDomain: String? = null,
)

data class LoginForm<T>(
    val username: T?,
    val password: T?,
    val usernameValue: String?,
    val passwordValue: String?,
    val webDomain: String?,
) {
    val isEmpty get() = username == null && password == null
}

/**
 * Finds the username and password fields on a screen. Pure Kotlin, so it is
 * unit-tested without a device.
 */
object FieldParser {
    private const val CLASS_MASK = 0x0f
    private const val CLASS_TEXT = 1
    private const val CLASS_NUMBER = 2
    private const val VARIATION_MASK = 0xff0
    private val textPasswordVariations = setOf(0x80, 0x90, 0xe0)
    private val emailVariations = setOf(0x20, 0xd0)
    private const val NUMBER_PASSWORD = 0x10

    private val passwordHints = setOf("password", "current-password", "new-password")
    private val usernameHints = setOf("username", "emailaddress", "email", "phone", "phonenumber")
    private val usernameWords = listOf("user", "email", "e-mail", "login", "account", "mail", "phone", "mobile", "identifier")
    private val ignoreWords = listOf("search", "otp", "one-time", "one time", "captcha", "card", "cvv", "coupon", "promo", "zip", "postal")

    private fun text(f: Field<*>) =
        listOfNotNull(f.htmlName, f.resourceId, f.hint).joinToString(" ").lowercase()

    fun isPassword(f: Field<*>): Boolean {
        if (!f.isEditable) return false
        if (f.autofillHints.any { it.lowercase() in passwordHints }) return true
        if (f.htmlType?.lowercase() == "password") return true
        val cls = f.inputType and CLASS_MASK
        val variation = f.inputType and VARIATION_MASK
        if (cls == CLASS_TEXT && variation in textPasswordVariations) return true
        if (cls == CLASS_NUMBER && variation == NUMBER_PASSWORD) return true
        return false
    }

    private fun isIgnored(f: Field<*>) = ignoreWords.any { text(f).contains(it) }

    fun isUsername(f: Field<*>): Boolean {
        if (!f.isEditable || isPassword(f) || isIgnored(f)) return false
        if (f.autofillHints.any { it.lowercase() in usernameHints }) return true
        if (f.htmlType?.lowercase() == "email") return true
        val cls = f.inputType and CLASS_MASK
        if (cls == CLASS_TEXT && (f.inputType and VARIATION_MASK) in emailVariations) return true
        return usernameWords.any { text(f).contains(it) }
    }

    private fun isPlainText(f: Field<*>): Boolean {
        if (!f.isEditable || isPassword(f) || isIgnored(f)) return false
        val type = f.htmlType?.lowercase()
        if (type != null) return type == "text" || type == "email" || type == "tel"
        val cls = f.inputType and CLASS_MASK
        return cls == CLASS_TEXT || cls == 0
    }

    /** [fields] in screen (traversal) order. */
    fun <T> parse(fields: List<Field<T>>): LoginForm<T> {
        val webDomain = fields.firstNotNullOfOrNull { it.webDomain?.takeIf(String::isNotBlank) }
        val pwIndex = fields.indexOfFirst(::isPassword)
        val password = fields.getOrNull(pwIndex)
        val username = if (pwIndex >= 0) {
            // The closest likely username field above the password field,
            // otherwise the closest plain text field above it.
            val before = fields.subList(0, pwIndex)
            before.lastOrNull(::isUsername) ?: before.lastOrNull(::isPlainText)
        } else {
            // Username-only step (e.g. "Next" before the password page).
            fields.firstOrNull(::isUsername)
        }
        return LoginForm(
            username = username?.id,
            password = password?.id,
            usernameValue = username?.value,
            passwordValue = password?.value,
            webDomain = webDomain,
        )
    }
}
