module Rules
  class Matcher
    attr_reader :tx, :rule

    def initialize(tx:, rule:)
      @tx = tx
      @rule = rule
    end

    def matches?
      case name_match_type
      when 'regexp'
        regexp_match?
      when 'pipe_delimited'
        pipe_match?
      when 'exact'
        exact_match?
      else
        false
      end
    end
    if matcher_type == 'regexp'

    elsif matcher_type == 'pipe_delimited'


    def regexp_match?
      tx.name.downcase =~ /#{formatted_matcher.downcase}/ != nil
    end

    def pipe_match
      formatted_matcher.split('|').collect do |submatcher|
        tx.name.downcase.include?(submatcher)
      end.uniq == [true]
    end

    def exact_match?
      rule.name_criteria.downcase == tx.name.downcase
    end
  end
end
