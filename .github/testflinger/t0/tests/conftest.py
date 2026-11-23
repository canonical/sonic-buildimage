import sys
from pathlib import Path

T0 = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(T0), str(T0 / "agent" / "machine")]
