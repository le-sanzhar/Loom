    func testADoubleClickTakesOneWordOfAPageTextWithoutSpaces() throws {
        for words in [["我们", "明天", "去", "北京", "大学", "图书", "馆", "看书"], ["新しい", "写真", "を", "送", "って", "くだ", "さい"], ["ภาษา", "ไทย", "ง่าย"], ["ordinary", "words"]] {
            let screen = try open("Text(\"\(words.joined(separator: words[0] == "ordinary" ? " " : ""))\").selectable().frame(width: 400, height: 100)")
            for word in words {
                screen.click(try point(screen, word), clicks: 2)
                XCTAssertEqual(screen.selectedText, word)
            }
        }
    }

