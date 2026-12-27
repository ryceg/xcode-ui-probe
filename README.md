# xcode-ui-probe

Tests whether Xcode's interface can be read and driven through the macOS Accessibility API on a GitHub-hosted Mac runner.

It opens [Trio](https://github.com/nightscout/Trio) in Xcode, records what the Accessibility API can see, opens Settings and the Xcode Cloud menu, and uploads the results. It never signs in to anything and uses no secrets.

Run it from Actions > Xcode UI probe > Run workflow.
