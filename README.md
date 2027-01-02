# BeTheImpact (نواة) 🧬🔬

**Making Science More Accessible Through Visual and Interactive Learning.**

beTheImpact is an iOS educational application designed to make science more accessible to deaf students through interactive 3D experiences, visual explanations, and sign language videos.

##  Project Overview

**beTheImpact is currently an initial prototype (demo version)** developed to demonstrate and test an inclusive learning experience.

The current prototype focuses on **Biology**, specifically the topic of **Cells**, based on the Grade 7 (First Intermediate) Science curriculum, Second Semester.

At this stage, the educational content is limited to two lessons about cells. The prototype serves as a foundation for future development and expansion.

---

## Background

beTheImpact was built as part of a challenge at the **Apple Developer Academy@Tuwaiq **. The prototype has been released through **TestFlight** for testing.
---

## 📱 App Preview

<p align="center">
  <table>
    <tr>
      <td align="center">
        <img src="https://github.com/user-attachments/assets/05da1b87-1b16-4054-92c7-54904019c799" width="100" alt="beTheImpact App Icon" />
        <br />
        <sub>App Icon</sub>
      </td>
      <td align="center">
        <img src="https://github.com/user-attachments/assets/f273b62b-c60f-4b6b-ab33-02db027f673f" width="145" alt="App Screenshot 1" />
        <br />
        <sub>Interactive Lesson Journey Map</sub>
      </td>
      <td align="center">
        <img src="https://github.com/user-attachments/assets/31c3b963-a67c-4176-9470-96c445d50ccf" width="145" alt="App Screenshot 2" />
        <br />
        <sub>Sign Language Explanation</sub>
      </td>
      <td align="center">
        <img src="https://github.com/user-attachments/assets/7ea41320-d4ce-45b2-99b5-769ea390fb2f" width="145" alt="App Screenshot 3" />
        <br />
        <sub>Interactive Environment</sub>
      </td>
      <td align="center">
        <img src="https://github.com/user-attachments/assets/d9275799-61bf-4d5e-b4d1-33b5190540f6" width="145" alt="App Screenshot 4" />
        <br />
        <sub>Interactive Animal Cell</sub>
      </td>
    </tr>
  </table>
</p>

## Features

- **Interactive Lesson Map:** A learning path where students unlock the next lesson after completing the previous one.
- **3D Learning Environment:** An interactive meadow with cows, allowing students to transition from the real world into the microscopic world of cells.
- **Interactive 3D Animal Cell:** Students can rotate, zoom in, and explore different cell components by tapping on them.
- **Sign Language Videos:** Visual explanations of cell component names, functions, and interactive challenges.
- **Gamified Learning:** Interactive activities, points, and challenges designed to make learning engaging.
- **Build the Cell Challenge:** A drag-and-drop activity where students assemble a cell using its components.
- **Progress Tracking:** Saves learning progress and points locally on the device.
- **Accessibility Support:** Includes VoiceOver, Dynamic Type, and Reduce Motion support.

---

## 🎓 Learning Experience

The prototype currently includes two lessons:

### Lesson 1: The World of Cells

Meadow → Transition Animation → 3D Cell Exploration → Challenge → Build the Cell → Results

### Lesson 2: Cell Functions

Cell Exploration → Learning About Cell Functions → Interactive Challenge → Identify the Correct Cell Component → Results

---

## 🛠️ Technologies & Tools

| Technology | Purpose |
|---|---|
| SwiftUI | User interfaces |
| RealityKit | 3D scenes and interactive environments |
| SwiftData | Local data storage and progress tracking |
| AVFoundation / AVKit | Video playback and sign language content |
| Blender | Modifying and exporting 3D models |

##  Getting Started

### Requirements

- macOS with a compatible version of Xcode.
- Xcode supporting the iOS 27 SDK.
- iOS 27 or later simulator or physical device.

### Installation

1. Clone the repository:

```bash
git clone https://github.com/babydolphinn/beTheImpact.git
```

2. Navigate to the project directory:

```bash
cd beTheImpact
```

3. Open the Xcode project:

```bash
open beTheImpact.xcodeproj
```

4. Select an iOS simulator or connect a compatible physical device.

5. Press `Cmd + R` to build and run the application.

## 📁 Project Structure

The project follows the **MVVM (Model-View-ViewModel)** architectural pattern.

```text
beTheImpact/
├── App/            Application entry point
├── DesignSystem/   Colors, fonts, and spacing
├── Models/         Data models, database, and 3D scene models
├── ViewModels/     Screen-specific business logic
├── Views/          User interfaces
├── Navigation/     Navigation and routing
└── Resources/      3D assets, fonts, and videos
```

## ♿ Accessibility

Accessibility is a core part of the learning experience.

The application includes:

- VoiceOver support.
- Dynamic Type for adjustable text sizes.
- Reduce Motion support.
- Visual and interactive learning alternatives.

## 📜 Asset Credits & Licenses

- **Realistic Holstein Cow - Game Ready Asset** by Hdjusj on Sketchfab, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Trees, rocks, plants, ground textures, and sky assets from [Poly Haven](https://polyhaven.com/), licensed under [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- **Readex Pro** font, licensed under the [SIL Open Font License](https://openfontlicense.org/).
- Cell model: [Animal cell - Downloadable](https://sketchfab.com/3d-models/animal-cell-downloadable-ddc40bb0900544959f02d3ff83c32615) by Lauri Purhonen on Sketchfab, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Modified to match the school textbook (colors and parts).
- Textbook: [Grade 7 Science (Part 2)](https://schools.madrasati.sa/books/CB5B0DC90552D63CAB28951101CAB19D), Chapter 9, pp. 82–84, via Madrasati.

##  Future Development

The prototype provides a starting point for expanding inclusive science education through:

- Additional Biology lessons and educational content.
- More interactive 3D learning experiences.
- Expanded sign language explanations.
- Further improvements to accessibility and student engagement.

---

**beTheImpact** — Making science accessible, one discovery at a time. 🔬

---

<p align="center">
  <strong>Developed by Apple Developer Academy Trainees</strong>
  <br><br>
  <img src="https://upload.wikimedia.org/wikipedia/commons/f/fa/Apple_logo_black.svg"
       width="35"
       alt="Apple Logo"
       style="filter: invert(1);">
</p>
