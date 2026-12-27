# xcode-ui-probe

Tests whether Xcode's interface can be read and driven through the macOS Accessibility API on a GitHub-hosted Mac runner.

It opens [Trio](https://github.com/nightscout/Trio) in Xcode, clicks through the first-launch window, tries Create Workflow and Settings, and uploads screenshots and the Accessibility tree at each step. It never signs in to anything and uses no secrets.

Run it from Actions > Xcode UI probe > Run workflow.
