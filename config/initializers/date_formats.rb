Date::DATE_FORMATS[:month_and_day] =
  lambda { |date| date.strftime "%b #{date.day.ordinalize}" }
Date::DATE_FORMATS[:month_day_and_year] = '%b %-d, %Y'
Time::DATE_FORMATS[:month_day_and_year] = '%b %-d, %Y'
Date::DATE_FORMATS[:full_month_day] = '%B %-d'
Time::DATE_FORMATS[:full_month_day] = '%B %-d'
