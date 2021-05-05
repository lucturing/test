module Rules
  class Applier
    attr_reader :tx, :rule

    def initialize(tx:, rule:)
      @tx = tx
      @rule = rule
    end

    def process
      case rule.rule_type
      when 'category'
        apply_category
      when 'spend_from'
        apply_spend_from
      else
        false
      end
    end
  end
end
