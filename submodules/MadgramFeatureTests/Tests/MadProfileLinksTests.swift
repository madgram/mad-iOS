import XCTest
import MadProfileLinksCore

final class MadProfileLinksTests: XCTestCase {
    func testInitDataFromFragment() {
        let initData = "query_id=AAH&user=%7B%22id%22%3A42%2C%22first_name%22%3A%22a%26b%22%7D&auth_date=1700000000&hash=abc123"
        let encoded = initData.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        let url = "https://b.mad.tg/tg/#tgWebAppData=\(encoded)&tgWebAppVersion=8.0&tgWebAppPlatform=ios"
        XCTAssertEqual(MadLinksParsing.initData(fromWebAppUrl: url), initData)
    }

    func testInitDataNotFirstParameter() {
        let url = "https://b.mad.tg/tg/?x=1#tgWebAppVersion=8.0&tgWebAppData=user%3D1%26hash%3Dff&tgWebAppPlatform=ios"
        XCTAssertEqual(MadLinksParsing.initData(fromWebAppUrl: url), "user=1&hash=ff")
    }

    func testInitDataMissing() {
        XCTAssertNil(MadLinksParsing.initData(fromWebAppUrl: "https://b.mad.tg/tg/"))
        XCTAssertNil(MadLinksParsing.initData(fromWebAppUrl: "https://b.mad.tg/tg/#tgWebAppVersion=8.0"))
        XCTAssertNil(MadLinksParsing.initData(fromWebAppUrl: "https://b.mad.tg/tg/#tgWebAppData="))
    }

    func testToken() {
        XCTAssertEqual(MadLinksParsing.token(from: Data("{\"token\":\"t.1\"}".utf8)), "t.1")
        XCTAssertNil(MadLinksParsing.token(from: Data("{\"token\":\"\"}".utf8)))
        XCTAssertNil(MadLinksParsing.token(from: Data("nope".utf8)))
    }

