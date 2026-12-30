package com.pursoth.loopd.parking

/**
 * Keeps the best of the fixes that arrive while the phone finds a place: the
 * first ones are often old or rough, and get better within seconds.
 */
class BestFix<T> {
    var best: T? = null
        private set
    private var metres = Float.MAX_VALUE

    /** Takes one fix; true when it is good enough to stop looking. */
    fun offer(fix: T, metres: Float, ageMillis: Long): Boolean {
        if (ageMillis > MAX_AGE_MILLIS || metres > ROUGHEST_METRES || metres >= this.metres) return false
        best = fix
        this.metres = metres
        return metres <= GOOD_METRES
    }

    companion object {
        /** An older fix may be from before the vehicle stopped. */
        const val MAX_AGE_MILLIS = 10_000L

        /** Good enough to stop at once. */
        const val GOOD_METRES = 15f

        /** Any rougher would send the owner to the wrong street. */
        const val ROUGHEST_METRES = 100f
    }
}
