package com.omeda.arc;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class MitvLiveTvTest {
    private static final String TVCENTER = "com.mediatek.wwtv.tvcenter";

    @Test
    public void xiaomiMooq1RequestsTuner() {
        assertTrue(MitvLiveTv.shouldRequestTuner(TVCENTER, "Xiaomi", "MiTV-MOOQ1"));
    }

    @Test
    public void xiaomiAesp0DoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "Xiaomi", "MiTV-AESP0"));
    }

    @Test
    public void xiaomiL43m5DoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "Xiaomi", "L43M5-6"));
    }

    @Test
    public void mooq10ModelDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "Xiaomi", "MiTV-MOOQ10"));
    }

    @Test
    public void manufacturerPostfixDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "XiaomiE", "MiTV-MOOQ1"));
    }

    @Test
    public void mediatekManufacturerDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "MediaTek", "MiTV-MOOQ1"));
    }

    @Test
    public void otherPackageDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner("com.example.other", "Xiaomi", "MiTV-MOOQ1"));
    }

    @Test
    public void nullManufacturerDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, null, "MiTV-MOOQ1"));
    }

    @Test
    public void nullModelDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, "Xiaomi", null));
    }

    @Test
    public void nullManufacturerAndModelDoNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER, null, null));
    }

    @Test
    public void nullPackageDoesNotRequestTuner() {
        assertFalse(MitvLiveTv.shouldRequestTuner(null, "Xiaomi", "MiTV-MOOQ1"));
    }

    @Test
    public void packageMatchIsExactWhileManufacturerAndModelMatchIgnoreCase() {
        assertFalse(MitvLiveTv.shouldRequestTuner(TVCENTER.toUpperCase(), "XIAOMI", "mitv-mooq1"));
        assertTrue(MitvLiveTv.shouldRequestTuner(TVCENTER, "XIAOMI", "mitv-mooq1"));
    }
}
