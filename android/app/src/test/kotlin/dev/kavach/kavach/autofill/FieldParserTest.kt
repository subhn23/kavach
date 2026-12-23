package dev.kavach.kavach.autofill

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class FieldParserTest {
    private val textPassword = 0x81 // TYPE_CLASS_TEXT | TYPE_TEXT_VARIATION_PASSWORD
    private val webPassword = 0xe1
    private val numberPassword = 0x12
    private val email = 0x21
    private val plain = 0x01

    @Test fun `native login with autofill hints`() {
        val f = FieldParser.parse(listOf(
            Field("u", autofillHints = listOf("username")),
            Field("p", autofillHints = listOf("password")),
        ))
        assertEquals("u", f.username)
        assertEquals("p", f.password)
    }

    @Test fun `input types without hints`() {
        val f = FieldParser.parse(listOf(
            Field("title", inputType = plain, resourceId = "search_box"),
            Field("e", inputType = email),
            Field("p", inputType = textPassword),
        ))
        assertEquals("e", f.username)
        assertEquals("p", f.password)
    }

    @Test fun `web form in a browser keeps the domain`() {
        val f = FieldParser.parse(listOf(
            Field("q", htmlType = "search", htmlName = "q", webDomain = "github.com"),
            Field("u", htmlType = "text", htmlName = "login", webDomain = "github.com"),
            Field("p", htmlType = "password", htmlName = "password", webDomain = "github.com"),
        ))
        assertEquals("u", f.username)
        assertEquals("p", f.password)
        assertEquals("github.com", f.webDomain)
    }

    @Test fun `falls back to the nearest text field before the password`() {
        val f = FieldParser.parse(listOf(
            Field("a", inputType = plain, hint = "Name"),
            Field("b", inputType = plain, hint = "Your ID"),
            Field("p", inputType = webPassword),
        ))
        assertEquals("b", f.username)
    }

    @Test fun `numeric PINs count as passwords`() {
        assertTrue(FieldParser.isPassword(Field(1, inputType = numberPassword)))
    }

    @Test fun `username-only first step`() {
        val f = FieldParser.parse(listOf(Field("e", autofillHints = listOf("emailAddress"))))
        assertEquals("e", f.username)
        assertNull(f.password)
    }

    @Test fun `search boxes and one-time codes are never usernames`() {
        val f = FieldParser.parse(listOf(
            Field("s", inputType = plain, hint = "Search"),
            Field("o", inputType = plain, resourceId = "otp_code"),
        ))
        assertTrue(f.isEmpty)
    }

    @Test fun `read-only fields are skipped`() {
        val f = FieldParser.parse(listOf(
            Field("u", autofillHints = listOf("username"), isEditable = false),
            Field("p", inputType = textPassword, isEditable = false),
        ))
        assertTrue(f.isEmpty)
    }

    @Test fun `values are read for saving`() {
        val f = FieldParser.parse(listOf(
            Field("u", autofillHints = listOf("username"), value = "ann"),
            Field("p", autofillHints = listOf("password"), value = "s3cret"),
        ))
        assertEquals("ann", f.usernameValue)
        assertEquals("s3cret", f.passwordValue)
    }

    @Test fun `the first password field is the login one on sign-up forms`() {
        val f = FieldParser.parse(listOf(
            Field("u", autofillHints = listOf("username")),
            Field("p1", inputType = textPassword),
            Field("p2", inputType = textPassword),
        ))
        assertEquals("p1", f.password)
    }
}
