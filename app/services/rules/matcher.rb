module Rules
  class Matcher
    attr_reader :tx, :rule

    delegate :name_criteria, :name_match_type, to: :rule
    delegate :name, to: :tx

    def initialize(tx:, rule:)
      @tx = tx
      @rule = rule
    end

    def matches?
      # only apply rules to transactions that exist after the rule's creation
      if (tx.created_at || tx.occurred_at.end_of_day) < rule.created_at
        return false
      end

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

    def matchable_name
      @matchable_name ||= name.downcase
    end

    def matcher_criteria
      @matcher_criteria ||= name_criteria.downcase
    end

    def regexp_match?
      begin
        (matchable_name =~ /#{matcher_criteria}/) != nil
      rescue StandardError
        false
      end
    end

    def pipe_match?
      matcher_criteria
        .split('|')
        .collect { |submatcher| matchable_name.include?(submatcher) }
        .uniq == [true]
    end

    def exact_match?
      matcher_criteria == matchable_name
    end
  end
end
