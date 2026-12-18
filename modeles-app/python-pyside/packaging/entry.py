"""Point d'entree pour PyInstaller (le paquet utilise des imports relatifs dans __main__)."""
import sys

from screendump.__main__ import main

if __name__ == "__main__":
    sys.exit(main())
