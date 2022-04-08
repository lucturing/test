Date::DATE_FORMATS[:month_and_day] =
  lambda { |date| date.strftime "%b #{date.day.ordinalize}" }
Date::DATE_FORMATS[:month_day_and_year] = '%B %-d, %Y'
Time::DATE_FORMATS[:month_day_and_year] = '%B %-d, %Y'
