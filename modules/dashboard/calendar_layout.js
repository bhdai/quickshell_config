const weekDays = [
    { day: "Mo" },
    { day: "Tu" },
    { day: "We" },
    { day: "Th" },
    { day: "Fr" },
    { day: "Sa" },
    { day: "Su" }
];

function checkLeapYear(year) {
    return (year % 4 === 0 && year % 100 !== 0) || (year % 400 === 0);
}

/**
 * `month` is 0-11.
 */
function getMonthDays(month, year) {
    const daysInMonths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month === 1 && checkLeapYear(year)) {
        return 29;
    }
    return daysInMonths[month];
}

/**
 * The first day of the month `x` months from today.
 */
function getDateInXMonthsTime(x) {
    const now = new Date();
    const targetDate = new Date(now.getFullYear(), now.getMonth() + x, 1);
    return targetDate;
}

/**
 * 0 is Monday and 6 is Sunday.
 */
function getDayOfWeekMondayFirst(date) {
    const jsDay = date.getDay(); // 0 = Sunday, 6 = Saturday
    return jsDay === 0 ? 6 : jsDay - 1;
}

/**
 * Six rows of seven `{ day, today }` cells, starting on Monday. `today` is 1 for today, 0 for
 * another day of the viewed month and -1 for a day of an adjacent month. Today is only marked
 * when `highlightToday` is set.
 */
function getCalendarLayout(viewDate, highlightToday) {
    const year = viewDate.getFullYear();
    const month = viewDate.getMonth();
    
    const now = new Date();
    const currentDay = now.getDate();
    const currentMonth = now.getMonth();
    const currentYear = now.getFullYear();
    
    const daysInMonth = getMonthDays(month, year);
    const firstDayOfMonth = new Date(year, month, 1);
    const startDayOfWeek = getDayOfWeekMondayFirst(firstDayOfMonth);
    
    const prevMonth = month === 0 ? 11 : month - 1;
    const prevYear = month === 0 ? year - 1 : year;
    const daysInPrevMonth = getMonthDays(prevMonth, prevYear);
    
    const grid = [];
    let dayCounter = 1;
    let nextMonthDay = 1;
    
    for (let row = 0; row < 6; row++) {
        const week = [];
        for (let col = 0; col < 7; col++) {
            const cellIndex = row * 7 + col;
            
            if (cellIndex < startDayOfWeek) {
                const prevDay = daysInPrevMonth - startDayOfWeek + cellIndex + 1;
                week.push({ day: String(prevDay), today: -1 });
            } else if (dayCounter <= daysInMonth) {
                let todayValue = 0;
                if (highlightToday && 
                    dayCounter === currentDay && 
                    month === currentMonth && 
                    year === currentYear) {
                    todayValue = 1;
                }
                week.push({ day: String(dayCounter), today: todayValue });
                dayCounter++;
            } else {
                week.push({ day: String(nextMonthDay), today: -1 });
                nextMonthDay++;
            }
        }
        grid.push(week);
    }
    
    return grid;
}
