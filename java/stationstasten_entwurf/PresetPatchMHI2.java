import java.nio.file.*;
import java.util.jar.JarFile;
import org.objectweb.asm.*;
import org.objectweb.asm.tree.*;

/** Keep stock Preset / PresetManager / PresetController bodies intact while:
 *   1. Capturing PresetManager at construction (CarPlayPresetHandler.registerPresetManager)
 *   2. Mapping Preset.getIconType() for CarPlay executionType=8 to valid stock pill icons (2..6)
 *   3. Binding cached app PNG icons via IconController in PresetController.configureLayoutStored/New. */
/** MHI2-Variante (MU1438, K3346) von Lukas PresetPatch. Entwurf, nicht am Geraet erprobt.
 *  Unterschiede: Hashes der aus lsd.jxe umgewandelten MU1438-Klassen (jxe2jar 367e99b),
 *  keine PresetManagerNAR-Eingriffe (Klasse fehlt auf dieser EU-Firmware). */
public final class PresetPatchMHI2 {
    private static final String PRESET = "de/audi/atip/preset/Preset";
    private static final String PRESET_MGR = "de/eso/widgets/preset/PresetManager";
    private static final String PRESET_MGR_NAR = "de/eso/widgets/preset/PresetManagerNAR";
    private static final String PRESET_MGR_NAR_RUN = "de/eso/widgets/preset/PresetManagerNAR$1";
    private static final String PRESET_CTRL = "de/eso/widgets/preset/PresetController";
    private static final String HANDLER = "com/luka/carplay/applinks/CarPlayPresetHandler";
    private static final String ICON_CTRL = "de/esolutions/hmi/widgets/audi/evo/widgets/IconController";

    public static void main(String[] args) throws Exception {
        try (JarFile jar = new JarFile(args[0])) {
            patchPreset(jar, args[1]);
            patchPresetManager(jar, args[1]);
            patchPresetController(jar, args[1]);
        }
    }

