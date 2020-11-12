class Hashtag
  class << self
    def to_hashtag(str)
      "##{str.downcase.gsub('/', ' ').gsub('&', ' ').gsub(' ', '_').camelcase}"
    end

    def from_hashtag(str)
      result = str.gsub('#', '').underscore.gsub('_', ' ')

      if result == 'rent mortgage'
        'rent/mortgage'
      elsif result == 'investment retirement'
        'investment/retirement'
      elsif result == 'gifts philanthropy'
        'gifts & philanthropy'
      else
        result
      end
    end
  end
end
