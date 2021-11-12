module Kyc
  module ManualReview
    class OutcomeMapper
      PERSONAL_INFO =
        'Driver’s License, state ID, passport, or birth certificate'.freeze

      ADDRESS_ISSUE =
        (
          'Govt-Issued ID with your current address, bank or credit card ' +
            'statement showing your name and current address, utility bill ' +
            'showing your name and current address, or tax return showing your name and current address'
        ).freeze

      SSN_ISSUE =
        (
          'Govt-Issued ID AND one of the following: ' +
            'Social security card, Permanent Resident card, or tax return'
        ).freeze

      UNKNOWN = 'Driver’s License, state ID, or passport'.freeze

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
        codes
          .map { |c| MAPPING[c] }
          .uniq
          .tap do |raw_mapping|
            # Do not include "unknown" reqs if other reqs are present
            raw_mapping.delete UNKNOWN if raw_mapping.length > 1
          end
      end
    end
  end
end
