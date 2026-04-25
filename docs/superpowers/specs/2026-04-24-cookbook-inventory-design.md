# Cookbook Inventory App — Design Spec

## Overview

A simple iOS app for cataloging a personal cookbook collection. The primary user is a non-technical adult who wants to quickly add books by scanning and browse her collection with large, readable text and rich metadata.

**Target:** iOS 17+, iPhone only (iPad via compatibility)
**Sync:** iCloud via SwiftData + CloudKit
**Dependencies:** None (pure Apple stack)

## Data Model

One core model — `Cookbook`:

| Field | Type | Notes |
|-------|------|-------|
| `title` | `String` | Required |
| `author` | `String?` | Optional |
| `coverPhoto` | `Data?` | JPEG, downsized to ~800px wide |
| `isbn` | `String?` | From barcode scan |
| `cuisineType` | `String?` | Free-text with suggestions |
| `location` | `String?` | Shelf/room |
| `notes` | `String?` | Personal notes |
| `hasTriedRecipes` | `Bool` | Default `false` |
| `dateAdded` | `Date` | Auto-set on creation |
| `tags` | `[String]` | User-defined |

Stored in SwiftData with CloudKit sync enabled. Cover photos stored as downsized JPEG blobs (~200KB max) to keep iCloud sync reasonable.

## Scanning Flow

Two-mode camera scanner, presented as a modal sheet from the "+" button:

### Barcode Mode (Default)

1. Camera opens with barcode detection active (`.ean13` symbology for ISBN)
2. When an ISBN is detected, hit Open Library API to fetch metadata:
   - `GET https://openlibrary.org/isbn/{isbn}.json` — title, author
   - `https://covers.openlibrary.org/b/isbn/{isbn}-M.jpg` — cover image
3. Show confirmation screen with fetched data pre-filled
4. User taps "Add" or edits fields first

### OCR Mode (Fallback)

1. User taps a toggle to switch from barcode to OCR mode
2. Camera captures text from the cover or title page
3. Most prominent text is suggested as the title
4. User confirms/edits on the same confirmation screen

### Manual Entry

Always available — a "Type it in" button on the scanner screen skips the camera entirely and opens a blank edit form.

After either scan mode, the user lands on an **Edit/Confirm screen** with all metadata fields and a spot to snap or retake the cover photo.

## UI Structure

### Screens

Three screens total, no tab bar:

1. **Inventory List (root)** — search bar, cuisine filter chips, list/grid toggle, floating "+" button
2. **Scanner Sheet** — modal, barcode default, OCR toggle, manual entry option
3. **Cookbook Detail/Edit** — reached by tapping a book or after a scan; all metadata fields, cover photo, save/delete

### List View

- Large title text (20pt), author below (16pt), cuisine + location as tertiary info (14pt)
- Cover thumbnail (60x80pt) on the left
- "Tried recipes" badge when applicable
- Search bar always visible at top
- Cuisine filter chips below search (scrollable, "All" selected by default)

### Grid View

- 2-column grid of cover photos (dominant)
- Title, author, cuisine below each cover
- Same search bar and filter chips as list view

### View Toggle

- Top-right corner toggle switches between list and grid
- Preference persisted locally

### Floating Action Button

- Bottom-right "+" button opens the scanner sheet
- Blue (#007AFF), 56pt circle with drop shadow

## Technical Architecture

### Persistence

- **SwiftData** with `ModelContainer` configured for CloudKit sync
- Single `@Model` class (`Cookbook`)
- iCloud sync is automatic — no user-facing configuration

### Camera & Scanning

- **VisionKit `DataScannerViewController`** wrapped in `UIViewControllerRepresentable`
- Barcode scanning: `.barcode(symbologies: [.ean13])`
- OCR scanning: `.text()`
- Mode toggle switches between the two scan types

### Metadata Lookup

- **Open Library API** — free, no API key required
- `GET https://openlibrary.org/isbn/{isbn}.json` for book metadata
- Cover images from `https://covers.openlibrary.org/b/isbn/{isbn}-M.jpg`
- Async `URLSession` calls with graceful fallback if lookup fails (user fills in manually)

### Cover Photo Storage

- Photos downsized to ~800px wide
- JPEG compressed (~200KB max)
- Stored as `Data` blob in SwiftData
- Syncs via CloudKit without separate file management

### Search & Filtering

- SwiftData `#Predicate` filtering on `title`, `author`, and `cuisineType`
- Driven by `@Query` with dynamic filter parameters
- Cuisine filter chips derived from distinct `cuisineType` values in the database

## Out of Scope

- iPad-specific layout (runs in iPhone compatibility mode)
- Sharing/export features
- Recipe tracking beyond the "tried recipes" boolean
- Multiple users or shared databases
- Barcode scanning for non-ISBN codes
- Offline metadata lookup
