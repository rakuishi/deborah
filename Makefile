APP := build/Deborah.app
# make install の入れ先
INSTALLED_APP := /Applications/Deborah.app
# Xcode のビルド結果の置き場所（リポジトリの build/ の中にまとめる）
DERIVED := build/DerivedData
XCODEBUILD := xcodebuild -project Deborah.xcodeproj -scheme Deborah -derivedDataPath $(DERIVED) -destination 'generic/platform=macOS'

.PHONY: build debug test run install quit clean

# リリースビルドして build/Deborah.app を作る（アイコンの変換と署名は Xcode が行う）
build:
	$(XCODEBUILD) -configuration Release build -quiet
	rm -rf $(APP)
	cp -R $(DERIVED)/Build/Products/Release/Deborah.app $(APP)
	@echo "Built $(APP)"

# デバッグビルド
debug:
	$(XCODEBUILD) -configuration Debug build -quiet
	@echo "Built $(DERIVED)/Build/Products/Debug/Deborah.app"

# 自動テスト。アプリは起動せず、起動中の Deborah や実際のクリップボードにも影響しない
test:
	xcodebuild -project Deborah.xcodeproj -scheme DeborahTests -derivedDataPath $(DERIVED) -destination 'platform=macOS' test -quiet
	@echo "Tests passed"

# 起動中の Deborah（Xcode から起動したものを含む）を終了してから、ビルドしたものを開く。
# メニューバー常駐のため、終了しないと open しても古いほうが動き続ける
run: build quit
	open $(APP)

# build したものを /Applications に入れて開く
install: build quit
	rm -rf "$(INSTALLED_APP)"
	ditto $(APP) "$(INSTALLED_APP)"
	open "$(INSTALLED_APP)"
	@echo "Installed $(INSTALLED_APP)"

# 起動中の Deborah を通常の終了で閉じ、終わるまで最大 10 秒待つ。
# Bundle ID は Local.xcconfig で変えている場合があるため、ビルドしたアプリから読む
quit:
	@if pgrep -x Deborah > /dev/null; then \
		osascript -e "tell application id \"$$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' $(APP)/Contents/Info.plist)\" to quit"; \
		for i in $$(seq 50); do pgrep -x Deborah > /dev/null || break; sleep 0.2; done; \
		if pgrep -x Deborah > /dev/null; then echo "Deborah did not quit; quit it and try again" >&2; exit 1; fi; \
	fi

clean:
	rm -rf build
