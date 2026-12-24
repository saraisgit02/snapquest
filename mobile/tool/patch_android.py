"""Adapte android/app/build.gradle(.kts) généré par `flutter create` :

  - minSdk 23          (exigé par Firebase)
  - desugaring activé  (exigé par flutter_local_notifications)

Usage (dans le dossier mobile) :   python tool/patch_android.py
Le script peut être relancé sans risque (il ne modifie qu'une fois).
"""
import re
import sys
from pathlib import Path

app_dir = Path(__file__).resolve().parent.parent / "android" / "app"
kts = app_dir / "build.gradle.kts"
groovy = app_dir / "build.gradle"
path = kts if kts.exists() else groovy
if not path.exists():
    sys.exit("android/app/build.gradle(.kts) introuvable : lancez d'abord `flutter create .`")

text = path.read_text(encoding="utf-8")
is_kts = path.suffix == ".kts"

if "desugar_jdk_libs" in text:
    print("Déjà modifié :", path)
    sys.exit(0)

# 1) minSdk
text = re.sub(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion",
              "minSdk = 23" if is_kts else "minSdkVersion 23", text)

# 2) desugaring dans compileOptions
flag = "isCoreLibraryDesugaringEnabled = true" if is_kts else "coreLibraryDesugaringEnabled true"
text = re.sub(r"compileOptions\s*\{", lambda m: m.group(0) + f"\n        {flag}", text, count=1)

# 3) dépendance desugar
dep = ('    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")' if is_kts
       else "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'")
text = text.rstrip() + f"\n\ndependencies {{\n{dep}\n}}\n"

path.write_text(text, encoding="utf-8")
print("Modifié :", path)
