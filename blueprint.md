
# Application Blueprint

## Overview

This document outlines the structure, design, and features of the Flutter application. It serves as a single source of truth for the project's current state and future development plans.

## Implemented Features

### UI and Layout

*   **Home Screen:** A simple home screen with a welcome message and a grid of icons.
*   **Icon Grid:** A two-row grid of icons with labels. The first row contains four icons, and the second row contains three.
*   **Styling:**
    *   The main background color is `#f9fdff`.
    *   The icon grid is enclosed in a white container with a rounded border and a subtle box shadow.
    *   The icons have a light blue color (`#8DC6FB`).
    *   The text labels for the icons use the `subTextFieldStyle` from `AppWidget`.

### Current Change: Icon Alignment

*   **Initial State:** The three icons in the second row were centered using `MainAxisAlignment.spaceAround`.
*   **Requested Change:** The user requested that these three icons be aligned to the left.
*   **Implementation:**
    *   Modified the `Row` containing the three icons in `lib/pages/home.dart`.
    *   Changed `mainAxisAlignment` from `MainAxisAlignment.spaceAround` to `MainAxisAlignment.start`.
    *   Added `SizedBox` widgets between the icons to create horizontal spacing.
