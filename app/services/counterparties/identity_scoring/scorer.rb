module Counterparties
  module IdentityScoring
    class Scorer
      class << self
        def score_for_name(first_name_score:, last_name_score:)
          name_score = first_name_score + last_name_score
          if name_score >= 150
            # one is exact, other is fuzzy
            return 100
          elsif last_name_score == 100
            # last name is strongest
            return 75
          elsif name_score >= 100
            # both are fuzzy
            return 50
          end

          # no points if the previous didnt match
          return 0
        end

        # common interface. for refinement later.
        def score_for_email(score:)
          score
        end

        # common interface. for refinement later.
        def score_for_phone_number(score:)
          score
        end

        def scores_for(identity:, user:)
          names = identity.names.to_s.downcase
          first_name_score =
            string_in_set_score(
              [
                user.first_name.to_s.downcase.strip,
                user.profile.legal_first_name.to_s.downcase.strip
              ],
              names
            )
          last_name_score =
            string_in_set_score([user.last_name.downcase.to_s.strip], names)
          email_score =
            string_in_set_score(
              [user.email.downcase],
              identity.emails.to_s.downcase
            )
          phone_score =
            string_in_set_score(
              [user.phone_number],
              identity.phone_numbers.to_s
            )

          {
            first_name: first_name_score,
            last_name: last_name_score,
            email: email_score,
            phone_number: phone_score
          }
        end

        def string_in_set_score(matchers, source)
          return 0 unless matchers.to_s.length > 0 && source.to_s.length > 0
          scores = []
          comparator = Comparators::String
          matchers.map do |matcher|
            begin
              scores << if source.to_s.include?(matcher)
                100
              elsif comparator.mostly_match?(matcher, source)
                100
              elsif comparator.partial_match?(matcher, source)
                50
              else
                0
              end
            rescue NoMethodError
              scores << 0
            end
          end

          # return the highest score
          scores.sort.last
        end
      end
    end
  end
end
