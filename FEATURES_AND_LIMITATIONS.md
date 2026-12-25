# Included features and limitations

## Implemented in source
- Arabic-first Android Flutter app and Android system file picker.
- Merge PDFs, extract a selected page, rotate PDF pages.
- Render all PDF pages to JPG or PNG.
- Convert multiple JPG/PNG images into a PDF.
- Extract selectable PDF text into an editable DOCX container.
- Firebase email/password account screen.
- Server-side five-successful-operation quota using Firebase callable functions and Firestore transactions.
- GitHub Actions workflow intended to build a release APK.

## Important limitations
- PDF-to-Word exports extracted text into an editable DOCX. It does NOT preserve original page layout, fonts, tables or embedded images. Scanned PDFs require OCR, not included.
- The "إعادة حفظ PDF" action re-saves a document; it does not guarantee compression or a smaller output.
- Payment / Google Play Billing and trusted purchase-token verification are NOT implemented. Do not charge users until a secure purchase verifier is added.
- Firebase must be configured and deployed before account/quota features work. No Firebase credentials are included.
- No OCR, annotations, passwords, signatures, iOS build, or full French/English localization in this focused edition.
- Source has not been built or tested here. GitHub Actions must complete successfully before calling it a working APK.
- This package is a source project, not a ready-made or verified APK.
