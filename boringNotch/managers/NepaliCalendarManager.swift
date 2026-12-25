//
//  NepaliCalendarManager.swift
//  boringNotch
//
//  Created for Nepali Bikram Sambat + Patro support.
//

import Foundation
import NepDate
import NepDatePatro
import Combine

struct NepaliDayInfo: Equatable {
    let nepaliDate: NepaliDate
    let formattedDate: String
    let monthName: String
    let yearString: String
    let dayString: String
    let shortWeekday: String
    let tithi: String?
    let events: [String]
    let isPublicHoliday: Bool
}

@MainActor
final class NepaliCalendarManager: ObservableObject {
    static let shared = NepaliCalendarManager()

    private static let nepalTimeZone = TimeZone(identifier: "Asia/Kathmandu") ?? .current

    @Published private(set) var todayInfo: NepaliDayInfo

    private init() {
        self.todayInfo = Self.makeInfo(for: Date())
    }

    func refreshToday() {
        todayInfo = Self.makeInfo(for: Date())
    }

    func info(for date: Date) -> NepaliDayInfo {
        Self.makeInfo(for: date)
    }

    private static func makeInfo(for date: Date) -> NepaliDayInfo {
        let bsDate = (try? NepaliDate(date, in: nepalTimeZone)) ?? NepaliDate.today(in: nepalTimeZone)
        let patroInfo = bsDate.calendarInfo

        let formattedDate = bsDate.long(weekday: true, year: true, pad: false, lang: .nepali)
        let monthName = bsDate.format("MMMM", lang: .nepali)
        let yearString = bsDate.format("yyyy", lang: .nepali)
        let dayString = bsDate.format("d", lang: .nepali)
        let shortWeekday = shortNepaliWeekday(bsDate.weekday)

        let tithi = patroInfo.tithi?.nepali
        let events = patroInfo.events.map { $0.nepali }

        return NepaliDayInfo(
            nepaliDate: bsDate,
            formattedDate: formattedDate,
            monthName: monthName,
            yearString: yearString,
            dayString: dayString,
            shortWeekday: shortWeekday,
            tithi: tithi,
            events: events,
            isPublicHoliday: patroInfo.isPublicHoliday
        )
    }

    private static func shortNepaliWeekday(_ weekday: Weekday) -> String {
        switch weekday {
        case .sunday: return "आइत"
        case .monday: return "सोम"
        case .tuesday: return "मङ्गल"
        case .wednesday: return "बुध"
        case .thursday: return "बिहि"
        case .friday: return "शुक्र"
        case .saturday: return "शनि"
        }
    }
}
