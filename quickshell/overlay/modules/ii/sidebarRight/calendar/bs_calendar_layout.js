// archane: Bikram Sambat (Nepali) calendar, ported from the previous archane shell.
// BS years 1970-2099 (lookup table below). Used by the notch Home calendar when
// Config.options.calendar.mode is "bs" (DashboardHomePage.qml).

const weekDays = [
    { day: 'Su', today: 0 },
    { day: 'Mo', today: 0 },
    { day: 'Tu', today: 0 },
    { day: 'We', today: 0 },
    { day: 'Th', today: 0 },
    { day: 'Fr', today: 0 },
    { day: 'Sa', today: 0 },
]

const BS_MONTH_NAMES_EN = [
    'Baisakh',
    'Jestha',
    'Ashadh',
    'Shrawan',
    'Bhadra',
    'Ashwin',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
]

const MS_PER_DAY = 86400000
const BS_EPOCH_TS = -1789990200000 // 1913-04-13 AD
const BS_YEAR_ZERO = 1970
const ENCODED_MONTH_LENGTHS = [
    5315258,5314490,9459438,8673005,5315258,5315066,9459438,8673005,5315258,5314298,9459438,5327594,5315258,5314298,9459438,5327594,5315258,5314286,9459438,5315306,5315258,5314286,8673006,5315306,5315258,5265134,8673006,5315258,5315258,9459438,8673005,5315258,5314298,9459438,8673005,5315258,5314298,9459438,8473322,5315258,5314298,9459438,5327594,5315258,5314298,9459438,5327594,5315258,5314286,8673006,5315306,5315258,5265134,8673006,5315306,5315258,9459438,8673005,5315258,5314490,9459438,8673005,5315258,5314298,9459438,8473325,5315258,5314298,9459438,5327594,5315258,5314298,9459438,5327594,5315258,5314286,9459438,5315306,5315258,5265134,8673006,5315306,5315258,5265134,8673006,5315258,5314490,9459438,8673005,5315258,5314298,9459438,8669933,5315258,5314298,9459438,8473322,5315258,5314298,9459438,5327594,5315258,5314286,9459438,5315306,5315258,5265134,8673006,5315306,5315258,5265134,8673006,5315258,5527226,5527226,5528046,5527277,5528250,5528057,5527277,5527277,
]

const BS_MAX_YEAR = BS_YEAR_ZERO + ENCODED_MONTH_LENGTHS.length - 1

function pad2(value) {
    return String(value).padStart(2, '0')
}

function toDateKeyFromGreg(gregDate) {
    return `${gregDate.year}-${pad2(gregDate.month)}-${pad2(gregDate.day)}`
}

function clamp(value, min, max) {
    return Math.min(max, Math.max(min, value))
}

function isSupportedYear(year) {
    return year >= BS_YEAR_ZERO && year <= BS_MAX_YEAR
}

function daysInMonth(year, month) {
    if (month < 1 || month > 12)
        throw new Error('Invalid BS month value: ' + month)

    const delta = ENCODED_MONTH_LENGTHS[year - BS_YEAR_ZERO]
    if (typeof delta === 'undefined')
        throw new Error('No BS data for year: ' + year)

    return 29 + ((delta >>> (((month - 1) << 1))) & 3)
}

function toBikFromDate(dateObject) {
    let year = BS_YEAR_ZERO
    let days = Math.floor((Date.UTC(
        dateObject.getFullYear(),
        dateObject.getMonth(),
        dateObject.getDate()
    ) - BS_EPOCH_TS) / MS_PER_DAY) + 1

    while (days > 0) {
        for (let month = 1; month <= 12; month++) {
            const monthDays = daysInMonth(year, month)
            if (days <= monthDays)
                return { year: year, month: month, day: days }
            days -= monthDays
        }
        year++
        if (!isSupportedYear(year))
            break
    }

    throw new Error('Date outside supported BS range')
}

function toGreg(bsYear, bsMonth, bsDay) {
    if (bsYear < BS_YEAR_ZERO)
        throw new Error('Invalid BS year value: ' + bsYear)
    if (bsMonth < 1 || bsMonth > 12)
        throw new Error('Invalid BS month value: ' + bsMonth)
    if (bsDay < 1 || bsDay > daysInMonth(bsYear, bsMonth))
        throw new Error('Invalid BS day value: ' + bsDay)

    let timestamp = BS_EPOCH_TS + (MS_PER_DAY * bsDay)
    let month = bsMonth - 1
    let year = bsYear

    while (year >= BS_YEAR_ZERO) {
        while (month > 0) {
            timestamp += MS_PER_DAY * daysInMonth(year, month)
            month--
        }
        month = 12
        year--
    }

    const d = new Date(timestamp)
    return {
        year: d.getUTCFullYear(),
        month: d.getUTCMonth() + 1,
        day: d.getUTCDate(),
    }
}

