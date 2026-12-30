package de.wcp.karte;

import com.mhi2.carplay.rgd.ManeuverMapper;
import com.mhi2.carplay.rgd.RouteGuidance;

/* Welcher Abbiegepunkt gilt? Wie in Lukas aktueller Fassung: nur der erste Eintrag der Liste vom iPhone. Zu ihm
 * gehoert auch die Entfernung. Die K3346-Fassung uebersprang "geradeaus" und fehlende Angaben und zeigte dann
 * den Pfeil der uebernaechsten Stelle mit der Entfernung der naechsten. */
public final class Pfeil {
    private Pfeil() {
    }

    public static int naechster(RouteGuidance.State s) {
        if (s == null || s.maneuverCount == 0 || s.mType == null) return -1;
        int[] l = s.maneuverOrder;
        if (l == null || l.length == 0) return -1;
        int n = l[0];
        return n >= 0 && n < s.mType.length && ManeuverMapper.isValidType(s.mType[n]) ? n : -1;
    }
}
