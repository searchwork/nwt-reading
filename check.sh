flutter --version
flutter pub get

./gen-i10n.sh

dart format --version
dart format --fix --set-exit-if-changed .
dart analyze --fatal-infos
flutter test
