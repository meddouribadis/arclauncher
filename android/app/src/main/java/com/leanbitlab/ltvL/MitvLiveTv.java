package com.omeda.arc;

/**
 * Gate for the Xiaomi (MediaTek) firmware's "switch to tuner" extra on Live TV
 * launches (mitv.action.watch.tv). The extra is only proven to select the tuner
 * on the MiTV-MOOQ1 firmware, so the launch is keyed by package, manufacturer
 * and model. Pure Java without Android dependencies, so the predicate is unit
 * testable.
 */
final class MitvLiveTv {
    private static final String TVCENTER_PACKAGE = "com.mediatek.wwtv.tvcenter";
    private static final String XIAOMI_MANUFACTURER = "xiaomi";
    private static final String MOOQ1_MODEL = "mooq1";

    private MitvLiveTv() {
    }

    static boolean shouldRequestTuner(String packageName, String manufacturer, String model) {
        return TVCENTER_PACKAGE.equals(packageName)
                && containsIgnoreCase(manufacturer, XIAOMI_MANUFACTURER)
                && containsIgnoreCase(model, MOOQ1_MODEL);
    }

    private static boolean containsIgnoreCase(String value, String needle) {
        return value != null && value.toLowerCase().contains(needle);
    }
}
