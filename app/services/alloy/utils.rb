module Alloy
  class Utils
    APPROVED = 'Approved'
    MANUAL_REVIEW = 'Manual Review'
    DENIED = 'Denied'

    TP_MODEL = 'tp_alloy' # When TP was running KYC
    ZETA_MODEL = 'zeta_alloy' # When Zeta was running KYC without journeys
    ZETA_JOURNEY_V1 = 'zeta_journey_v1' # Zeta run KYC with journeys
    ZETA_ADDITIONAL_MODEL = 'zeta_journey_v1' # Zeta run KYC with journeys
    COMPANION_MINOR_MODEL = 'companion_minor_v1' # Companion KYC for minors
    COMPANION_ADULT_MODEL = 'companion_adult_v1' # Companion KYC for adults\

    USABLE_OWNER_MODElS = [
      TP_MODEL,
      ZETA_MODEL,
      ZETA_JOURNEY_V1,
      ZETA_ADDITIONAL_MODEL
    ]

    class << self
      def mapped_status(st)
        if st.downcase == APPROVED.downcase
          PersonApplication::APPROVED_STATUS
        elsif st.downcase == DENIED.downcase
          PersonApplication::DENIED_STATUS
        elsif st.downcase == MANUAL_REVIEW.downcase
          PersonApplication::MANUAL_REVIEW_STATUS
        end
      end

      def deep_redact(value)
        if value.is_a?(Hash)
          value.each do |k, v|
            value[k] = if v.is_a?(Hash) || v.is_a?(Array)
                         deep_redact(v)
                       elsif k.match?(/ssn|tin/i)
                         'REDACTED'
                       else
                         v
                       end
          end
        elsif value.is_a?(Array)
          value = value.map { |set| deep_redact(set) }
        end
        value
      end
    end
  end
end
