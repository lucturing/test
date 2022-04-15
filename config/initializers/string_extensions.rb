module StringExtensions
  DOUBLE_QUOTES = /[“”]/
  SINGLE_QUOTES = /[‘’`]/

  def possessive
    self + ('s' == self[-1, 1] ? "'" : "'s")
  end

  def remove_smart_quotes!
    self&.gsub!(DOUBLE_QUOTES, '"')&.gsub!(SINGLE_QUOTES, "'")
  end
end

class String
  include StringExtensions
end
