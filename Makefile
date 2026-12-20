APP := build/Deborah.app
# Xcode のビルド結果の置き場所（リポジトリの build/ の中にまとめる）
DERIVED := build/DerivedData
XCODEBUILD := xcodebuild -project Deborah.xcodeproj -scheme Deborah -derivedDataPath $(DERIVED) -destination 'generic/platform=macOS'

.PHONY: build debug run clean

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

# 起動中の Deborah（Xcode から起動したものを含む）を終了してから、ビルドしたものを開く。
# メニューバー常駐のため、終了しないと open しても古いほうが動き続ける
run: build
	-pkill -x Deborah
	open $(APP)

clean:
	rm -rf build
