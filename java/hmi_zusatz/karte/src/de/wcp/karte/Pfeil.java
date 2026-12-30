package de.wcp.karte;

import com.mhi2.carplay.framework.Log;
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

    /* Ab welcher Entfernung (Meter) der Abbiegepfeil statt "geradeaus" erscheint: bis 60 km/h 500, bis 100 km/h
     * 1000, darueber 2000. Ausfahrten und Autobahnwechsel mindestens 1000 (Stau). Ohne Tempo: 1000, Autobahn 2000. */
    static int ab(int typ, int kmh) {
        if (kmh < 0) return ManeuverMapper.isHighwayManeuver(typ) ? 2000 : 1000;
        int ab = kmh > 100 ? 2000 : kmh > 60 ? 1000 : 500;
        boolean ausfahrt = typ != 9 && ManeuverMapper.isHighwayManeuver(typ);       /* 9 = Auffahrt */
        return ausfahrt && ab < 1000 ? 1000 : ab;
    }

    private static int grenze = 1000;       /* womit der jetzige Pfeil erschienen ist */

    /* Pfeil zeigen? typ/entfernung der naechsten Stelle, vorher = Pfeil dieser Stelle steht schon. Er bleibt auch
     * stehen, wenn das Auto vor der Abbiegung langsamer wird; 100 m Spiel gegen Flackern. */
    public static synchronized boolean nah(RouteGuidance.State s, int stelle, int entfernung, int typ, boolean vorher) {
        Tempo.start();
        if (typ == 10 || typ == 12 || typ == 27 || typ == 24 || typ == 25) return true;     /* Ziel */
        int kmh = Tempo.kmh(), ab = ab(typ, kmh);
        if (vorher) {
            if (ab > grenze) grenze = ab;
            return entfernung <= grenze + 100;
        }
        /* Entfernung noch nicht da: kurzer Abschnitt bis zur Stelle genuegt */
        int l = entfernung;
        if (l <= 0) l = s != null && s.mDistance != null && stelle >= 0 && stelle < s.mDistance.length ? s.mDistance[stelle] : -1;
        if (l <= 0 || l > ab) return false;
        grenze = ab;
        if (entfernung > 0) Log.i("Kombikarte", "Pfeil ab " + ab + " m, jetzt " + entfernung + " m, Tempo " + kmh + ", Art " + typ);
        return true;
    }
}
