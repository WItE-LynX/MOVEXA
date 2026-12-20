package com.lagradost.cloudstream3.utils

import android.content.Context

/**
 * Minimal clean-room stub of CloudStream's app-module `DataStoreHelper`
 * (accounts + resume-watching store), which the API library does not ship.
 *
 * MOVEXA has no accounts and keeps its own resume state, so these return the
 * single default account / no resume rows. Plugins only read these members.
 */
object DataStoreHelper {
    data class Account(val keyIndex: Int)

    data class ResumeWatchingResult(val id: Int?, val parentId: Int?)

    val currentAccount: String get() = "0"

    fun getAccounts(context: Context): List<Account> = listOf(Account(0))

    fun getCurrentAccount(): Account? = Account(0)

    fun deleteAllResumeStateIds() {}
}
