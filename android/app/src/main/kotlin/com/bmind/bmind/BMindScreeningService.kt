package com.bmind.bmind

import android.Manifest
import android.content.Context
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.telecom.Call
import android.telecom.CallScreeningService
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object Screening {
    const val PREFS = "bmind_native"

    fun normalize(n: String): String {
        val d = n.filter { it.isDigit() }
        return if (d.length > 10) d.takeLast(10) else d
    }

    fun readLog(p: SharedPreferences): List<String> {
        val s = p.getString("log", "") ?: ""
        return if (s.isEmpty()) emptyList() else s.split("\n")
    }

    fun addLog(p: SharedPreferences, line: String) {
        val l = readLog(p).toMutableList()
        l.add(0, line)
        p.edit().putString("log", l.take(30).joinToString("\n")).apply()
    }

    private fun monthKey(): String =
        "blocks_" + SimpleDateFormat("yyyyMM", Locale.US).format(Date())

    fun monthBlocks(p: SharedPreferences): Int = p.getInt(monthKey(), 0)

    fun addBlock(p: SharedPreferences) {
        p.edit().putInt(monthKey(), monthBlocks(p) + 1).apply()
    }
}

class BMindScreeningService : CallScreeningService() {

    override fun onScreenCall(details: Call.Details) {
        val allow = CallResponse.Builder().build()

        if (Build.VERSION.SDK_INT >= 29 &&
            details.callDirection != Call.Details.DIRECTION_INCOMING) {
            respondToCall(details, allow)
            return
        }

        val raw = details.handle?.schemeSpecificPart ?: ""
        val norm = Screening.normalize(raw)
        val p = getSharedPreferences(Screening.PREFS, Context.MODE_PRIVATE)

        val contactsOn = p.getBoolean("contacts", false)
        val blockUnknown = p.getBoolean("blockUnknown", false)
        val blockSpam = p.getBoolean("blockSpam", false)
        val premium = p.getBoolean("premium", false)
        val limit = p.getInt("limit", 10)
        val canReadContacts = checkSelfPermission(Manifest.permission.READ_CONTACTS) ==
                PackageManager.PERMISSION_GRANTED

        // Saved contacts always ring
        if (contactsOn && canReadContacts && norm.isNotEmpty() && isContact(raw)) {
            respondToCall(details, allow)
            return
        }

        val count = recordCall(p, norm)
        val spamList = p.getStringSet("spam", emptySet()) ?: emptySet()
        val listed = norm.isNotEmpty() && spamList.contains(norm)

        var reason = ""
        var limitHit = false

        if (premium) {
            if (blockUnknown) {
                if (norm.isEmpty()) reason = "Private number"
                else if (contactsOn && canReadContacts) reason = "Unknown number"
            }
            if (reason.isEmpty() && blockSpam) {
                if (listed) reason = "Spam number"
                else if (count >= 3) reason = "Repeated caller"
            }
        } else if (blockSpam && listed) {
            if (Screening.monthBlocks(p) < limit) reason = "Spam number"
            else limitHit = true
        }

        val time = SimpleDateFormat("dd MMM HH:mm", Locale.getDefault()).format(Date())
        val shown = if (raw.isEmpty()) "Private" else raw

        if (reason.isEmpty()) {
            if (limitHit) Screening.addLog(p, "$shown  -  monthly limit reached, call allowed  -  $time")
            respondToCall(details, allow)
            return
        }

        if (!premium) Screening.addBlock(p)
        Screening.addLog(p, "$shown  -  $reason  -  $time")

        respondToCall(
            details,
            CallResponse.Builder()
                .setDisallowCall(true)
                .setRejectCall(true)
                .setSkipNotification(false)
                .build()
        )
    }

    private fun isContact(number: String): Boolean {
        val uri = Uri.withAppendedPath(
            ContactsContract.PhoneLookup.CONTENT_FILTER_URI, Uri.encode(number))
        contentResolver.query(uri, arrayOf(ContactsContract.PhoneLookup._ID),
            null, null, null)?.use { return it.count > 0 }
        return false
    }

    private fun recordCall(p: SharedPreferences, norm: String): Int {
        if (norm.isEmpty()) return 1
        val now = System.currentTimeMillis()
        val key = "calls_$norm"
        val recent = (p.getString(key, "") ?: "").split(",")
            .mapNotNull { it.toLongOrNull() }
            .filter { now - it < 24L * 60 * 60 * 1000 } + now
        p.edit().putString(key, recent.joinToString(",")).apply()
        return recent.size
    }
}