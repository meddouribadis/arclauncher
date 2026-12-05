package com.omeda.arc;

/**
 * Gate for the Xiaomi (MediaTek) firmware's "switch to tuner" extra on Live TV
 * launches (mitv.action.watch.tv). The extra is only proven to select the tuner
 * on the MiTV-MOOQ1 firmware, so the launch is keyed by the exact tvcenter
 * package and by full manufacturer and model values compared case-insensitively
 * (so e.g. MiTV-MOOQ10 does not match). Pure Java without Android dependencies,
 * so the predicate is unit testable.
 */
final class MitvLiveTv {
    private static final String TVCENTER_PACKAGE = "com.mediatek.wwtv.tvcenter";
    private static final String XIAOMI_MANUFACTURER = "Xiaomi";
    private static final String MOOQ1_MODEL = "MiTV-MOOQ1";

    private MitvLiveTv() {
    }

    static boolean shouldRequestTuner(String packageName, String manufacturer, String model) {
        return TVCENTER_PACKAGE.equals(packageName)
                && XIAOMI_MANUFACTURER.equalsIgnoreCase(manufacturer)
                && MOOQ1_MODEL.equalsIgnoreCase(model);
    }
}
