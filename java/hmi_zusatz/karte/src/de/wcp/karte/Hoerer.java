package de.wcp.karte;

import org.dsi.ifc.carvehiclestates.*;
import org.dsi.ifc.global.CarViewOption;

/* Alle Meldungen des Fahrzeugdienstes; nur die mit der Geschwindigkeit wird benutzt. */
final class Hoerer implements DSICarVehicleStatesListener {
    public void updateOilLevelViewOption(CarViewOption var1, int var2) {
    }

    public void updateOilLevelData(OilLevelData var1, int var2) {
    }

    public void updateVINViewOption(CarViewOption var1, int var2) {
    }

    public void updateVINData(String var1, int var2) {
    }

    public void updateKeyViewOption(CarViewOption var1, int var2) {
    }

    public void updateKeyData(KeyData var1, int var2) {
    }

    public void updateDrvSchoolSystem(boolean var1, int var2) {
    }

    public void updateVehicleInfoViewOptions(VehicleInfoViewOptions var1, int var2) {
    }

    public void updateDynamicVehicleInfoHighFrequentViewOptions(DynamicVehicleInfoHighFrequentViewOptions var1, int var2) {
    }

    public void updateDynamicVehicleInfoMidFrequentViewOptions(DynamicVehicleInfoMidFrequentViewOptions var1, int var2) {
    }

    public void updateDynamicVehicleInfoHighFrequent(DynamicVehicleInfoHighFrequent var1, int var2) {
        Tempo.melde(var1, var2);
    }

    public void updateDynamicVehicleInfoMidFrequent(DynamicVehicleInfoMidFrequent var1, int var2) {
    }

    public void updateSemiStaticVehicleDataViewOptions(SemiStaticDataViewOptions var1, int var2) {
    }

    public void updateSemiStaticVehicleData(SemiStaticVehicleData var1, int var2) {
    }

    public void updateDynamicVehicleInfoSCR(DynamicVehicleInfoSCR var1, int var2) {
    }

    public void asyncException(int var1, String var2, int var3) {
    }
}
