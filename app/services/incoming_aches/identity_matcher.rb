module IncomingAches
  class IdentityMatcher
    attr_reader :record, :scores

    delegate :name, :account, to: :record

    def initialize(record:)
      @record = record
      @scores = []
      get_scores
    end

    def process
      record.update(risk_score: overall_score, confidence_scores: scores)
    end

    def overall_score
      return IncomingAchDatum::RISK_DANGER_KEY unless best_matching_set.present?

      if best_matching_set[:first_name] >= 50 || best_matching_set[:inverse_first_name] >= 50
        if best_matching_set[:last_name] > 0 ||  best_matching_set[:inverse_last_name] > 0
          return IncomingAchDatum::RISK_VERIFIED_KEY
        end

        return IncomingAchDatum::RISK_WARNING_KEY

      end

      if best_matching_set[:last_name] >= 50 || best_matching_set[:inverse_last_name] >= 50
        if best_matching_set[:first_name] > 0 || best_matching_set[:inverse_first_name] > 0
          return IncomingAchDatum::RISK_VERIFIED_KEY
        end

        return IncomingAchDatum::RISK_WARNING_KEY

      end

      if name.downcase.include?('zeta')
        numbers = name.gsub(/\D/, '')
        if record.account.account_number.include?(numbers)
          IncomingAchDatum::RISK_VERIFIED_KEY
        else
          IncomingAchDatum::RISK_DANGER_KEY
        end

      else
        IncomingAchDatum::RISK_DANGER_KEY

      end
    end

    def best_matching_set
      @best_matching_set ||= scores.sort_by { |s| s[:total] }.last
    end

    def get_scores
      return unless name&.strip.present?

      account.owners.map do |owner|
        @scores << scores_for(owner)
      end
    end

    def scores_for(owner)
      fname_score = string_in_set_score(
        [owner.first_name, owner.legal_first_name].compact, name
      )
      lname_score = string_in_set_score(
        [owner.last_name], name
      )

      inverse_fname_score = string_in_set_score(
        [name], owner.legal_first_name
      )
      inverse_lname_score = string_in_set_score(
        [name], owner.last_name
      )

      {
        id: owner.id,
        first_name: fname_score,
        last_name: lname_score,
        inverse_first_name: inverse_fname_score,
        inverse_last_name: inverse_lname_score,
        total: fname_score + lname_score + inverse_fname_score + inverse_lname_score
      }
    end

    def string_in_set_score(matchers, source)
      return 0 unless matchers.to_s.length > 0 && source.to_s.length > 0

      comparator = Comparators::String

      scores = []
      source.gsub(',', ' ').split(' ').each do |segment|
        s = segment.downcase.strip
        next if s.length < 3

        matchers.map do |matcher|
          next if matcher.length < 3

          m = matcher.downcase.strip
          scores << if s.include?(m) || m.include?(s)
                      100
                    elsif comparator.mostly_match?(m, s) || comparator.mostly_match?(s, m)
                      100
                    elsif comparator.partial_match?(m, s) || comparator.partial_match?(s, m)
                      50
                    else
                      0
                    end
        rescue NoMethodError
          scores << 0
        end
      end

      # return the highest score
      scores.sort.last || 0
    end
  end
end