function getCurrentBsDate() {
    return toBikFromDate(new Date())
}

function getDateInXMonthsTime(x) {
    const currentBs = getCurrentBsDate()
    let targetMonth = currentBs.month + x
    let targetYear = currentBs.year

    targetYear += Math.floor((targetMonth - 1) / 12)
    targetMonth = ((targetMonth - 1) % 12 + 12) % 12 + 1

    targetYear = clamp(targetYear, BS_YEAR_ZERO, BS_MAX_YEAR)

    return {
        year: targetYear,
        month: targetMonth,
        day: 1,
    }
}

function formatMonthYear(bsDate) {
    const monthName = BS_MONTH_NAMES_EN[clamp(bsDate.month, 1, 12) - 1]
    return `${monthName} ${bsDate.year}`
}

function formatDate(bsDate) {
    const monthName = BS_MONTH_NAMES_EN[clamp(bsDate.month, 1, 12) - 1]
    return `${bsDate.day} ${monthName} ${bsDate.year}`
}

function formatDateFromAd(dateObject) {
    return formatDate(toBikFromDate(dateObject || new Date()))
}

function getCalendarLayout(bsDateObject, highlight) {
    const bsDate = bsDateObject || getDateInXMonthsTime(0)
    const todayBs = getCurrentBsDate()

    if (!isSupportedYear(bsDate.year))
        return [...Array(6)].map(() => Array(7).fill({ day: 0, today: -1 }))

    const firstDayAd = toGreg(bsDate.year, bsDate.month, 1)
    const weekdayOfMonthFirst = new Date(Date.UTC(firstDayAd.year, firstDayAd.month - 1, firstDayAd.day)).getUTCDay()

    const daysInMonthCurrent = daysInMonth(bsDate.year, bsDate.month)
    const prevMonth = bsDate.month === 1 ? 12 : bsDate.month - 1
    const prevYear = bsDate.month === 1 ? bsDate.year - 1 : bsDate.year
    const nextMonth = bsDate.month === 12 ? 1 : bsDate.month + 1
    const nextYear = bsDate.month === 12 ? bsDate.year + 1 : bsDate.year
    const daysInPrevMonth = isSupportedYear(prevYear) ? daysInMonth(prevYear, prevMonth) : 30
    const daysInNextMonth = isSupportedYear(nextYear) ? daysInMonth(nextYear, nextMonth) : 30

    let monthDiff = (weekdayOfMonthFirst === 0 ? 0 : -1)
    let toFill
    let dayLimit

    if (weekdayOfMonthFirst === 0) {
        toFill = 1
        dayLimit = daysInMonthCurrent
    } else {
        toFill = daysInPrevMonth - (weekdayOfMonthFirst - 1)
        dayLimit = daysInPrevMonth
    }

    const calendar = [...Array(6)].map(() => Array(7))
    let i = 0
    let j = 0

    while (i < 6 && j < 7) {
        let displayYear = bsDate.year
        let displayMonth = bsDate.month + monthDiff

        while (displayMonth < 1) {
            displayMonth += 12
            displayYear--
        }
        while (displayMonth > 12) {
            displayMonth -= 12
            displayYear++
        }

        let dateKey = ""
        if (isSupportedYear(displayYear)) {
            try {
                dateKey = toDateKeyFromGreg(toGreg(displayYear, displayMonth, toFill))
            } catch (error) {
                dateKey = ""
            }
        }

        calendar[i][j] = {
            day: toFill,
            today: ((highlight && monthDiff === 0 && toFill === todayBs.day && bsDate.month === todayBs.month && bsDate.year === todayBs.year) ? 1 : (monthDiff === 0 ? 0 : -1)),
            dateKey: dateKey,
        }

        toFill++
        if (toFill > dayLimit) {
            monthDiff++
            if (monthDiff === 0)
                dayLimit = daysInMonthCurrent
            else if (monthDiff === 1)
                dayLimit = daysInNextMonth
            toFill = 1
        }

        j++
        if (j === 7) {
            j = 0
            i++
        }
    }

    return calendar
}
