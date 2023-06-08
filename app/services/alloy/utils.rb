module Alloy
  class Utils
    APPROVED = 'Approved'
    MANUAL_REVIEW = 'Manual Review'
    DENIED = 'Denied'

    TP_MODEL = 'tp_alloy'
    ZETA_MODEL = 'zeta_alloy'

    class << self
      def mapped_status(st)
        if st == APPROVED
          PersonApplication::APPROVED_STATUS
        elsif st == DENIED
          PersonApplication::DENIED_STATUS
        elsif st == MANUAL_REVIEW
          PersonApplication::MANUAL_REVIEW_STATUS
        end
      end

      def deep_redact(value)
        if value.is_a?(Hash)
          value.each do |k, v|
            if v.is_a?(Hash)
              value[k] = deep_redact(v)
            elsif k.match?(/ssn|tin/i)
              value[k] = 'REDACTED'
            else
              value[k] = v
            end
          end
        elsif value.is_a?(Array)
          value.each_with_index { |set, i| value[i] = deep_redact(set) }
        end
        value
      end
    end
  end
end
