package kittoku.mvc.debug

/** A failure whose message is fit to show. */
internal class SoftEtherException(message: String) : Exception(message)

internal fun assertAlways(value: Boolean) {
    if (!value) {
        throw AssertionError()
    }
}

internal fun checkServerError(code: Int?) {
    when (code) {
        null, 0 -> return
        8 -> throw SoftEtherException("The SoftEther server has no such hub.")
        9 -> throw SoftEtherException("SoftEther authentication failed.")
        else -> throw SoftEtherException("The SoftEther server refused the connection (error $code).")
    }
}
