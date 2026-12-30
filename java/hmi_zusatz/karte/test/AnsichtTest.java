package com.mhi2.carplay.rgd;
import java.lang.reflect.*;
/** stockGuiding: offenes Pfeilfeld ohne Audi-Route darf die CarPlay-Karte nicht verdraengen. */
public class AnsichtTest {
  static void f(String n, Object v) throws Exception { Field x=ScreenModule.class.getDeclaredField(n); x.setAccessible(true); x.set(null,v); }
  public static void main(String[] a) throws Exception {
    f("navWantsCluster",false); f("vcTile",1); f("noVcTileState",0); f("noVcTileCheckedAtMs",Long.MAX_VALUE/2); f("navEndedAtMs",0L); f("carPlayRouteStartingAtMs",0L);
    Method m=ScreenModule.class.getDeclaredMethod("stockGuiding"); m.setAccessible(true);
    System.out.println("Pfeilfeld offen, Audi-Navi ohne Route -> Audi fuehrt = "+m.invoke(null)); System.exit(0);
  }
}
