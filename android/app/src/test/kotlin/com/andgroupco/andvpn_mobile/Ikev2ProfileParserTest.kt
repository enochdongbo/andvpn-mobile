package com.andgroupco.andvpn_mobile

import java.util.Base64
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class Ikev2ProfileParserTest {
    private val xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>
          <key>LocalIdentifier</key>
          <string>test-phone</string>
          <key>RemoteAddress</key>
          <string>192.0.2.1</string>
          <key>RemoteIdentifier</key>
          <string>vpn.example</string>
          <key>SharedSecret</key>
          <string>not-a-real-key&amp;1</string>
        </dict></plist>
    """.trimIndent()

    private val expected = Ikev2Profile("vpn.example", "test-phone", "not-a-real-key&1")

    @Test
    fun readsThePlainProfile() {
        assertEquals(expected, parseIkev2Profile(xml))
    }

    @Test
    fun readsASignedProfile() {
        val body = Base64.getMimeEncoder().encodeToString(("\u0001\u0002$xml\u0003").toByteArray())
        assertEquals(expected, parseIkev2Profile("-----BEGIN PKCS7-----\n$body\n-----END PKCS7-----"))
    }

    @Test
    fun prefersALoginOverASharedKey() {
        val login = xml.replace(
            "</dict></plist>",
            "<key>AuthName</key><string>device-1</string>" +
                "<key>AuthPassword</key><string>not-a-real-password</string></dict></plist>",
        )
        assertEquals(
            Ikev2Profile(
                "vpn.example",
                "test-phone",
                username = "device-1",
                password = "not-a-real-password",
            ),
            parseIkev2Profile(login),
        )
    }

    @Test
    fun refusesAProfileWithoutAKey() {
        assertThrows(IllegalArgumentException::class.java) {
            parseIkev2Profile(xml.replace("SharedSecret", "Other"))
        }
    }
}