    private static void patchPreset(JarFile jar, String outDir) throws Exception {
        byte[] input = TransportDevicePatch.read(jar, PRESET);
        String hash = TransportDevicePatch.sha(input);
        TransportDevicePatch.require(
            hash.equals("378dafc45a948642190c77f5505abdfe65f0f33a0c8fd75cd4275b268d10bfb6"), // MU1438 (MHI2_ER_AUG22_K3346)
            "Unrecognized Preset sha256=" + hash);

        ClassNode c = new ClassNode();
        new ClassReader(input).accept(c, 0);
        c.version = Opcodes.V1_4;
        int edits = 0;
        for (MethodNode m : c.methods) {
            if (!m.name.equals("getIconType") || !m.desc.equals("()I")) continue;
            InsnList hook = new InsnList();
            LabelNode cont = new LabelNode();
            hook.add(new VarInsnNode(Opcodes.ALOAD, 0));
            hook.add(new FieldInsnNode(Opcodes.GETFIELD, PRESET, "executionType", "I"));
            hook.add(new IntInsnNode(Opcodes.BIPUSH, 8));
            hook.add(new JumpInsnNode(Opcodes.IF_ICMPNE, cont));
            hook.add(new VarInsnNode(Opcodes.ALOAD, 0));
            hook.add(new FieldInsnNode(Opcodes.GETFIELD, PRESET, "data", "Ljava/io/Serializable;"));
            hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                "headlineIconType", "(Ljava/io/Serializable;)I", false));
            hook.add(new InsnNode(Opcodes.IRETURN));
            hook.add(cont);
            m.instructions.insertBefore(m.instructions.getFirst(), hook);
            edits++;
        }
        TransportDevicePatch.require(edits == 1, "Expected Preset.getIconType()I once, got " + edits);
        writeClass(outDir, PRESET, c);
    }

    private static void patchPresetManager(JarFile jar, String outDir) throws Exception {
        byte[] input = TransportDevicePatch.read(jar, PRESET_MGR);
        String hash = TransportDevicePatch.sha(input);
        TransportDevicePatch.require(
            hash.equals("0bab8b52a320c24f6ff9ec79e8474be2609a5a31bfd87b3866a539ebdbce050f"), // MU1438 (MHI2_ER_AUG22_K3346)
            "Unrecognized PresetManager sha256=" + hash);

        ClassNode c = new ClassNode();
        new ClassReader(input).accept(c, 0);
        c.version = Opcodes.V1_4;
        int initEdits = 0;
        int saveEdits = 0;
        int execEdits = 0;
        int defLookupEdits = 0;
        for (MethodNode m : c.methods) {
            if (m.name.equals("<init>")) {
                for (AbstractInsnNode insn = m.instructions.getFirst(); insn != null; insn = insn.getNext()) {
                    if (insn.getOpcode() == Opcodes.RETURN) {
                        InsnList hook = new InsnList();
                        hook.add(new VarInsnNode(Opcodes.ALOAD, 0));
                        hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                            "registerPresetManager", "(Ljava/lang/Object;)V", false));
                        m.instructions.insertBefore(insn, hook);
                        initEdits++;
                    }
                }
            } else if (m.name.equals("saveToPersistence") && m.desc.equals("(I)V")) {
                for (AbstractInsnNode insn = m.instructions.getFirst(); insn != null; insn = insn.getNext()) {
                    if (insn.getOpcode() == Opcodes.RETURN) {
                        InsnList hook = new InsnList();
                        hook.add(new VarInsnNode(Opcodes.ILOAD, 1));
                        hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                            "onPresetPersisted", "(I)V", false));
                        m.instructions.insertBefore(insn, hook);
                        saveEdits++;
                    }
                }
            } else if (m.name.equals("handleExecution") && m.desc.equals("(I)Z")) {
                for (AbstractInsnNode insn = m.instructions.getFirst(); insn != null; insn = insn.getNext()) {
                    if (insn.getOpcode() == Opcodes.INVOKEVIRTUAL && insn instanceof MethodInsnNode) {
                        MethodInsnNode call = (MethodInsnNode) insn;
                        if (call.owner.equals("de/eso/widgets/preset/PresetExecutionHandlerRegistry")
                                && call.name.equals("getPresetExecutionHandler")
                                && call.desc.equals("(I)Lde/audi/atip/preset/IAppPresetExecutionHandler;")) {
                            InsnList hook = new InsnList();
                            hook.add(new VarInsnNode(Opcodes.ILOAD, 4));
                            hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                                "resolveExecutionHandler",
                                "(Lde/audi/atip/preset/IAppPresetExecutionHandler;I)Lde/audi/atip/preset/IAppPresetExecutionHandler;",
                                false));
                            m.instructions.insert(insn, hook);
                            execEdits++;
                            break;
                        }
                    }
                }
            } else if (m.name.equals("sendDefinitionRequest") && m.desc.equals("(I)V")) {
                for (AbstractInsnNode insn = m.instructions.getFirst(); insn != null; insn = insn.getNext()) {
                    if (insn.getOpcode() == Opcodes.INVOKEVIRTUAL && insn instanceof MethodInsnNode) {
                        MethodInsnNode call = (MethodInsnNode) insn;
                        if (call.owner.equals("de/eso/widgets/preset/PresetDefinitionHandlerRegistry")
                                && call.name.equals("getPresetDefinitionHandler")
                                && call.desc.equals("(II)Lde/audi/atip/preset/IAppPresetDefinitionHandler;")) {
                            /* First lookup in sendDefinitionRequest is TYPE_LIST where local 4 is modelId. */
                            InsnList hook = new InsnList();
                            hook.add(new VarInsnNode(Opcodes.ILOAD, 4));
                            hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                                "resolveDefinitionHandler",
                                "(Lde/audi/atip/preset/IAppPresetDefinitionHandler;I)Lde/audi/atip/preset/IAppPresetDefinitionHandler;",
                                false));
                            m.instructions.insert(insn, hook);
                            defLookupEdits++;
                            break;
                        }
                    }
                }
            }
        }
        TransportDevicePatch.require(initEdits >= 1, "Expected PresetManager.<init> return, got " + initEdits);
        TransportDevicePatch.require(saveEdits == 1, "Expected PresetManager.saveToPersistence(I)V return once, got " + saveEdits);
        TransportDevicePatch.require(execEdits == 1, "Expected PresetManager.handleExecution lookup once, got " + execEdits);
        TransportDevicePatch.require(defLookupEdits == 1, "Expected PresetManager.sendDefinitionRequest TYPE_LIST lookup once, got " + defLookupEdits);
        writeClass(outDir, PRESET_MGR, c);
    }

    private static void patchPresetController(JarFile jar, String outDir) throws Exception {
        byte[] input = TransportDevicePatch.read(jar, PRESET_CTRL);
        String hash = TransportDevicePatch.sha(input);
        TransportDevicePatch.require(
            hash.equals("f6c5eeacf6f9973061c0eaa395c2b6ed5ae2062c93815d260b630903dc1e3194"), // MU1438 (MHI2_ER_AUG22_K3346)
            "Unrecognized PresetController sha256=" + hash);

        ClassNode c = new ClassNode();
        new ClassReader(input).accept(c, 0);
        c.version = Opcodes.V1_4;
        int edits = 0;
        for (MethodNode m : c.methods) {
            int modelId = 0;
            if (m.name.equals("configureLayoutStored")) modelId = 4128;
            else if (m.name.equals("configureLayoutNew")) modelId = 4127;
            else continue;

            boolean patched = false;
            for (AbstractInsnNode insn = m.instructions.getFirst(); insn != null; insn = insn.getNext()) {
                if (insn.getOpcode() == Opcodes.INVOKEVIRTUAL && insn instanceof MethodInsnNode) {
                    MethodInsnNode call = (MethodInsnNode) insn;
                    if (call.owner.equals(ICON_CTRL) && call.name.equals("updateContent") && call.desc.equals("()V")) {
                        InsnList hook = new InsnList();
                        hook.add(new InsnNode(Opcodes.DUP));
                        hook.add(new FieldInsnNode(Opcodes.GETSTATIC, PRESET_CTRL,
                            "hmiService", "Lde/audi/tghu/hmi/evo/IHMIServiceEvo;"));
                        hook.add(new InsnNode(Opcodes.SWAP));
                        hook.add(new VarInsnNode(Opcodes.ALOAD, 2));
                        hook.add(new IntInsnNode(Opcodes.SIPUSH, modelId));
                        hook.add(new MethodInsnNode(Opcodes.INVOKESTATIC, HANDLER,
                            "bindPreviewIcon",
                            "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;I)V",
                            false));
                        m.instructions.insertBefore(call, hook);
                        patched = true;
                        edits++;
                        break; /* Only the primary main icon (list.get(1)), leave sub-icon alone */
                    }
                }
            }
            TransportDevicePatch.require(patched, "Did not find IconController.updateContent in " + m.name);
        }
        TransportDevicePatch.require(edits == 2, "Expected 2 PresetController edits, got " + edits);
        writeClass(outDir, PRESET_CTRL, c);
    }

    private static void writeClass(String outDir, String internalName, ClassNode c) throws Exception {
        ClassWriter out = new ClassWriter(ClassWriter.COMPUTE_MAXS);
        c.accept(out);
        Path path = Paths.get(outDir, internalName + ".class");
        Files.createDirectories(path.getParent());
        Files.write(path, out.toByteArray());
    }
}
