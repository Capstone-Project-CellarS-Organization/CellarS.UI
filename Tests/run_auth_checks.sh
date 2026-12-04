#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
cellars_check_dir=$(mktemp -d "${TMPDIR:-/tmp}/cellars-auth-checks.XXXXXX")
xcrun swiftc -swift-version 5 -D CELLARS_TESTING -parse-as-library \
  -module-cache-path "$cellars_check_dir/modules" \
  CellarS.UI/Models/User.swift \
  CellarS.UI/Models/ReaderFontChoice.swift \
  CellarS.UI/Models/Book.swift \
  CellarS.UI/Models/DTOs/CreateBookRequest.swift \
  CellarS.UI/Services/TrustedClock.swift \
  CellarS.UI/Services/AuthStore.swift \
  CellarS.UI/Services/LibraryStore.swift \
  Tests/AuthStoreChecks.swift \
  -o "$cellars_check_dir/auth-checks"
"$cellars_check_dir/auth-checks"
