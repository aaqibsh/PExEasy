# Opens each workbook in LibreOffice, with its macros, recalculates everything
# (a hard recalculation, which also computes data tables through the whole
# model), runs a simulation's macro PEX_RunSimulation, and saves it as xlsx in
# the output folder. Used by tools/check_xlsx_live.R.
#   python3 tools/xlsx_recalc.py PROFILE_DIR OUT_DIR file.xlsx [...]
import os, subprocess, sys, time
import uno
from com.sun.star.beans import PropertyValue

def prop(name, value):
    p = PropertyValue()
    p.Name, p.Value = name, value
    return p

profile, out_dir, files = sys.argv[1], sys.argv[2], sys.argv[3:]
pipe = "pexrecalc%d" % os.getpid()
env = {k: v for k, v in os.environ.items() if k != "LD_LIBRARY_PATH"}
office = subprocess.Popen(["soffice", "-env:UserInstallation=file://" + profile, "--headless",
                           "--invisible", "--norestore", "--nologo",
                           "--accept=pipe,name=%s;urp;StarOffice.ComponentContext" % pipe],
                          env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
try:
    local = uno.getComponentContext()
    resolver = local.ServiceManager.createInstanceWithContext("com.sun.star.bridge.UnoUrlResolver", local)
    ctx = None
    for _ in range(120):
        try:
            ctx = resolver.resolve("uno:pipe,name=%s;urp;StarOffice.ComponentContext" % pipe)
            break
        except Exception:
            time.sleep(0.5)
    if ctx is None:
        sys.exit("LibreOffice did not start")
    desktop = ctx.ServiceManager.createInstanceWithContext("com.sun.star.frame.Desktop", ctx)
    for f in files:
        url = uno.systemPathToFileUrl(os.path.abspath(f))
        # Macros allowed (MacroExecutionMode 4, always without a warning) and the
        # workbook's Basic libraries loaded, for the macro functions (D384).
        doc = desktop.loadComponentFromURL(url, "_blank", 0, (prop("Hidden", True),
                                                               prop("MacroExecutionMode", 4)))
        libraries = doc.BasicLibraries
        for name in libraries.getElementNames():
            if not libraries.isLibraryLoaded(name):
                libraries.loadLibrary(name)
        doc.calculateAll()
        # A simulation's workbook runs its macro (D384, stage 6), which writes
        # the sheet Simulation, or the macro PEX_MACRO names (PEX_RunPSA, stage
        # 8c); then everything is recalculated again.
        # A cohort model's threshold macro (stage 9c) is in its own module.
        module = None
        if libraries.hasByName("VBAProject"):
            project = libraries.getByName("VBAProject")
            if project.hasByName("PExEasySim"):
                module = "PExEasySim"
            elif (project.hasByName("PExEasyThreshold") and
                  os.environ.get("PEX_MACRO") == "PEX_RunThreshold"):
                module = "PExEasyThreshold"
            elif (project.hasByName("PExEasyAccess") and
                  os.environ.get("PEX_MACRO") == "PEX_RunAccess"):
                module = "PExEasyAccess"
            elif (project.hasByName("PExEasyPolicy") and
                  os.environ.get("PEX_MACRO") in ("PEX_RunRL", "PEX_RunPOMDP", "PEX_TestRandom")):
                module = "PExEasyPolicy"
        if module is not None:
            doc.getScriptProvider().getScript(
                "vnd.sun.star.script:VBAProject.%s.%s"
                "?language=Basic&location=document" % (module, os.environ.get("PEX_MACRO",
                                                                              "PEX_RunSimulation"))
            ).invoke((), (), ())
            doc.calculateAll()
        target = os.path.join(os.path.abspath(out_dir), os.path.basename(f))
        doc.storeToURL(uno.systemPathToFileUrl(target), (prop("FilterName", "Calc MS Excel 2007 XML"),))
        doc.close(True)
    try:
        desktop.terminate()
    except Exception:
        pass
finally:
    try:
        office.wait(timeout=30)
    except Exception:
        office.kill()
