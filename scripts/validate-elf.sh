#!/bin/sh
#
# validate-elf.sh <elf-info-file>
#
# Validates that a `readelf -h` dump describes a shared object compatible
# with Ingenic XBurst2 mipsel SoCs (Creality Nebula Pad, K1, etc.).
#
# Expected fingerprint:
#   Class:    ELF32
#   Data:     2's complement, little endian
#   Machine:  MIPS R3000
#   Flags:    0x70001407 (noreorder, pic, cpic, nan2008, o32, mips32r2)
#
# Exits 0 on match, non-zero with descriptive error otherwise.
# Maintained by the E5M-CK project: https://github.com/christianKEL/E5M-CK
#
set -eu

ELF_INFO="${1:?Usage: $0 <elf-info-file>}"

if [ ! -f "$ELF_INFO" ]; then
    echo "ERROR: $ELF_INFO not found" >&2
    exit 2
fi

EXPECTED_FLAGS="0x70001407"
EXPECTED_CLASS="ELF32"
EXPECTED_MACHINE="MIPS R3000"
EXPECTED_DATA_FRAG="little endian"

errors=0

check() {
    label="$1"
    expected="$2"
    actual="$3"
    if printf '%s' "$actual" | grep -qF -- "$expected"; then
        printf '  OK   %s = %s\n' "$label" "$expected"
    else
        printf '  FAIL %s expected to contain "%s", got "%s"\n' \
            "$label" "$expected" "$actual" >&2
        errors=$((errors + 1))
    fi
}

# Extract relevant lines. The leading whitespace on each `readelf -h` line
# is preserved by ${...#*:} so we trim with a fallback awk pass.
flags_line=$(grep -E '^[[:space:]]*Flags:' "$ELF_INFO" | head -1)
class_line=$(grep -E '^[[:space:]]*Class:' "$ELF_INFO" | head -1)
data_line=$(grep -E '^[[:space:]]*Data:' "$ELF_INFO" | head -1)
machine_line=$(grep -E '^[[:space:]]*Machine:' "$ELF_INFO" | head -1)

echo "--- ELF header fields ---"
echo "$class_line"
echo "$data_line"
echo "$machine_line"
echo "$flags_line"
echo "--- validation ---"

check "Flags"   "$EXPECTED_FLAGS"     "$flags_line"
check "Class"   "$EXPECTED_CLASS"     "$class_line"
check "Machine" "$EXPECTED_MACHINE"   "$machine_line"
check "Data"    "$EXPECTED_DATA_FRAG" "$data_line"

if [ "$errors" -gt 0 ]; then
    echo ""
    echo "FAIL: $errors ELF field(s) did not match expected Ingenic mipsel fingerprint." >&2
    echo "      This binary will not load on the target printer." >&2
    exit 1
fi

echo ""
echo "OK: ELF fingerprint matches Ingenic XBurst2 mipsel (flags $EXPECTED_FLAGS)."
