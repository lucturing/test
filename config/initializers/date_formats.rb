Date::DATE_FORMATS[:month_and_day] = lambda do |date|
  date.strftime "%b #{date.day.ordinalize}"
end
