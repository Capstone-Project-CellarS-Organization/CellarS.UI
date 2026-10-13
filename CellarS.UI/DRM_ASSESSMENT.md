# Reader DRM assessment

## Current protection

CellarS uses three layers for reader books:

- The backend only serves an approved PDF to an authenticated Reader who has that book in `ReaderLibraries` (`CellarS.Backend/CellarS.Backend/Controllers/BookContentController.cs`). A local API check confirmed access is denied before adding a book, allowed while it is in the library, and denied again after removal.
- The iOS app stores offline downloads as AES-GCM encrypted `.sealed` files. Its 256-bit cache key is held in Keychain with `ThisDeviceOnly` accessibility. While a book is open, the app creates a temporary PDF copy protected by iOS file protection, removes it when the reader closes, and purges old temporary copies on a later store initialization. Removing a title also removes its encrypted copy and matching temporary files (`CellarS.UI/Services/LibraryStore.swift`).
- The PDF viewer overlays the signed-in reader’s email as a visible watermark (`CellarS.UI/Views/BookReaderView.swift`).

This is useful capstone-level protection against casual copying and exposure of cached files at rest. It demonstrates server-side entitlement checks, local encryption, cleanup, and attribution.

## Limits

This is not commercial DRM. The server sends a normal PDF, and the app must decrypt it into a file that PDFKit can display. A determined user can capture the screen or inspect a compromised device while the book is open. The current cache key is shared by the app installation rather than scoped to each user or book, and offline copies do not have an expiring license that the server can revoke. A device that remains offline cannot learn that access was removed elsewhere.

## Recommendation

Describe the current feature as **entitlement-controlled PDF access with an encrypted offline cache and reader watermark**. Do not claim that it prevents screenshots, extraction from a compromised device, or all redistribution.

For a stronger production requirement, first define whether books must work offline and for how long, whether publisher contracts require revocation, and what devices must be supported. Then evaluate a document-DRM reader and license service that handles protected PDFs and offline licenses. Keep the existing backend authorization checks even if a vendor is added. A vendor evaluation or license-service integration is a separate project from the current app-level prototype.
