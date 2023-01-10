module StringExtensions
  DOUBLE_QUOTES = /[“”]/
  SINGLE_QUOTES = /[‘’`]/

  def possessive
    self + ('s' == self[-1, 1] ? "'" : "'s")
  end

  def remove_smart_quotes
    self.gsub(DOUBLE_QUOTES, '"')&.gsub(SINGLE_QUOTES, "'")
  end

  def remove_smart_quotes!
    self.gsub!(DOUBLE_QUOTES, '"')&.gsub!(SINGLE_QUOTES, "'")
  end

  def convert_to_ascii!
    self&.unicode_normalize!&.encode!(
      Encoding.find('ASCII'),
      invalid: :replace, # Replace invalid byte sequences
      undef: :replace, # Replace anything not defined in ASCII
      replace: '?', # Use a blank for those replacements
      universal_newline: true # Always break lines with \n
    )
  end

  def for_user_messaging
    self.underscore.humanize.downcase
  end
end

class String
  include StringExtensions
end
