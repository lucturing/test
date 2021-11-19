module Kyc
  module ManualReview
    class OutcomeMapper
      PERSONAL_INFO = 'PERSONAL_INFO'
      ADDRESS_ISSUE = 'ADDRESS_ISSUE'
      SSN_ISSUE = 'SSN_ISSUE'
      UNKNOWN = 'UNKNOWN'

      MAPPING =
        Hash
          .new(UNKNOWN)
          .tap do |h|
            h.merge!(
              'Name Not Verified' => PERSONAL_INFO,
              'DOB Not Verified' => PERSONAL_INFO,
              'DOB Miskey' => PERSONAL_INFO,
              'Fraud Risk' => PERSONAL_INFO,
              'Address Not Verified' => ADDRESS_ISSUE,
              'Address Warning' => ADDRESS_ISSUE,
              'SSN Not Verified' => SSN_ISSUE,
              'SSN Warning' => SSN_ISSUE,
              'SSN Miskey' => SSN_ISSUE
            )
          end
          .freeze

      attr_reader :codes

      def initialize(codes)
        @codes = codes
      end

      def human_readable
        case reasons.sort
        when [ADDRESS_ISSUE]
          'Address copy'
        when [PERSONAL_INFO]
          'Personal info copy'
        when [SSN_ISSUE]
          'SSN copy'
        when [ADDRESS_ISSUE, PERSONAL_INFO]
          'Address & PI copy'
        when [ADDRESS_ISSUE, SSN_ISSUE]
          'Address & SSN copy'
        when [PERSONAL_INFO, SSN_ISSUE]
          'PI & SSN copy'
        when [ADDRESS_ISSUE, PERSONAL_INFO, SSN_ISSUE]
          'Address, PI, & SSN copy'
        else
          'nuffin?'
        end
      end

      def reasons
        codes
          .map { |c| MAPPING[c] }
          .uniq
          .tap do |raw_mapping|
            # Do not include "unknown" reqs if other reqs are present
            raw_mapping.delete UNKNOWN if raw_mapping.length > 1
          end
          .presence || [UNKNOWN]
      end
    end
  end
end
