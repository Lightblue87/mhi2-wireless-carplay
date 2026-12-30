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

    /* Ab wann der Abbiegepfeil statt "geradeaus" erscheint (Meter); auf der Autobahn das Doppelte */
    static final int AB = 1000;

    /* Pfeil zeigen? typ/entfernung der naechsten Stelle, vorher = bisheriger Zustand fuer dieselbe Stelle */
    public static boolean nah(RouteGuidance.State s, int stelle, int entfernung, int typ, boolean vorher) {
        if (typ == 10 || typ == 12 || typ == 27 || typ == 24 || typ == 25) return true;     /* Ziel */
        int ab = ManeuverMapper.isHighwayManeuver(typ) ? 2 * AB : AB;
        if (entfernung > 0) return entfernung <= (vorher ? ab + 100 : ab);                  /* 100 m Spiel gegen Flackern */
        if (vorher) return true;
        /* Entfernung noch nicht da: kurzer Abschnitt bis zur Stelle genuegt */
        int l = s != null && s.mDistance != null && stelle >= 0 && stelle < s.mDistance.length ? s.mDistance[stelle] : -1;
        return l > 0 && l <= ab;
    }
}
