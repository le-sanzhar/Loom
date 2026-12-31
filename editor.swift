    func testEachWordOfATextWithoutSpacesStartsAWord() throws {
        try open("", width: 380)
        for (text, words) in [("say 我们明天去北京大学图书馆看书", [0, 4, 6, 8, 9, 11, 13, 15, 16]), ("新しい写真を送ってください", [0, 3, 5, 6, 7, 9, 11]), ("ภาษาไทยง่าย", [0, 4, 7]), ("ordinary words", [0, 9])] as [(String, [UInt8])] {
            editor.setAttributedText(NSAttributedString(string: text, attributes: [.font: LoomFont.systemFont(ofSize: 15)]))
            draw()
            let told = try XCTUnwrap(field().text).runs
            XCTAssertEqual(told.runs.map(\.words), [words], text)
        }
    }

