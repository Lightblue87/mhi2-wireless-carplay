import java.io.InputStream;
import java.nio.file.*;
import java.util.*;
import java.util.jar.JarFile;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;

/** Erzeugt KlimaHoerer: setzt jede Methode des Audi-Hoerers als Aufruf von Klima.melde(name, werte) um. */
public final class KlimaBau {
    static final String N = "de/wcp/klima/KlimaHoerer", L = "org/dsi/ifc/caraircondition/DSICarAirConditionListener";
    public static void main(String[] a) throws Exception {
        ClassWriter w = new ClassWriter(ClassWriter.COMPUTE_MAXS);
        w.visit(Opcodes.V1_4, Opcodes.ACC_PUBLIC | Opcodes.ACC_FINAL | Opcodes.ACC_SUPER, N, null, "java/lang/Object", new String[]{L});
        MethodVisitor c = w.visitMethod(Opcodes.ACC_PUBLIC, "<init>", "()V", null, null);
        c.visitVarInsn(Opcodes.ALOAD, 0);
        c.visitMethodInsn(Opcodes.INVOKESPECIAL, "java/lang/Object", "<init>", "()V", false);
        c.visitInsn(Opcodes.RETURN); c.visitMaxs(0, 0);
        Set<String> da = new HashSet<>();
        Deque<String> offen = new ArrayDeque<>(List.of(L));
        try (JarFile j = new JarFile(a[0])) {
            while (!offen.isEmpty()) {
                ClassNode k = new ClassNode();
                try (InputStream s = j.getInputStream(j.getEntry(offen.pop() + ".class"))) { new ClassReader(s).accept(k, 0); }
                offen.addAll(k.interfaces);
                for (MethodNode m : k.methods) {
                    if (m.name.startsWith("<") || !da.add(m.name + m.desc)) continue;
                    if (!m.desc.endsWith(")V")) throw new Error("Rueckgabe: " + m.name + m.desc);
                    MethodVisitor v = w.visitMethod(Opcodes.ACC_PUBLIC, m.name, m.desc, null, null);
                    Type[] t = Type.getArgumentTypes(m.desc);
                    v.visitLdcInsn(m.name);
                    v.visitIntInsn(Opcodes.BIPUSH, t.length);
                    v.visitTypeInsn(Opcodes.ANEWARRAY, "java/lang/Object");
                    int platz = 1;
                    for (int i = 0; i < t.length; i++) {
                        v.visitInsn(Opcodes.DUP); v.visitIntInsn(Opcodes.BIPUSH, i);
                        v.visitVarInsn(t[i].getOpcode(Opcodes.ILOAD), platz); platz += t[i].getSize();
                        if (t[i].getSort() < Type.ARRAY)
                            v.visitMethodInsn(Opcodes.INVOKESTATIC, "java/lang/String", "valueOf", "(" + t[i].getDescriptor() + ")Ljava/lang/String;", false);
                        v.visitInsn(Opcodes.AASTORE);
                    }
                    v.visitMethodInsn(Opcodes.INVOKESTATIC, "de/wcp/klima/Klima", "melde", "(Ljava/lang/String;[Ljava/lang/Object;)V", false);
                    v.visitInsn(Opcodes.RETURN); v.visitMaxs(0, 0);
                }
            }
        }
        w.visitEnd();
        Path p = Paths.get(a[1], N + ".class"); Files.createDirectories(p.getParent()); Files.write(p, w.toByteArray());
        System.out.println("KlimaHoerer: " + da.size() + " Meldungen");
    }
}
