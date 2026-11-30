# Common tasks. Run `make help`.
# Flavors: dev, uat, prod. Every app command passes
# --flavor <f> --dart-define-from-file=.env.<f> through scripts/build.sh.

.PHONY: help setup get clean clean-all l10n gen format analyze test check previews e2e deploy \
	run run-ios run-android uat uat-android prod prod-android \
	apk apk-dev apk-uat aab aab-uat ipa ipa-uat

help:
	@echo "App Starter commands"
	@echo ""
	@echo "Setup"
	@echo "  make setup           Copy .env.example to .env.dev (if missing) and fetch packages"
	@echo "  make get             flutter pub get"
	@echo "  make l10n            Generate localizations (ARB -> Dart, remote-aware classes)"
	@echo "  make gen             build_runner (json_serializable and friends)"
	@echo ""
	@echo "Run (debug)"
	@echo "  make run             dev flavor (device type auto-detected)"
	@echo "  make run-android     dev flavor on Android"
	@echo "  make run-ios         dev flavor on iOS"
	@echo "  make uat             uat flavor (uat-android for Android)"
	@echo "  make prod            prod flavor (prod-android for Android)"
	@echo ""
	@echo "Build (release)"
	@echo "  make apk | aab | ipa            prod"
	@echo "  make apk-uat | aab-uat | ipa-uat   uat"
	@echo "  make apk-dev                    dev debug APK"
	@echo ""
	@echo "Quality"
	@echo "  make format          dart format lib test"
	@echo "  make analyze         flutter analyze"
	@echo "  make test            flutter test (previews excluded)"
	@echo "  make check           analyze + format check + test"
	@echo "  make previews        Render every widget preview to build/previews/ and build the gallery"
	@echo "  make e2e             Maestro flows (scripts/e2e.sh; pass ARGS='--flavor uat')"
	@echo ""
	@echo "Release"
	@echo "  make deploy          scripts/deploy.sh (UAT/prod build + distribution)"
	@echo "  make clean           flutter clean"
	@echo "  make clean-all       clean + Pods, Gradle cache, .dart_tool"

setup:
	@cp -n .env.example .env.dev || true
	@flutter pub get
	@echo "Edit .env.dev, then run: make run"

get:
	@flutter pub get

clean:
	@flutter clean
	@rm -rf build/

clean-all: clean
	@rm -rf .dart_tool/ ios/Pods/ ios/.symlinks/ android/.gradle/

l10n:
	@flutter gen-l10n
	@dart run scripts/generate_remote_localizations.dart
	@dart format lib/core/l10n lib/l10n > /dev/null

gen:
	@dart run build_runner build --delete-conflicting-outputs

run:
	@./scripts/build.sh run dev
run-ios:
	@./scripts/build.sh run dev ios
run-android:
	@./scripts/build.sh run dev android
uat:
	@./scripts/build.sh run uat
uat-android:
	@./scripts/build.sh run uat android
prod:
	@./scripts/build.sh run prod
prod-android:
	@./scripts/build.sh run prod android

apk:
	@./scripts/build.sh apk prod
apk-uat:
	@./scripts/build.sh apk uat
apk-dev:
	@./scripts/build.sh debug-apk dev
aab:
	@./scripts/build.sh appbundle prod
aab-uat:
	@./scripts/build.sh appbundle uat
ipa:
	@bash ./scripts/build.sh ipa prod
ipa-uat:
	@bash ./scripts/build.sh ipa uat

format:
	@dart format lib test

analyze:
	@flutter analyze

test:
	@flutter test --exclude-tags previews

check:
	@flutter analyze
	@dart format --output=none --set-exit-if-changed lib test
	@flutter test --exclude-tags previews

previews:
	@flutter test test/previews/previews_test.dart --tags previews

e2e:
	@./scripts/e2e.sh $(ARGS)

deploy:
	@./scripts/deploy.sh