    func testPublicProfile() {
        let json = """
        {"design":"list","accounts":[
          {"id":7,"platform":"github","handle":"yaroslavmad","displayName":"Yaroslav","url":"https://github.com/yaroslavmad","verified":true},
          {"id":"3","platform":"steam","handle":"carcosa","displayName":null,"url":"https://steamcommunity.com/id/carcosa","verified":1},
          {"id":9,"handle":"broken"}
        ]}
        """
        guard let profile = MadLinksParsing.profile(from: Data(json.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(profile.design, .list)
        XCTAssertEqual(profile.accounts.count, 2)
        XCTAssertEqual(profile.accounts[0].id, "7")
        XCTAssertEqual(profile.accounts[0].platform, "github")
        XCTAssertEqual(profile.accounts[0].displayName, "Yaroslav")
        XCTAssertTrue(profile.accounts[0].verified)
        XCTAssertTrue(profile.accounts[0].visible)
        XCTAssertEqual(profile.accounts[1].id, "3")
        XCTAssertNil(profile.accounts[1].displayName)
        XCTAssertTrue(profile.accounts[1].verified)
    }

    func testMyAccountsSortedByPositionAndFiltered() {
        let json = """
        {"design":"row","accounts":[
          {"id":1,"platform":"spotify","handle":"a","url":"https://open.spotify.com/user/a","verified":true,"visible":false,"position":2},
          {"id":2,"platform":"discord","handle":"b","url":"javascript:alert(1)","verified":true,"visible":true,"position":0},
          {"id":3,"platform":"reddit","handle":"c","url":null,"verified":false,"visible":true,"position":1}
        ]}
        """
        guard let profile = MadLinksParsing.profile(from: Data(json.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(profile.design, .row)
        XCTAssertEqual(profile.accounts.map { $0.id }, ["2", "3", "1"])
        XCTAssertNil(profile.accounts[0].url)
        XCTAssertFalse(profile.accounts[2].visible)
        XCTAssertEqual(profile.publicProfile.accounts.map { $0.id }, ["2", "3"])
    }

    func testUnknownDesignFallsBackToRow() {
        let profile = MadLinksParsing.profile(from: Data("{\"design\":\"grid\",\"accounts\":[]}".utf8))
        XCTAssertEqual(profile, MadLinksProfile(design: .row, accounts: []))
        XCTAssertNil(MadLinksParsing.profile(from: Data("[]".utf8)))
    }

    func testAccountTitle() {
        let account = MadLinksAccount(id: "1", platform: "lastfm", handle: "", displayName: nil, url: nil, verified: false, visible: true, position: 0)
        XCTAssertEqual(account.title, "Last.fm")
        XCTAssertEqual(account.withVisible(false).visible, false)
        XCTAssertEqual(account.withPosition(4).position, 4)
    }

    func testPlatforms() {
        let json = """
        [
          {"id":"steam","name":"Steam","category":"games","method":"login","available":true},
          {"id":"soundcloud","name":"","category":"music","method":"login","available":false},
          {"id":"gitlab","category":"unknown","available":1},
          {"name":"no id"}
        ]
        """
        guard let platforms = MadLinksParsing.platforms(from: Data(json.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(platforms.count, 3)
        XCTAssertEqual(platforms[0], MadLinksPlatform(id: "steam", name: "Steam", category: .games, method: "login", available: true))
        XCTAssertEqual(platforms[1].name, "SoundCloud")
        XCTAssertFalse(platforms[1].available)
        XCTAssertEqual(platforms[2].category, .work)
        XCTAssertEqual(platforms[2].method, "login")
        XCTAssertTrue(platforms[2].available)
    }

    func testPlatformsWrapped() {
        let platforms = MadLinksParsing.platforms(from: Data("{\"platforms\":[{\"id\":\"reddit\",\"available\":true}]}".utf8))
        XCTAssertEqual(platforms?.first?.name, "Reddit")
        XCTAssertEqual(platforms?.first?.category, .social)
        XCTAssertNil(MadLinksParsing.platforms(from: Data("{}".utf8)))
    }

    func testServerDrivenPlatforms() {
        let json = """
        [
          {"id":"xbox","name":"Xbox","category":"games","available":true,"icon":"https://b.mad.tg/api/v1/platforms/xbox/icon.png?v=abc"},
          {"id":"evil","name":"Evil","category":"social","icon":"http://b.mad.tg/x.png"},
          {"id":"domain","name":"Domain","category":"work","method":"dns","available":true}
        ]
        """
        guard let platforms = MadLinksParsing.platforms(from: Data(json.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(platforms[0].icon, "https://b.mad.tg/api/v1/platforms/xbox/icon.png?v=abc")
        XCTAssertNil(platforms[1].icon)
        XCTAssertEqual(MadLinksPlatformInfo.name("xbox"), "Xbox")
        XCTAssertEqual(MadLinksPlatformRegistry.shared.iconURL("xbox")?.absoluteString, "https://b.mad.tg/api/v1/platforms/xbox/icon.png?v=abc")
        XCTAssertNil(MadLinksPlatformRegistry.shared.iconURL("evil"))
        XCTAssertNil(MadLinksPlatformRegistry.shared.iconURL("domain"))
    }

    func testAccountRegistersPlatform() {
        let json = """
        {"design":"list","accounts":[{"id":"1","platform":"bluesky","handle":"me","platformName":"Bluesky","platformIcon":"https://b.mad.tg/api/v1/platforms/bluesky/icon.png?v=1"}]}
        """
        let profile = MadLinksParsing.profile(from: Data(json.utf8))
        XCTAssertEqual(profile?.accounts.first?.platform, "bluesky")
        XCTAssertEqual(MadLinksPlatformInfo.name("bluesky"), "Bluesky")
        XCTAssertEqual(MadLinksPlatformRegistry.shared.iconURL("bluesky")?.absoluteString, "https://b.mad.tg/api/v1/platforms/bluesky/icon.png?v=1")
        XCTAssertEqual(MadLinksPlatformInfo.name("unregisteredthing"), "Unregisteredthing")
    }

    func testDomainFaviconFromServer() {
        let json = """
        {"design":"row","accounts":[{"id":"d","platform":"domain","handle":"mad.tg","url":"https://mad.tg","icon":"favicon","favicon":"https://b.mad.tg/api/v1/platforms/domain/favicons/mad.tg.png?v=1"}]}
        """
        XCTAssertNotNil(MadLinksParsing.profile(from: Data(json.utf8)))
        XCTAssertEqual(MadLinksPlatformRegistry.shared.faviconURL(host: "MAD.tg")?.absoluteString, "https://b.mad.tg/api/v1/platforms/domain/favicons/mad.tg.png?v=1")
        XCTAssertNil(MadLinksPlatformRegistry.shared.faviconURL(host: "other.tg"))
    }

    func testFallbackCatalog() {
        let catalog = MadLinksPlatformInfo.fallbackCatalog
        XCTAssertEqual(catalog.map { $0.id }, ["steam", "twitch", "spotify", "soundcloud", "lastfm", "github", "gitlab", "discord", "reddit"])
        XCTAssertTrue(catalog.allSatisfy { !$0.available && $0.category != nil })
        XCTAssertEqual(MadLinksPlatformInfo.iconName("github"), "Mad/Platforms/github")
        XCTAssertNil(MadLinksPlatformInfo.iconName("myspace"))
    }

    func testConnectCallback() {
        XCTAssertEqual(MadLinksParsing.connectResult(URL(string: "mad://accounts/linked?platform=steam")!), .linked("steam"))
        XCTAssertEqual(MadLinksParsing.connectResult(URL(string: "mad://accounts/failed?reason=denied")!), .failed("denied"))
        XCTAssertEqual(MadLinksParsing.connectResult(URL(string: "mad://accounts/failed")!), .failed(nil))
        XCTAssertEqual(MadLinksParsing.connectResult(URL(string: "mad://settings/ghost")!), .unknown)
        XCTAssertEqual(MadLinksParsing.connectResult(URL(string: "https://accounts/linked")!), .unknown)
    }

    func testConnectStartUrl() {
        let url = MadLinksParsing.connectStartUrl(base: URL(string: "https://b.mad.tg")!, platform: "steam", token: "a.b+c/d")
        XCTAssertEqual(url?.host, "b.mad.tg")
        XCTAssertEqual(url?.path, "/api/v1/connect/steam/start")
        let token = URLComponents(url: url!, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "token" })?.value
        XCTAssertEqual(token, "a.b+c/d")
    }
}

final class MadProfileLinksClientIdTests: XCTestCase {
    func testClientIdInConnectUrlAndCatalog() {
        let base = URL(string: "https://b.mad.tg")!
        let url = MadLinksParsing.connectStartUrl(base: base, platform: "spotify", token: "t", clientId: "0123456789abcdef0123456789abcdef")
        XCTAssertEqual(url?.absoluteString, "https://b.mad.tg/api/v1/connect/spotify/start?token=t&client_id=0123456789abcdef0123456789abcdef")
        XCTAssertNil(MadLinksParsing.connectStartUrl(base: base, platform: "spotify", token: "t", clientId: "nope"))
        let data = #"[{"id":"spotify","name":"Spotify","category":"music","method":"login","available":true,"needsClientId":true}]"#.data(using: .utf8)!
        XCTAssertEqual(MadLinksParsing.platforms(from: data)?.first?.needsClientId, true)
    }
}

final class MadProfileLinksLabelTests: XCTestCase {
    func testLabelParsingAndTitle() {
        let data = """
        {"id":"a1","platform":"steam","handle":"carcosa","displayName":"Король в жёлтом","url":"https://steamcommunity.com/id/carcosa","verified":true,"visible":true,"position":0,"label":"name"}
        """.data(using: .utf8)!
        let account = MadLinksParsing.account(from: data)
        XCTAssertEqual(account?.label, .name)
        XCTAssertEqual(account?.title, "Король в жёлтом")
        XCTAssertEqual(account?.hasLabelChoice, true)
        XCTAssertEqual(account?.withLabel(.handle).title, "carcosa")
    }

    func testUnknownLabelFallsBackToHandle() {
        let data = """
        {"id":"a1","platform":"github","handle":"yar","displayName":"yar","label":"weird"}
        """.data(using: .utf8)!
        let account = MadLinksParsing.account(from: data)
        XCTAssertEqual(account?.label, .handle)
        XCTAssertEqual(account?.hasLabelChoice, false)
        XCTAssertEqual(account?.title, "yar")
    }

    func testNameLabelWithoutNameUsesHandle() {
        let account = MadLinksAccount(id: "1", platform: "reddit", handle: "spez", displayName: nil, url: nil, verified: true, visible: true, position: 0, label: .name)
        XCTAssertEqual(account.title, "spez")
        XCTAssertFalse(account.hasLabelChoice)
    }
}

final class MadProfileLinksDomainTests: XCTestCase {
    func testDomainClaimParsing() {
        let data = """
        {"domain":"xn--e1afmkfd.xn--p1ai","displayDomain":"пример.рф","recordName":"_mad-verify.xn--e1afmkfd.xn--p1ai","recordValue":"mad-verify=abc"}
        """.data(using: .utf8)!
        let claim = MadLinksParsing.domainClaim(from: data)
        XCTAssertEqual(claim?.displayDomain, "пример.рф")
        XCTAssertEqual(claim?.recordName, "_mad-verify.xn--e1afmkfd.xn--p1ai")
        XCTAssertNil(MadLinksParsing.domainClaim(from: #"{"domain":"a.com","recordName":"x","recordValue":"evil"}"#.data(using: .utf8)!))
    }

    func testDomainCategory() {
        XCTAssertEqual(MadLinksPlatformInfo.category("domain"), .work)
    }

    func testActivityParsing() {
        let json = """
        {"music":{"platform":"spotify","accountId":"a","title":"После полуночи","artist":"тихий город","album":null,"artwork":"https://b.mad.tg/api/v1/activity/artwork?u=x","url":"javascript:alert(1)"},
         "game":{"platform":"steam","accountId":"b","name":"Counter-Strike 2","artwork":"http://insecure/a.jpg","url":"https://steamcommunity.com/app/730","startedAt":1700000000},
         "ttl":30}
        """
        guard let activity = MadLinksParsing.activity(from: Data(json.utf8)) else {
            return XCTFail()
        }
        XCTAssertEqual(activity.music?.line, "После полуночи — тихий город")
        XCTAssertEqual(activity.music?.artwork, "https://b.mad.tg/api/v1/activity/artwork?u=x")
        XCTAssertNil(activity.music?.url)
        XCTAssertNil(activity.music?.album)
        XCTAssertEqual(activity.game?.name, "Counter-Strike 2")
        XCTAssertNil(activity.game?.artwork)
        XCTAssertEqual(activity.game?.startedAt, 1700000000)
        let empty = MadLinksParsing.activity(from: Data("{\"music\":null,\"game\":null}".utf8))
        XCTAssertEqual(empty?.isEmpty, true)
        XCTAssertNil(MadLinksParsing.activity(from: Data("[]".utf8)))
        XCTAssertNil(activity.music?.timeline)
    }

    func testActivityTimeline() {
        let json = """
        {"music":{"platform":"spotify","title":"t","artist":"a","progress":61000,"duration":200000},"game":null,"ttl":30}
        """
        guard let timeline = MadLinksParsing.activity(from: Data(json.utf8))?.music?.timeline else {
            return XCTFail()
        }
        XCTAssertEqual(timeline.duration, 200.0)
        XCTAssertEqual(timeline.position(at: timeline.receivedAt), 61.0)
        XCTAssertEqual(timeline.position(at: timeline.receivedAt + 10.0), 71.0)
        XCTAssertEqual(timeline.position(at: timeline.receivedAt + 1000.0), 200.0)
        XCTAssertEqual(MadLinksActivity.Timeline.format(61.9), "1:01")
        XCTAssertEqual(MadLinksActivity.Timeline.format(3725.0), "1:02:05")
        XCTAssertEqual(MadLinksActivity.Timeline.format(0.0), "0:00")
    }

    func testAccountActivityFlagsAndHasActivity() {
        let json = """
        {"design":"row","hasActivity":false,"accounts":[
          {"id":"s","platform":"spotify","handle":"x","visible":false,"activitySupported":true,"activity":true,"activityReconnect":true},
          {"id":"g","platform":"github","handle":"y"}
        ]}
        """
        guard let profile = MadLinksParsing.profile(from: Data(json.utf8)) else {
            return XCTFail()
        }
        let spotify = profile.accounts[0]
        XCTAssertTrue(spotify.activitySupported)
        XCTAssertTrue(spotify.activity)
        XCTAssertTrue(spotify.activityReconnect)
        XCTAssertFalse(profile.accounts[1].activitySupported)
        XCTAssertTrue(profile.hasActivity)
        XCTAssertTrue(profile.publicProfile.hasActivity)
        XCTAssertEqual(profile.publicProfile.accounts.count, 1)
        XCTAssertFalse(spotify.withActivity(false).activity)
        XCTAssertEqual(spotify.withActivity(false).withVisible(true).position, spotify.position)
        let remote = MadLinksParsing.profile(from: Data("{\"hasActivity\":true,\"accounts\":[]}".utf8))
        XCTAssertEqual(remote?.hasActivity, true)
    }

    func testActivityIntervalHasFiveSecondFloor() {
        XCTAssertEqual(MadLinksParsing.activity(from: Data("{\"ttl\":12}".utf8))?.interval, 12.0)
        XCTAssertEqual(MadLinksParsing.activity(from: Data("{\"ttl\":1}".utf8))?.interval, 5.0)
        XCTAssertEqual(MadLinksParsing.activity(from: Data("{}".utf8))?.interval, 30.0)
        XCTAssertEqual(MadLinksActivity(music: nil, game: nil, interval: 0.0).interval, 5.0)
    }
}
