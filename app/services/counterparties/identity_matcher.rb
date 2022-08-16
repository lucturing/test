module Counterparties
  class IdentityMatcher
    VERIFIED_KEY = 'verified'
    PARTNER_VERIFIED_KEY = 'partner_verified'
    WARNING_KEY = 'warning'
    SUSPECT_KEY = 'suspect'
    RISKY_KEY = 'risky'
    DANGER_KEY = 'danger'
    UNKNOWN_KEY = 'unknown'

    LOW_RISK_KEYS = [VERIFIED_KEY, PARTNER_VERIFIED_KEY, WARNING_KEY]
    HIGH_RISK_KEYS = [SUSPECT_KEY, RISKY_KEY, DANGER_KEY]
    ACCOUNT_LOCK_KEYS = [RISKY_KEY, DANGER_KEY]

    attr_reader :counterparty, :scores, :scorer

    delegate :plaid_identity_owners, :creator, to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
      @scores = []
      @scorer = Counterparties::IdentityScoring::Scorer
    end

    def generate_scores(derive_only: false)
      plaid_identity_owners.map do |owner|
        set = {}
        set[creator.id] = scorer.scores_for(identity: owner, user: creator)
        creator.partners.map do |other_user|
          next if other_user.fake_partner?
          set[other_user.id] =
            scorer.scores_for(identity: owner, user: other_user)
        end

        owner.update(confidence_scores: set) unless derive_only
        @scores << set.values
        @scores.flatten!
      end
    end

    def process(derive_only: false)
      unless plaid_identity_owners.present? && creator.present?
        unless derive_only
          counterparty.update(zeta_identity_assessment: UNKNOWN_KEY)
        end
        return false
      end

      generate_scores(derive_only: derive_only)

      decisions = []

      scores.map do |score|
        name_score =
          scorer.score_for_name(
            first_name_score: score[:first_name],
            last_name_score: score[:last_name]
          )
        email_score = scorer.score_for_email(score: score[:email])
        phone_score = scorer.score_for_phone_number(score: score[:phone_number])

        decisions << if name_score == 100
          # if first and last name full match
          VERIFIED_KEY
        elsif name_score > 80 && (phone_score > 0 || email_score > 0)
          # if last name matches strongly and decent match on phone or email
          VERIFIED_KEY
        elsif name_score > 0
          # if the name atleast has some kind of match
          if email_score == 100 || phone_score == 100
            # if the email or the phone is an exact match
            VERIFIED_KEY
          elsif email_score > 0 || phone_score > 0
            # if the email or the phone is a partial match
            WARNING_KEY
          else
            # no email or phone match but name has partial matching
            SUSPECT_KEY
          end
        elsif email_score > 0 || phone_score > 0
          # theres no name matching at all, but if theres atleast a partial match on
          # email or phone, its not _fully_ dangerous, but highly likely
          RISKY_KEY
        else
          # all hope is gone.
          DANGER_KEY
        end
      end

      # because a counterparty can have multiple owner records, after evaluation of
      # each owner, check the array of decisions for each owner and respond down the
      # list of most trusted to least
      final_decision =
        if decisions.include?(VERIFIED_KEY)
          VERIFIED_KEY
        elsif decisions.include?(WARNING_KEY)
          WARNING_KEY
        elsif decisions.include?(SUSPECT_KEY)
          SUSPECT_KEY
        elsif decisions.include?(RISKY_KEY)
          RISKY_KEY
        elsif decisions.include?(DANGER_KEY)
          DANGER_KEY
        else
          UNKNOWN_KEY
        end

      unless derive_only
        counterparty.update(zeta_identity_assessment: final_decision)
      end
      final_decision
    end
  end
end
