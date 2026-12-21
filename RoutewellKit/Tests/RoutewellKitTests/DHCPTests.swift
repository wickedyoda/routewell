import Foundation
import Testing

@testable import RoutewellKit

@Suite("DHCP leases")
struct DHCPTests {
    @Test func parsesLeasesAndSkipsMalformedRows() {
        let text = """
            1766350000 02:00:00:00:00:01 192.168.8.100 phone *
            0 aa:bb:cc:dd:ee:ff 192.168.8.20 laptop abc123
            badrow 02:00:00:00:00:02 192.168.8.30 tv *
            1766350001 00:00:00:00:00:00 192.168.8.40 box *
            """
        let leases = DHCPLeaseParser.parse(text)
        #expect(leases.count == 2)
        #expect(leases[0].ip.description == "192.168.8.20")
        #expect(leases[0].hostname == "laptop")
        #expect(leases[0].clientID == "abc123")
        #expect(leases[0].expiry == nil)
        #expect(leases[1].ip.description == "192.168.8.100")
        #expect(leases[1].hostname == "phone")
        #expect(leases[1].clientID == nil)
        #expect(leases[1].expiry != nil)
    }

    @Test func expiryZeroIsUnknown() {
        let leases = DHCPLeaseParser.parse("0 02:00:00:00:00:01 192.168.8.100 * *\n")
        #expect(leases.count == 1)
        #expect(leases[0].expiry == nil)
        #expect(leases[0].hostname == nil)
    }
}
